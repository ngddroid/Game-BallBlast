## Blobfall backdrop kit (used by backdrops.gd and worlds.gd): the camera contract of the 1400 x 2400 battle
## backdrops, the stylized surface / ground / water / sky shaders, heightfield terrain and procedural props.
##
## Camera: level (no pitch, no roll) at height CH above the ground plane y = 0, looking down -Z, with a lens
## shift (frustum offset) so that the horizon falls on image row YH. A world point (x, y, -d) lands on the final
## image pixel
##     px = 700 + F * x / d          py = YH - F * (y - CH) / d
## so the ground plane at depth d is the row YH + F * CH / d, and every line parallel to X is horizontal.
extends RefCounted

const K = preload("res://kit.gd")

const IW := 1400.0
const IH := 2400.0
const F := 2400.0      # focal length in final pixels
const YH := 1580.0     # horizon row
const CH := 4.0        # camera height above the ground plane
const LIP := 2070.0    # the ground line (rover wheels, Gloob bounces)
const LAYERS := ["sky", "far", "mid", "near", "ground"]

static var _sh := {}

class Scene extends RefCounted:
	var planet := 0
	var tod := 0
	var night := false
	var sunset := false
	var root: Node3D
	var L := {}
	var gprops: Node3D
	var rng := RandomNumberGenerator.new()
	var sky := {}
	var light := {}
	var lip_d := 20.0

	func _init(p: int, t: int) -> void:
		planet = p
		tod = t
		night = t == 2
		sunset = t == 1
		rng.seed = 7100 + p * 131
		root = Node3D.new()
		for n in ["sky", "far", "mid", "near", "ground"]:
			var g := Node3D.new()
			g.name = n
			root.add_child(g)
			L[n] = g
		gprops = Node3D.new()
		gprops.name = "gprops"
		(L["ground"] as Node3D).add_child(gprops)

	func by_tod(day: Variant, dusk: Variant, nite: Variant) -> Variant:
		return [day, dusk, nite][tod]

# ------------------------------------------------------------------ projection
static func wx(px: float, d: float) -> float:
	return (px - IW * 0.5) * d / F

static func wy(py: float, d: float) -> float:
	return CH + (YH - py) * d / F

static func at(px: float, py: float, d: float) -> Vector3:
	return Vector3(wx(px, d), wy(py, d), -d)

static func row(p: Vector3) -> float:
	return YH - F * (p.y - CH) / (-p.z)

static func col(p: Vector3) -> float:
	return IW * 0.5 + F * p.x / (-p.z)

## Depth at which the ground plane y = 0 shows on image row py.
static func ground_d(py: float) -> float:
	return F * CH / (py - YH)

## World units per final pixel at depth d.
static func upp(d: float) -> float:
	return d / F

## Depth of a lip cylinder (radius r, centre height yc) whose top silhouette lands on image row `target`.
static func lip_depth(r: float, yc: float, target: float) -> float:
	var lo := 5.0
	var hi := 200.0
	for i in 80:
		var mid := (lo + hi) * 0.5
		var dy := CH - yc
		var dist := sqrt(dy * dy + mid * mid)
		var ang := atan2(dy, mid) - asin(r / dist)
		var py := YH + F * tan(ang)
		if py > target:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5

# ------------------------------------------------------------------ shaders
const NOISE_FN := """
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}
float vn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h31(i), h31(i + vec3(1.0, 0.0, 0.0)), u.x), mix(h31(i + vec3(0.0, 1.0, 0.0)), h31(i + vec3(1.0, 1.0, 0.0)), u.x), u.y);
	float b = mix(mix(h31(i + vec3(0.0, 0.0, 1.0)), h31(i + vec3(1.0, 0.0, 1.0)), u.x), mix(h31(i + vec3(0.0, 1.0, 1.0)), h31(i + vec3(1.0, 1.0, 1.0)), u.x), u.y);
	return mix(a, b, u.z);
}
float fbm2(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn2(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; } return s; }
float fbm3(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn3(p); p = p * 2.03 + vec3(17.1, 9.2, 4.7); a *= 0.5; } return s; }
"""

## Stylized surface: wrap diffuse, sky-tinted fresnel rim, optional vertex colours, snow/moss on up-facing
## faces, bottom darkening, albedo noise and a few procedural patterns. bd_glow = 1 renders emission only.
const SURF := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;
global uniform float bd_glow;
global uniform vec4 bd_rim;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 col2 : source_color = vec4(1.0);
uniform vec4 top_col : source_color = vec4(1.0);
uniform vec4 emit : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float use_vcol = 0.0;
uniform float rough = 0.8;
uniform float spec = 0.3;
uniform float rim = 0.5;
uniform float emit_e = 0.0;
uniform float top_amt = 0.0;
uniform float top_lo = 0.55;
uniform float top_hi = 0.85;
uniform float ao_y0 = 0.0;
uniform float ao_y1 = 0.0;
uniform float ao_min = 1.0;
uniform float var_amt = 0.0;
uniform float var_s = 1.0;
uniform int pat = 0;
uniform float pat_s = 1.0;
uniform float pat_b = 0.5;
uniform vec4 pat_v = vec4(1.0, 1.0, 0.0, 0.0);
uniform float vcol_emit = 0.0;
uniform float back_lit = 0.0;
varying vec3 lp;
varying vec3 wp;
varying vec3 wn;
varying vec3 ln;
%s
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 c = albedo.rgb;
	vec3 e = emit.rgb * emit_e;
	if (use_vcol > 0.5) { c *= COLOR.rgb; e += COLOR.rgb * vcol_emit * (1.0 - COLOR.a); }
	if (pat == 1) {
		// lollipop swirl in the local XY plane
		float a = atan(lp.z, lp.x) / 6.2831853;
		float r = length(lp.xz);
		float v = fract(a * pat_v.x + r * pat_s);
		float m = smoothstep(0.42, 0.5, v) * (1.0 - smoothstep(0.92, 1.0, v));
		c = mix(c, col2.rgb, m);
	} else if (pat == 2) {
		// strata bands along world Y
		float w = wp.y * pat_s + (vn2(wp.xz * pat_v.x) - 0.5) * pat_v.y;
		float b = 0.5 + 0.5 * sin(w * 6.2831853);
		float b2 = 0.5 + 0.5 * sin(w * 6.2831853 * 2.7 + 1.3);
		c = mix(c, col2.rgb, smoothstep(0.35, 0.75, b) * 0.65 + smoothstep(0.6, 0.9, b2) * 0.2);
	} else if (pat == 3) {
		// building windows on the side faces (local units, pat_v.xy windows per unit)
		if (abs(ln.y) < 0.5) {
			vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
			vec2 g = uv * pat_v.xy;
			vec2 cell = floor(g);
			vec2 f = fract(g);
			float frame = smoothstep(0.14, 0.2, f.x) * (1.0 - smoothstep(0.8, 0.86, f.x)) * smoothstep(0.2, 0.28, f.y) * (1.0 - smoothstep(0.72, 0.8, f.y));
			float seed = h21(cell * 0.37 + wp.xz * 0.013 + pat_v.z);
			float lit = step(seed, pat_b);
			vec3 wc = mix(col2.rgb, top_col.rgb, step(0.5, h21(cell + 5.1)));
			c = mix(c, c * 0.45, frame);
			e += wc * pat_s * frame * lit * (0.55 + 0.45 * h21(cell + 3.0));
		}
	} else if (pat == 4) {
		// twisted stripes around local Y (candy canes)
		float a = atan(lp.z, lp.x) / 6.2831853;
		float v = fract(lp.y * pat_s + a * pat_v.x);
		c = mix(c, col2.rgb, smoothstep(0.45, 0.52, v) * (1.0 - smoothstep(0.93, 1.0, v)));
	} else if (pat == 5) {
		// glowing lava veins in world space, stronger low down
		float n = fbm3(wp * pat_s);
		float vein = 1.0 - smoothstep(0.0, pat_v.x, abs(n - 0.5));
		float hm = clamp((wp.y - pat_v.y) / (pat_v.z - pat_v.y), 0.0, 1.0);
		hm = hm * hm * (3.0 - 2.0 * hm);
		c = mix(c, col2.rgb * 0.5, vein * hm);
		e += col2.rgb * pat_b * vein * hm;
	}
	if (pat == 6) {
		// lip roll: t = 0 where it meets the ground (centre height), 1 at its top
		float t = clamp(wp.y / pat_s, 0.0, 1.0);
		c *= mix(pat_v.x, 1.0, smoothstep(0.0, 0.85, t));
		float hl = smoothstep(0.6, 0.84, t) * (1.0 - smoothstep(0.95, 1.0, t) * 0.4);
		c = mix(c, col2.rgb, hl * pat_b);
		e += col2.rgb * hl * pat_v.z;
	}
	if (top_amt > 0.0) {
		float tn = wn.y + (vn3(wp * var_s * 0.7) - 0.5) * 0.25;
		c = mix(c, top_col.rgb, top_amt * smoothstep(top_lo, top_hi, tn));
	}
	if (var_amt > 0.0) c *= 1.0 + var_amt * (vn3(wp * var_s) - 0.5) * 2.0;
	if (ao_y1 != ao_y0) c *= mix(ao_min, 1.0, smoothstep(ao_y0, ao_y1, lp.y));
	if (bd_glow > 0.5) {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = e;
	} else {
		ALBEDO = c;
		ROUGHNESS = rough;
		SPECULAR = spec;
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION = e + bd_rim.rgb * bd_rim.a * rim * fr * (0.55 + 0.45 * clamp(wn.y + 0.5, 0.0, 1.0));
		if (back_lit > 0.0) BACKLIGHT = c * back_lit;
	}
}
"""

## Ground band surface: one procedural pattern per planet with bump from the pattern height.
const GROUND := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;
global uniform float bd_glow;
global uniform vec4 bd_rim;
uniform int kind = 0;
uniform vec4 c1 : source_color = vec4(1.0);
uniform vec4 c2 : source_color = vec4(0.5);
uniform vec4 c3 : source_color = vec4(1.0);
uniform vec4 ce : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform float ee = 0.0;
uniform float lip_z = -20.0;
uniform float bump = 1.0;
uniform float fade = 0.16;
uniform float lip_r = 0.2;
uniform float contact = 0.3;
varying vec3 wp;
%s
vec3 vor(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; vec2 best = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(h21(i + g), h21(i + g + 19.7)) * 0.8 + 0.1;
		vec2 r = g + o - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; best = i + g; } else if (d < d2) { d2 = d; }
	}
	return vec3(sqrt(d2) - sqrt(d1), best);
}
vec4 hexc(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec4 r = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 9.73);
	return r;
}
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void pat(vec2 q, out vec3 a, out float h, out float r, out vec3 e, out float sp) {
	float fz = q.y - lip_z; // distance in front of the lip
	e = vec3(0.0); sp = 0.35;
	if (kind == 0) {
		// mint frosting: smooth icing with soft spatula strokes
		float w = fbm2(q * 0.25);
		float st = 0.5 + 0.5 * sin(q.x * 1.3 + q.y * 0.5 + w * 5.0);
		h = 0.02 * st + 0.015 * fbm2(q * 0.9) + 0.003 * vn2(q * 14.0);
		a = mix(c2.rgb, c1.rgb, 0.7 + 0.3 * smoothstep(0.2, 0.9, st));
		a *= 0.95 + 0.1 * fbm2(q * 0.18 + 3.0);
		r = 0.5; sp = 0.45;
	} else if (kind == 1) {
		// warm sand with ripples and a wet glossy edge near the waterline
		float w = fbm2(q * 0.45);
		h = 0.014 * sin(q.x * 2.6 + q.y * 0.9 + w * 5.0) + 0.006 * vn2(q * 22.0);
		float g = vn2(q * 40.0);
		a = mix(c2.rgb, c1.rgb, 0.55 + h * 22.0) * (0.94 + 0.12 * g);
		float wet = 1.0 - smoothstep(0.35, 1.5 + 0.4 * sin(q.x * 0.9 + 1.0), fz);
		a = mix(a, c3.rgb, wet * 0.85);
		h = mix(h, 0.002 * vn2(q * 9.0), wet);
		float foam_y = 0.45 + 0.12 * sin(q.x * 1.7 + 0.6) + 0.06 * sin(q.x * 4.1);
		float foam = 1.0 - smoothstep(0.0, 0.06, abs(fz - foam_y));
		a = mix(a, vec3(1.0, 0.98, 0.94), foam * 0.8);
		r = mix(0.85, 0.12, wet); sp = mix(0.3, 0.8, wet);
	} else if (kind == 2) {
		// basalt tiles with thin glowing seams
		vec3 v = vor(q * vec2(0.5, 0.62));
		float edge = v.x;
		h = 0.05 * smoothstep(0.0, 0.12, edge) + 0.012 * fbm2(q * 3.0);
		float tone = 0.8 + 0.4 * h21(v.yz);
		a = c1.rgb * tone * (0.9 + 0.2 * fbm2(q * 2.5));
		float seam = 1.0 - smoothstep(0.015, 0.05, edge);
		a = mix(a, c2.rgb, seam);
		e = ce.rgb * ee * seam * (0.55 + 0.45 * vn2(q * 1.3 + 4.0));
		r = 0.35; sp = 0.55;
	} else if (kind == 3) {
		// packed snow: wind-smoothed drifts and blue shading
		float w = fbm2(q * 0.3);
		h = 0.05 * fbm2(q * 0.6 + 3.0) + 0.01 * sin(q.x * 1.6 + w * 6.0 + q.y * 0.7);
		a = mix(c2.rgb, c1.rgb, smoothstep(0.012, 0.05, h));
		vec2 gi = floor(q * 7.0);
		vec2 gf = fract(q * 7.0) - 0.5 - (vec2(h21(gi), h21(gi + 2.7)) - 0.5) * 0.6;
		float gl = step(0.93, h21(gi + 11.0)) * (1.0 - smoothstep(0.0, 0.07, length(gf)));
		e = vec3(0.8, 0.92, 1.0) * gl * 0.8;
		r = 0.6; sp = 0.5;
	} else if (kind == 4) {
		// night road: asphalt grain, lane dashes, glossy
		h = 0.006 * fbm2(q * 6.0);
		a = c1.rgb * (0.85 + 0.3 * fbm2(q * 2.2));
		float lane = (1.0 - smoothstep(0.0, 0.03, abs(fz - 3.6) - 0.09)) * step(0.45, fract(q.x / 2.6));
		float lane2 = (1.0 - smoothstep(0.0, 0.02, abs(fz - 0.55) - 0.035));
		a = mix(a, c3.rgb, lane * 0.85 + lane2 * 0.5);
		e = (ce.rgb * ee * 0.2) * lane2 + c3.rgb * lane * ee * 0.05;
		float seamz = 1.0 - smoothstep(0.0, 0.03, abs(fract(q.x / 3.7 + 0.2) - 0.5) - 0.495);
		a *= 1.0 - seamz * 0.25;
		r = 0.75; sp = 0.12;
	} else if (kind == 5) {
		// vivid grass turf: soft mowing stripes and blade grain
		float patch = fbm2(q * 0.35);
		float blade = vn2(q * vec2(34.0, 18.0));
		h = 0.012 * blade + 0.03 * fbm2(q * 0.8);
		a = mix(c2.rgb, c1.rgb, 0.45 + 0.5 * smoothstep(0.3, 0.7, patch)) * (0.88 + 0.22 * blade);
		a = mix(a, c3.rgb, 0.22 * smoothstep(0.62, 0.9, fbm2(q * 0.5 + 7.0)));
		r = 0.75; sp = 0.25;
	} else if (kind == 6) {
		// desert sand: long wind ripples
		float w = fbm2(q * 0.35);
		float rip = sin(q.y * 4.2 + q.x * 0.5 + w * 6.0);
		h = 0.02 * rip + 0.006 * vn2(q * 20.0);
		a = mix(c2.rgb, c1.rgb, 0.5 + 0.5 * rip) * (0.95 + 0.1 * vn2(q * 35.0));
		r = 0.85; sp = 0.25;
	} else {
		// crystal platform: faceted hex tiles with glowing edges
		vec4 hx = hexc(q * vec2(0.62, 0.75));
		float dd = hexd(hx.xy);
		float edge = 0.5 - dd;
		float facet = dd;
		h = 0.08 * smoothstep(0.0, 0.1, edge) - 0.06 * facet;
		float tone = h21(hx.zw);
		a = mix(c1.rgb, c2.rgb, tone * 0.6 + 0.4 * smoothstep(0.35, 0.0, dd));
		float glow = 1.0 - smoothstep(0.01, 0.045, edge);
		a = mix(a, ce.rgb, glow * 0.6);
		e = ce.rgb * ee * (glow + 0.12 * smoothstep(0.3, 0.0, dd) * step(0.75, tone));
		r = 0.12; sp = 0.75;
	}
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz;
	vec3 a; float h; float r; vec3 e; float sp;
	pat(q, a, h, r, e, sp);
	vec3 a2; float hx; float r2; vec3 e2; float s2;
	float eps = 0.015;
	pat(q + vec2(eps, 0.0), a2, hx, r2, e2, s2);
	float hz;
	pat(q + vec2(0.0, eps), a2, hz, r2, e2, s2);
	vec3 nw = normalize(vec3(-(hx - h) / eps * bump, 1.0, -(hz - h) / eps * bump));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fz = q.y - lip_z;
	a *= 1.0 - fade * smoothstep(1.5, 9.5, fz);
	a *= 1.0 - contact * (1.0 - smoothstep(lip_r * 0.9, lip_r + 0.55, fz));
	if (bd_glow > 0.5) {
		ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = e;
	} else {
		ALBEDO = a; ROUGHNESS = r; SPECULAR = sp;
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION = e + bd_rim.rgb * bd_rim.a * fr * 0.25;
	}
}
"""

## Lagoon water: shallow-to-deep colour, reef patches, small waves (bump fades with distance), glints from the key.
const WATER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;
global uniform float bd_glow;
global uniform vec4 bd_rim;
uniform vec4 shallow : source_color = vec4(0.3, 0.9, 0.85, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.6, 0.8, 1.0);
uniform vec4 far_c : source_color = vec4(0.4, 0.7, 0.9, 1.0);
uniform vec4 reef : source_color = vec4(0.9, 0.5, 0.6, 1.0);
uniform vec4 lum : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform float lum_e = 0.0;
uniform float wave = 1.0;
uniform float d_shallow = 70.0;
uniform vec3 glint_dir = vec3(0.5, 0.6, -0.3);
uniform float glint = 1.0;
uniform vec4 glint_c : source_color = vec4(1.0, 0.95, 0.85, 1.0);
varying vec3 wp;
%s
float wh(vec2 p) {
	return sin(p.x * 1.1 + p.y * 0.4) * 0.5 + sin(p.x * 2.3 - p.y * 1.7 + 1.3) * 0.25 + (vn2(p * 2.2) - 0.5) * 0.6;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = -wp.z;
	float t = smoothstep(18.0, d_shallow, d);
	vec3 c = mix(shallow.rgb, deep.rgb, t);
	c = mix(c, far_c.rgb, smoothstep(d_shallow * 1.5, 1800.0, d));
	float rp = fbm2(wp.xz * vec2(0.22, 0.13) + 3.0);
	float rm = smoothstep(0.56, 0.68, rp) * (1.0 - smoothstep(26.0, d_shallow * 1.2, d));
	c = mix(c, reef.rgb, rm * 0.38);
	float s = wave * 0.22 / (1.0 + d * 0.035);
	vec2 q = wp.xz * vec2(0.9, 1.6);
	float h0 = wh(q);
	float hx = wh(q + vec2(0.05, 0.0));
	float hz = wh(q + vec2(0.0, 0.05));
	vec3 nw = normalize(vec3(-(hx - h0) / 0.05 * s, 1.0, -(hz - h0) / 0.05 * s));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float edge = 1.0 - smoothstep(0.0, 2.5, d - 19.0);
	float spark = smoothstep(0.72, 0.8, vn2(wp.xz * 1.3)) * rm;
	vec3 e = lum.rgb * lum_e * (spark * 0.7 + edge * 0.6) * (0.6 + 0.4 * vn2(wp.xz * 0.7));
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rr = reflect(-vw, normalize(vec3(-(hx - h0) / 0.05 * s * 3.0, 1.0, -(hz - h0) / 0.05 * s * 3.0)));
	float gl = pow(max(dot(rr, normalize(glint_dir)), 0.0), 900.0) * glint * (1.0 - smoothstep(600.0, 3000.0, d));
	e += glint_c.rgb * gl * 6.0;
	if (bd_glow > 0.5) {
		ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = e;
	} else {
		ALBEDO = c;
		ROUGHNESS = 0.35;
		SPECULAR = 0.12;
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
		EMISSION = e + bd_rim.rgb * fr * 0.12;
	}
}
"""

## Sky backdrop in image space: every view ray is mapped back to the final pixel (px, py) it covers, so the
## gradient stops, the sun/moon and the sky effects are laid out in exact backdrop pixels. The radiance cubemap
## (ambient light and reflections for the scenery) gets a plain zenith/horizon/ground gradient instead.
const SKY := """
shader_type sky;
uniform vec4 c0 : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform vec4 c1 : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 c2 : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform vec4 c3 : source_color = vec4(1.0, 0.9, 0.9, 1.0);
uniform vec4 c4 : source_color = vec4(1.0, 0.9, 0.9, 1.0);
uniform vec4 ys = vec4(0.0, 800.0, 1300.0, 1580.0);
uniform vec2 sun = vec2(1220.0, 360.0);
uniform float sun_r = 46.0;
uniform vec4 sun_c : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform vec4 halo_c : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float halo_r = 150.0;
uniform float halo_a = 0.55;
uniform float glow_r = 700.0;
uniform float glow_a = 0.25;
uniform float moon = 0.0;
uniform float stars = 0.0;
uniform vec4 star_c : source_color = vec4(1.0);
uniform float aurora = 0.0;
uniform vec4 au1 : source_color = vec4(0.3, 1.0, 0.7, 1.0);
uniform vec4 au2 : source_color = vec4(0.6, 0.4, 1.0, 1.0);
uniform vec4 au_p = vec4(560.0, 0.0, 1.0, 0.0);
uniform float nebula = 0.0;
uniform vec4 nb1 : source_color = vec4(1.0, 0.3, 0.7, 1.0);
uniform vec4 nb2 : source_color = vec4(0.4, 0.3, 1.0, 1.0);
uniform vec4 nb3 : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float wisps = 0.0;
uniform vec4 wisp_c : source_color = vec4(1.0);
uniform vec4 wisp_c2 : source_color = vec4(1.0);
uniform vec4 wisp_y = vec4(120.0, 520.0, 1100.0, 1520.0);
uniform vec4 amb_top : source_color = vec4(0.4, 0.6, 1.0, 1.0);
uniform vec4 amb_hor : source_color = vec4(0.8, 0.85, 1.0, 1.0);
uniform vec4 amb_gnd : source_color = vec4(0.4, 0.35, 0.3, 1.0);
uniform float amb_e = 1.0;
uniform float FL = 2400.0;
uniform float HZ = 1580.0;
%s
vec3 grad(float y) {
	vec3 c = c0.rgb;
	c = mix(c, c1.rgb, smoothstep(ys.x, ys.y, y));
	c = mix(c, c2.rgb, smoothstep(ys.y, ys.z, y));
	c = mix(c, c3.rgb, smoothstep(ys.z, ys.w, y));
	c = mix(c, c4.rgb, smoothstep(ys.w, 2400.0, y));
	return c;
}
float star_layer(vec2 p, float cell, float pw, float seed) {
	vec2 g = floor(p / cell);
	vec2 f = p - g * cell;
	float r = h21(g + seed);
	float b = pow(r, pw);
	float rad = mix(0.6, 2.0, b);
	vec2 sp = (vec2(h21(g + seed + 3.1), h21(g + seed + 7.7)) * 0.7 + 0.15) * cell;
	float d = length(f - sp);
	float tw = 0.6 + 0.4 * h21(g + seed + 1.3);
	return b * tw * (exp(-d * d / (rad * rad)) + 0.18 * b * exp(-d / 6.0));
}
void sky() {
	if (AT_CUBEMAP_PASS) {
		float y = EYEDIR.y;
		vec3 c = mix(amb_gnd.rgb, amb_hor.rgb, smoothstep(-0.35, 0.0, y));
		c = mix(c, amb_top.rgb, smoothstep(0.02, 0.75, y));
		COLOR = c * amb_e;
	} else {
		float z = max(-EYEDIR.z, 0.0001);
		vec2 p = vec2(700.0 + FL * EYEDIR.x / z, HZ - FL * EYEDIR.y / z);
		vec3 c = grad(p.y);
		// nebula clouds
		if (nebula > 0.0) {
			vec2 q = p * 0.0013;
			vec2 w = vec2(fbm2(q + vec2(1.7, 9.2)), fbm2(q + vec2(8.3, 2.8)));
			float n = fbm2(q * 1.3 + w * 1.9);
			float band = exp(-pow((p.y - (300.0 + p.x * 0.55)) / 520.0, 2.0)) * 0.75 + 0.35;
			float calm = 1.0 - 0.6 * exp(-pow((p.x - 700.0) / 430.0, 2.0) - pow((p.y - 950.0) / 520.0, 2.0));
			band *= calm;
			float dens = smoothstep(0.38, 0.8, n) * band;
			vec3 nc = mix(nb1.rgb, nb2.rgb, smoothstep(0.35, 0.65, w.x));
			nc = mix(nc, nb3.rgb, smoothstep(0.55, 0.85, w.y) * 0.8);
			float dust = smoothstep(0.55, 0.75, fbm2(q * 2.3 + 5.0)) * 0.5;
			c = mix(c, c * 0.65, dust * band);
			c += nc * dens * nebula;
			c += nc * 0.15 * nebula * smoothstep(0.2, 0.9, n) * band;
		}
		// stars
		if (stars > 0.0) {
			float fade = 1.0 - smoothstep(HZ - 700.0, HZ - 50.0, p.y);
			float s = star_layer(p, 23.0, 9.0, 0.0) + star_layer(p, 47.0, 5.0, 11.0) + star_layer(p, 113.0, 2.5, 27.0) * 1.3;
			c += star_c.rgb * s * stars * fade;
		}
		// aurora ribbon
		if (aurora > 0.0) {
			float x = p.x;
			float yc = au_p.x + 70.0 * sin(x * 0.0042 + 1.3) + 35.0 * sin(x * 0.0105 + 0.4) + (x - 700.0) * au_p.y;
			float dy = p.y - yc;
			float rays = 0.45 + 0.55 * vn2(vec2(x * 0.03, 0.0)) * (0.55 + 0.45 * vn2(vec2(x * 0.009 + 3.0, p.y * 0.003)));
			float curtain = smoothstep(-300.0 * au_p.z, -10.0, dy) * (1.0 - smoothstep(0.0, 36.0, dy));
			float edge = exp(-pow(dy / 70.0, 2.0));
			float k = clamp(-dy / (300.0 * au_p.z), 0.0, 1.0);
			vec3 ac = mix(au1.rgb, au2.rgb, smoothstep(0.1, 0.9, k));
			float fadex = smoothstep(-200.0, 250.0, x) * (1.0 - smoothstep(1150.0, 1600.0, x));
			c += ac * (curtain * rays * 0.55 + edge * 0.22) * aurora * fadex * (1.0 - k * 0.6);
		}
		// thin wispy clouds in two bands
		if (wisps > 0.0) {
			float b1 = smoothstep(wisp_y.x - 60.0, wisp_y.x + 80.0, p.y) * (1.0 - smoothstep(wisp_y.y - 100.0, wisp_y.y, p.y));
			float b2 = smoothstep(wisp_y.z - 60.0, wisp_y.z + 100.0, p.y) * (1.0 - smoothstep(wisp_y.w - 120.0, wisp_y.w, p.y));
			float side = 0.35 + 0.65 * smoothstep(250.0, 700.0, abs(p.x - 700.0));
			float n = fbm2(vec2(p.x * 0.0022, p.y * 0.011) + vec2(3.0, 1.0));
			float n2 = fbm2(vec2(p.x * 0.0045, p.y * 0.02) + vec2(9.0, 4.0));
			float m = smoothstep(0.48, 0.78, n * 0.75 + n2 * 0.35) * (b1 * side + b2);
			vec3 wc = mix(wisp_c2.rgb, wisp_c.rgb, smoothstep(0.5, 0.85, n2));
			c = mix(c, wc, m * wisps);
		}
		// sun or moon
		float d = length(p - sun);
		c += halo_c.rgb * glow_a * exp(-d / glow_r);
		c = mix(c, halo_c.rgb, halo_a * exp(-pow(d / halo_r, 2.0)));
		float disc = 1.0 - smoothstep(sun_r - 1.2, sun_r + 1.2, d);
		vec3 sc = sun_c.rgb;
		if (moon > 0.5) {
			vec2 lq = (p - sun) / sun_r;
			float mare = smoothstep(0.5, 0.7, fbm2(lq * 2.2 + 4.0));
			float cr = smoothstep(0.62, 0.7, vn2(lq * 6.0 + 1.0)) * 0.5;
			sc = sun_c.rgb * (1.0 - 0.16 * mare - 0.1 * cr) * (0.9 + 0.1 * (1.0 - length(lq + vec2(0.25, 0.25))));
		}
		c = mix(c, sc, disc);
		COLOR = c;
	}
}
"""

static func _shader(key: String, code: String) -> Shader:
	if not _sh.has(key):
		var s := Shader.new()
		if code.contains("%s"):
			s.code = code % NOISE_FN
		else:
			s.code = code
		_sh[key] = s
	return _sh[key]

static func mat(c: Color, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("surf", SURF)
	m.set_shader_parameter("albedo", c)
	for k in o:
		m.set_shader_parameter(k, o[k])
	return m

static func ground_mat(kind: int, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("ground", GROUND)
	m.set_shader_parameter("kind", kind)
	for k in o:
		m.set_shader_parameter(k, o[k])
	return m

static func water_mat(o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("water", WATER)
	for k in o:
		m.set_shader_parameter(k, o[k])
	return m

static func sky_mat(o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("sky", SKY)
	m.set_shader_parameter("FL", F)
	m.set_shader_parameter("HZ", YH)
	for k in o:
		m.set_shader_parameter(k, o[k])
	return m

# ------------------------------------------------------------------ meshes
static func _mesh(V: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array, C := PackedColorArray(), UV := PackedVector2Array()) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	if C.size() == V.size():
		arr[Mesh.ARRAY_COLOR] = C
	if UV.size() == V.size():
		arr[Mesh.ARRAY_TEX_UV] = UV
	if I.size() > 0:
		arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Heightfield over a screen-aligned trapezoid: columns run from px0 to px1 (final pixels) at every depth, rows are
## spaced geometrically from d0 to d1, so the triangle density is even on screen.
## hf(x, d) -> height; cf(pos, normal) -> Color.
static func terrain(into: Node3D, m: Material, d0: float, d1: float, nx: int, nz: int, hf: Callable, cf: Callable, px0 := -260.0, px1 := 1660.0) -> MeshInstance3D:
	var V := PackedVector3Array()
	var cols := nx + 1
	for j in nz + 1:
		var d := d0 * pow(d1 / d0, float(j) / nz)
		for i in cols:
			var x := wx(lerpf(px0, px1, float(i) / nx), d)
			var h: float = hf.call(x, d)
			V.append(Vector3(x, h, -d))
	var N := PackedVector3Array()
	N.resize(V.size())
	for j in nz + 1:
		for i in cols:
			var ax := V[j * cols + mini(i + 1, nx)] - V[j * cols + maxi(i - 1, 0)]
			var az := V[mini(j + 1, nz) * cols + i] - V[maxi(j - 1, 0) * cols + i]
			var n := az.cross(ax).normalized()
			if n.y < 0.0:
				n = -n
			N[j * cols + i] = n
	var C := PackedColorArray()
	for k in V.size():
		var cc: Color = cf.call(V[k], N[k])
		C.append(Color(cc.srgb_to_linear(), cc.a))
	var I := PackedInt32Array()
	for j in nz:
		for i in nx:
			var a := j * cols + i
			I.append_array([a, a + 1, a + cols + 1, a, a + cols + 1, a + cols])
	K._orient(V, N, I)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(V, N, I, C)
	mi.material_override = m
	into.add_child(mi)
	return mi

## Lathe whose radius wobbles around the axis (rocks, mesas, volcanoes, floating islands).
## prof = (radius, y) bottom -> top. wob = relative radius noise, freq = lobes around the axis.
static func blob_mesh(prof: PackedVector2Array, seg: int, wob: float, freq: float, seed: int, flat := false, ywob := 0.0) -> ArrayMesh:
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.frequency = 1.0
	fn.fractal_octaves = 3
	var cnt := prof.size()
	var V := PackedVector3Array()
	var I := PackedInt32Array()
	for j in seg + 1:
		var a := TAU * (j % seg) / seg
		for i in cnt:
			var t := float(i) / maxf(cnt - 1, 1)
			var nn := fn.get_noise_3d(cos(a) * freq * 0.3, sin(a) * freq * 0.3, t * 1.6)
			var r := prof[i].x * (1.0 + wob * nn)
			var y := prof[i].y + ywob * fn.get_noise_3d(cos(a) * freq * 0.5 + 9.0, sin(a) * freq * 0.5, t)
			V.append(Vector3(r * cos(a), y, r * sin(a)))
	for j in seg:
		for i in cnt - 1:
			var a0 := j * cnt + i
			var b0 := (j + 1) * cnt + i
			I.append_array([a0, b0, b0 + 1, a0, b0 + 1, a0 + 1])
	# caps
	var bot := V.size()
	V.append(Vector3(0, prof[0].y, 0))
	var top := V.size()
	V.append(Vector3(0, prof[cnt - 1].y, 0))
	for j in seg:
		I.append_array([bot, (j + 1) * cnt, j * cnt])
		I.append_array([top, j * cnt + cnt - 1, (j + 1) * cnt + cnt - 1])
	if flat:
		return flat_mesh(V, I)
	var N := _smooth_normals(V, I)
	return _mesh(V, N, I)

## +1 when the cross products of I's triangles point away from the mesh centre, -1 otherwise.
static func _face_sign(V: PackedVector3Array, I: PackedInt32Array) -> float:
	var cen := Vector3.ZERO
	for v in V:
		cen += v
	cen /= maxf(V.size(), 1)
	var acc := 0.0
	for t in range(0, I.size(), 3):
		var a := V[I[t]]
		var b := V[I[t + 1]]
		var c := V[I[t + 2]]
		acc += (b - a).cross(c - a).dot((a + b + c) / 3.0 - cen)
	return 1.0 if acc >= 0.0 else -1.0

static func _smooth_normals(V: PackedVector3Array, I: PackedInt32Array) -> PackedVector3Array:
	var sg := _face_sign(V, I)
	var N := PackedVector3Array()
	N.resize(V.size())
	for t in range(0, I.size(), 3):
		var a := V[I[t]]
		var b := V[I[t + 1]]
		var c := V[I[t + 2]]
		var fn := (b - a).cross(c - a) * sg
		N[I[t]] += fn
		N[I[t + 1]] += fn
		N[I[t + 2]] += fn
	# weld coincident vertices (lathe seams, caps)
	var key := {}
	for i in V.size():
		var k := Vector3i(roundi(V[i].x * 1000.0), roundi(V[i].y * 1000.0), roundi(V[i].z * 1000.0))
		if key.has(k):
			var j: int = key[k]
			N[j] += N[i]
		else:
			key[k] = i
	for i in V.size():
		var k := Vector3i(roundi(V[i].x * 1000.0), roundi(V[i].y * 1000.0), roundi(V[i].z * 1000.0))
		var j: int = key[k]
		N[i] = N[j].normalized()
	K._orient(V, N, I)
	return N

## Faceted copy of an indexed mesh: one normal per triangle, oriented consistently outwards.
static func flat_mesh(V: PackedVector3Array, I: PackedInt32Array) -> ArrayMesh:
	var sg := _face_sign(V, I)
	var V2 := PackedVector3Array()
	var N2 := PackedVector3Array()
	for t in range(0, I.size(), 3):
		var a := V[I[t]]
		var b := V[I[t + 1]]
		var c := V[I[t + 2]]
		var fn := (b - a).cross(c - a)
		if fn.length_squared() < 1e-14:
			continue
		fn = fn.normalized() * sg
		V2.append_array(PackedVector3Array([a, b, c]))
		N2.append_array(PackedVector3Array([fn, fn, fn]))
	var I2 := PackedInt32Array()
	for i in V2.size():
		I2.append(i)
	K._orient(V2, N2, I2)
	return _mesh(V2, N2, I2)

## Lumpy rock: icosphere-ish sphere displaced by noise. Diameter about 1.
static func rock_mesh(seed: int, lump := 0.35, seg := 14, flat := true) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = seg
	sm.rings = seg / 2
	var arr := sm.get_mesh_arrays()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.frequency = 1.3
	for i in V.size():
		var v := V[i]
		var n := fn.get_noise_3dv(v * 2.0)
		V[i] = v * (1.0 + lump * n)
	if flat:
		return flat_mesh(V, I)
	return _mesh(V, _smooth_normals(V, I), I)

# ------------------------------------------------------------------ props
static func ball(into: Node3D, m: Material, at: Vector3, dia: Vector3, seg := 32) -> MeshInstance3D:
	return K.ball(into, m, at, dia, Vector3.ZERO, seg)

## Cumulus puff cluster. w = width in world units, base centre at `at`.
static func cloud(into: Node3D, at: Vector3, w: float, m: Material, rng: RandomNumberGenerator, tall := 1.0) -> Node3D:
	var g := K.group(into, at)
	var n := 6 + rng.randi() % 4
	for i in n:
		var t := (float(i) / (n - 1)) * 2.0 - 1.0
		var r := w * (0.13 + 0.13 * (1.0 - t * t)) * rng.randf_range(0.8, 1.25) * (0.8 + 0.2 * tall)
		var x := t * w * 0.42 + rng.randf_range(-0.03, 0.03) * w
		var y := r * 0.45 + w * 0.08 * (1.0 - absf(t)) * tall * rng.randf_range(0.6, 1.2)
		K.ball(g, m, Vector3(x, y, rng.randf_range(-0.08, 0.08) * w), Vector3(r * 2.0, r * 1.85, r * 1.7), Vector3.ZERO, 28)
	for i in 2 + rng.randi() % 3:
		var x := rng.randf_range(-0.22, 0.22) * w
		var r := w * rng.randf_range(0.12, 0.2) * tall
		K.ball(g, m, Vector3(x, w * 0.2 * tall + r * 0.3, rng.randf_range(-0.05, 0.05) * w), Vector3(r * 2.0, r * 1.9, r * 1.7), Vector3.ZERO, 28)
	K.ball(g, m, Vector3(0, w * 0.02, 0), Vector3(w * 1.02, w * 0.12, w * 0.4), Vector3.ZERO, 28)
	return g

## Lollipop tree: stick + flat swirl disc facing the camera.
static func lollipop(into: Node3D, base: Vector3, h: float, c1: Color, c2: Color, stick: Material, rng: RandomNumberGenerator, glow := 0.0) -> Node3D:
	var g := K.group(into, base, Vector3(0, 0, rng.randf_range(-7, 7)))
	K.cyl(g, stick, Vector3(0, h * 0.4, 0), h * 0.028, h * 0.034, h * 0.8, Vector3.ZERO, 12)
	var r := h * rng.randf_range(0.24, 0.3)
	var disc := mat(c1, {"pat": 1, "col2": c2, "pat_s": 1.6 / r, "pat_v": Vector4(2.0, 0, 0, 0), "rough": 0.25, "spec": 0.6, "rim": 0.6, "emit": c1, "emit_e": glow})
	var dm := CylinderMesh.new()
	dm.top_radius = r
	dm.bottom_radius = r
	dm.height = r * 0.32
	dm.radial_segments = 40
	K.put(g, dm, disc, Vector3(0, h * 0.8 + r * 0.6, 0), Vector3(90, rng.randf_range(-20, 20), 0))
	return g

static func gumdrop(into: Node3D, base: Vector3, r: float, c: Color, glow := 0.0) -> MeshInstance3D:
	var m := mat(c, {"rough": 0.35, "spec": 0.5, "rim": 0.8, "var_amt": 0.12, "var_s": 14.0 / r, "emit": c, "emit_e": glow, "back_lit": 0.3})
	var prof := PackedVector2Array([Vector2(0, 0), Vector2(r * 0.95, 0.0), Vector2(r, r * 0.12), Vector2(r * 0.92, r * 0.55), Vector2(r * 0.72, r * 0.95), Vector2(r * 0.42, r * 1.18), Vector2(0, r * 1.26)])
	return K.lathe(into, m, prof, base, Vector3.ZERO, 32)

## Round-canopy tree (jungle, candy).
static func round_tree(into: Node3D, base: Vector3, h: float, trunk: Material, leaf: Material, rng: RandomNumberGenerator, puffs := 5) -> Node3D:
	var g := K.group(into, base)
	K.cyl(g, trunk, Vector3(0, h * 0.35, 0), h * 0.035, h * 0.06, h * 0.7, Vector3.ZERO, 10)
	var cr := h * 0.32
	for i in puffs:
		var a := TAU * i / puffs + rng.randf_range(-0.4, 0.4)
		var rr := cr * rng.randf_range(0.55, 0.8)
		var off := Vector3(cos(a) * cr * 0.55, rng.randf_range(-0.15, 0.25) * cr, sin(a) * cr * 0.35)
		K.ball(g, leaf, Vector3(0, h * 0.72, 0) + off, Vector3.ONE * rr * 2.0, Vector3.ZERO, 20)
	K.ball(g, leaf, Vector3(0, h * 0.82, 0), Vector3.ONE * cr * 1.5, Vector3.ZERO, 24)
	return g

## Pine: stacked cones (snow comes from the material's top_amt).
static func pine(into: Node3D, base: Vector3, h: float, leaf: Material, trunk: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(0, 360), 0))
	K.cyl(g, trunk, Vector3(0, h * 0.08, 0), h * 0.03, h * 0.04, h * 0.16, Vector3.ZERO, 8)
	var tiers := 4
	for i in tiers:
		var t := float(i) / tiers
		var w := h * (0.3 - t * 0.19)
		var y0 := h * (0.12 + t * 0.2)
		var th := h * (0.4 - t * 0.04)
		K.cyl(g, leaf, Vector3(0, y0 + th * 0.5, 0), 0.0, w, th, Vector3.ZERO, 12)
	return g

## Palm: curved ringed trunk and drooping fronds.
static func palm(into: Node3D, base: Vector3, h: float, trunk: Material, leaf: Material, rng: RandomNumberGenerator, lean := 1.0) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(-40, 40), 0))
	var bend := h * 0.22 * lean * (1.0 if rng.randf() < 0.5 else -1.0)
	var pts := []
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		pts.append(Vector3(bend * t * t, h * t, 0))
	var path := PackedVector3Array(pts)
	var radii := PackedFloat32Array()
	for i in n + 1:
		var t := float(i) / n
		radii.append(h * (0.045 - 0.018 * t) * (1.0 + 0.12 * (1.0 if i % 2 == 0 else -1.0)))
	K.tube(g, trunk, path, radii, 10, true)
	var top: Vector3 = pts[n]
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var fpts := []
		var L := h * rng.randf_range(0.42, 0.55)
		for k in 6:
			var t := float(k) / 5.0
			fpts.append(top + dir * L * t + Vector3(0, L * (0.25 * t - 0.75 * t * t), 0))
		var fp := PackedVector3Array(fpts)
		var fr := PackedFloat32Array([h * 0.02, h * 0.05, h * 0.06, h * 0.05, h * 0.035, h * 0.01])
		var mi := MeshInstance3D.new()
		mi.mesh = K.tube_mesh(fp, fr, 8)
		mi.material_override = leaf
		g.add_child(mi)
		mi.scale = Vector3(1, 0.45, 1)
		mi.position = top * Vector3(0, 0.55, 0)
	K.ball(g, trunk, top, Vector3.ONE * h * 0.08, Vector3.ZERO, 12)
	return g

## Faceted crystal: hexagonal prism with a pointed tip. h tall, r radius.
static func crystal_mesh(h: float, r: float, sides := 6) -> ArrayMesh:
	var prof := PackedVector2Array([Vector2(0, -h * 0.05), Vector2(r * 0.85, 0.0), Vector2(r, h * 0.12), Vector2(r * 0.92, h * 0.72), Vector2(0, h)])
	var lm := K.lathe_mesh(prof, sides)
	var arr := lm.surface_get_arrays(0)
	return flat_mesh(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX])

static func crystal_cluster(into: Node3D, base: Vector3, h: float, m: Material, rng: RandomNumberGenerator, n := 5) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(0, 360), 0))
	for i in n:
		var hh := h * (1.0 if i == 0 else rng.randf_range(0.35, 0.7))
		var tilt := Vector3(rng.randf_range(-28, 28), rng.randf_range(0, 360), rng.randf_range(-28, 28)) if i > 0 else Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		var off := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * h * 0.12 * (0.0 if i == 0 else 1.0)
		K.put(g, crystal_mesh(hh, hh * 0.16), m, off, tilt)
	return g

static func cactus(into: Node3D, base: Vector3, h: float, m: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(0, 360), 0))
	var r := h * 0.13
	K.capsule(g, m, Vector3(0, h * 0.5, 0), r, h)
	for side in [-1.0, 1.0]:
		if rng.randf() < 0.85:
			var ay := h * rng.randf_range(0.35, 0.55)
			var ah := h * rng.randf_range(0.3, 0.45)
			var ar := r * 0.72
			var path := K.spline([Vector3(0, ay, 0), Vector3(side * r * 2.0, ay, 0), Vector3(side * r * 2.4, ay + ah * 0.3, 0), Vector3(side * r * 2.4, ay + ah, 0)], 6)
			K.tube(g, m, path, ar, 14, true)
	return g

## Building with a window grid. size in world units; windows per unit in `wpu`.
static func building(into: Node3D, base: Vector3, size: Vector3, wall: Color, win: Color, win2: Color, lit: float, energy: float, wpu: Vector2, seed: float) -> MeshInstance3D:
	var m := mat(wall, {"pat": 3, "col2": win, "top_col": win2, "pat_b": lit, "pat_s": energy, "pat_v": Vector4(wpu.x, wpu.y, seed, 0), "rough": 0.5, "spec": 0.4, "rim": 0.7})
	return K.box(into, m, base + Vector3(0, size.y * 0.5, 0), size, minf(size.x, size.z) * 0.04)

## Coral head: a few rounded branches (capsules) and a brain-coral dome. Size = overall height.
static func coral(into: Node3D, base: Vector3, h: float, c: Color, rng: RandomNumberGenerator, glow := 0.0) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(0, 360), 0))
	var m := mat(c, {"rough": 0.6, "spec": 0.3, "rim": 0.6, "var_amt": 0.15, "var_s": 6.0 / h, "emit": c, "emit_e": glow, "back_lit": 0.3})
	if rng.randf() < 0.45:
		K.ball(g, m, Vector3(0, h * 0.25, 0), Vector3(h * 1.1, h * 0.75, h * 0.95), Vector3.ZERO, 24)
	else:
		for i in 5 + rng.randi() % 3:
			var a := rng.randf_range(0, TAU)
			var tilt := rng.randf_range(10, 38)
			var L := h * rng.randf_range(0.55, 1.0)
			var dir := Vector3(sin(deg_to_rad(tilt)) * cos(a), cos(deg_to_rad(tilt)), sin(deg_to_rad(tilt)) * sin(a))
			var cap := K.capsule(g, m, dir * L * 0.5, h * 0.09, L)
			cap.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	return g

## Island: low rounded hill with a sand rim, palms on top. w = diameter.
static func island(into: Node3D, base: Vector3, w: float, h: float, sand: Material, green: Material, trunk: Material, leaf: Material, rng: RandomNumberGenerator, palms := 3) -> Node3D:
	var g := K.group(into, base)
	var prof := PackedVector2Array([Vector2(w * 0.5, -h * 0.2), Vector2(w * 0.5, 0.0), Vector2(w * 0.42, h * 0.12), Vector2(w * 0.3, h * 0.16)])
	K.put(g, blob_mesh(prof, 40, 0.18, 2.0, rng.randi()), sand, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.55))
	var gp := PackedVector2Array([Vector2(w * 0.38, 0.0), Vector2(w * 0.34, h * 0.4), Vector2(w * 0.22, h * 0.85), Vector2(w * 0.08, h), Vector2(0.0, h * 1.02)])
	K.put(g, blob_mesh(gp, 40, 0.22, 2.5, rng.randi()), green, Vector3(rng.randf_range(-0.05, 0.05) * w, 0, 0), Vector3.ZERO, Vector3(1, 1, 0.55))
	for i in palms:
		var px := rng.randf_range(-0.3, 0.3) * w
		var ph := h * rng.randf_range(1.0, 1.6)
		palm(g, Vector3(px, h * 0.4 * (1.0 - absf(px) / (w * 0.4)), rng.randf_range(-0.05, 0.05) * w), ph, trunk, leaf, rng, 0.8)
	return g

## Volcano: wide cone with a crater; lava veins glow from the material (pattern 5), crater glow disc inside.
static func volcano(into: Node3D, base: Vector3, R: float, H: float, rock: Material, hot: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base)
	var cr := R * 0.16
	var prof := PackedVector2Array([Vector2(R, -H * 0.05), Vector2(R * 0.85, H * 0.08), Vector2(R * 0.55, H * 0.35), Vector2(R * 0.32, H * 0.68), Vector2(cr * 1.25, H * 0.95), Vector2(cr, H), Vector2(cr * 0.8, H * 0.93)])
	K.put(g, blob_mesh(prof, 64, 0.12, 4.0, rng.randi(), false, H * 0.01), rock)
	K.put(g, CylinderMesh.new(), hot, Vector3(0, H * 0.935, 0), Vector3.ZERO, Vector3(cr * 1.7, 0.02 * H, cr * 1.7))
	return g

## Mesa / butte: steep strata walls on a talus slope, flat top.
static func mesa(into: Node3D, base: Vector3, r: float, h: float, m: Material, rng: RandomNumberGenerator, sx := 1.0) -> MeshInstance3D:
	var prof := PackedVector2Array([Vector2(r * 1.5, -h * 0.05), Vector2(r * 1.25, h * 0.12), Vector2(r * 1.04, h * 0.3), Vector2(r, h * 0.55), Vector2(r * 0.97, h * 0.92), Vector2(r * 0.9, h), Vector2(r * 0.6, h * 1.01), Vector2(0, h * 1.01)])
	return K.put(into, blob_mesh(prof, 48, 0.16, 3.0, rng.randi(), true, 0.0), m, base, Vector3(0, rng.randf_range(0, 360), 0), Vector3(sx, 1, 1))

## Natural rock arch: a thick tube along a squashed half circle with lumpy radius.
static func arch(into: Node3D, base: Vector3, span: float, h: float, thick: float, m: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(-20, 20), 0))
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 25:
		var a := PI * i / 24.0
		pts.append(Vector3(-cos(a) * span * 0.5, sin(a) * h, 0))
		radii.append(thick * (1.0 + 0.35 * absf(cos(a)) + 0.12 * sin(a * 7.0 + 1.0)))
	K.tube(g, m, pts, radii, 14, true)
	for side in [-1.0, 1.0]:
		K.put(g, rock_mesh(rng.randi(), 0.3), m, Vector3(side * span * 0.5, thick * 0.3, 0), Vector3.ZERO, Vector3(thick * 3.0, thick * 2.0, thick * 2.6))
	return g

## Stepped temple with a stair and a shrine on top. s = base width.
static func temple(into: Node3D, base: Vector3, w: float, stone: Material, dark: Material, glow_m: Material) -> Node3D:
	var g := K.group(into, base, Vector3(0, 8, 0))
	var steps := 5
	var y := 0.0
	for i in steps:
		var t := float(i) / steps
		var sw := w * (1.0 - t * 0.62)
		var sh := w * 0.09
		K.box(g, stone, Vector3(0, y + sh * 0.5, 0), Vector3(sw, sh, sw), sh * 0.12)
		y += sh
	K.box(g, stone, Vector3(0, w * 0.2, w * 0.35), Vector3(w * 0.18, w * 0.42, w * 0.3), w * 0.01, Vector3(-35, 0, 0))
	var sw2 := w * 0.3
	K.box(g, stone, Vector3(0, y + w * 0.08, 0), Vector3(sw2, w * 0.16, sw2), w * 0.01)
	K.box(g, stone, Vector3(0, y + w * 0.17, 0), Vector3(sw2 * 1.2, w * 0.03, sw2 * 1.2), w * 0.01)
	K.box(g, dark, Vector3(0, y + w * 0.07, sw2 * 0.5), Vector3(sw2 * 0.35, w * 0.1, w * 0.01), w * 0.004)
	for sx in [-1.0, 1.0]:
		K.ball(g, glow_m, Vector3(sx * sw2 * 0.62, y + w * 0.12, sw2 * 0.55), Vector3.ONE * w * 0.035, Vector3.ZERO, 12)
	return g

## Floating island: flat grassy/crystal top over an inverted lumpy rock cone.
static func float_island(into: Node3D, base: Vector3, w: float, rock: Material, top: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base, Vector3(0, rng.randf_range(0, 360), 0))
	var d := w * rng.randf_range(0.7, 1.0)
	var prof := PackedVector2Array([Vector2(0.0, -d), Vector2(w * 0.12, -d * 0.8), Vector2(w * 0.3, -d * 0.45), Vector2(w * 0.46, -d * 0.12), Vector2(w * 0.5, 0.0), Vector2(w * 0.47, w * 0.04), Vector2(0.0, w * 0.06)])
	K.put(g, blob_mesh(prof, 36, 0.2, 3.0, rng.randi(), true, 0.0), rock)
	var tp := PackedVector2Array([Vector2(w * 0.5, w * 0.0), Vector2(w * 0.5, w * 0.05), Vector2(w * 0.3, w * 0.08), Vector2(0.0, w * 0.09)])
	K.put(g, blob_mesh(tp, 36, 0.12, 3.0, rng.randi()), top)
	return g

## Ringed planet: banded sphere plus a tilted flat ring.
static func ringed(into: Node3D, at: Vector3, r: float, body: Material, ring: Material) -> Node3D:
	var g := K.group(into, at, Vector3(18, 0, -22))
	K.ball(g, body, Vector3.ZERO, Vector3.ONE * r * 2.0, Vector3.ZERO, 64)
	var rm := CylinderMesh.new()
	rm.top_radius = r * 2.1
	rm.bottom_radius = r * 2.1
	rm.height = r * 0.01
	rm.radial_segments = 96
	K.put(g, rm, ring, Vector3.ZERO, Vector3(0, 0, 0))
	return g

## Big jungle tree: tall trunk with buttress roots and a broad layered canopy of puffs.
static func jungle_tree(into: Node3D, base: Vector3, h: float, trunk: Material, leaf: Material, leaf2: Material, rng: RandomNumberGenerator) -> Node3D:
	var g := K.group(into, base)
	var lean := rng.randf_range(-0.08, 0.08) * h
	var path := K.spline([Vector3(0, 0, 0), Vector3(lean * 0.3, h * 0.35, 0), Vector3(lean, h * 0.75, 0)], 8)
	var radii := PackedFloat32Array()
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		radii.append(h * lerpf(0.085, 0.05, t))
	K.tube(g, trunk, path, radii, 12, true)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var rp := K.spline([Vector3(cos(a) * h * 0.12, 0, sin(a) * h * 0.12), Vector3(cos(a) * h * 0.04, h * 0.08, sin(a) * h * 0.04), Vector3(0, h * 0.16, 0)], 5)
		K.tube(g, trunk, rp, h * 0.022, 8, true)
	var top := Vector3(lean, h * 0.74, 0)
	for i in 12:
		var a := rng.randf_range(0, TAU)
		var rr := h * rng.randf_range(0.14, 0.24)
		var off := Vector3(cos(a) * h * rng.randf_range(0.1, 0.34), rng.randf_range(-0.08, 0.12) * h, sin(a) * h * 0.16)
		K.ball(g, leaf if i % 3 != 0 else leaf2, top + off, Vector3(rr * 2.3, rr * 1.5, rr * 2.0), Vector3.ZERO, 20)
	return g
