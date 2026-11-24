## Robot heads with an LED visor face (Zippy, the rover pilots, avatars, pets).
## The visor is a sphere shell with a shader that cuts a rounded screen out of it and draws
## glowing eye/mouth shapes as signed-distance fields in visor space.
extends RefCounted

const K = preload("res://kit.gd")

## Expressions.
const HAPPY := 0
const WOW := 1
const SAD := 2
const CHEER := 3
const PILOT := 4
const DOTS := 5
const SCANNER := 6
const WINK := 7
const SQUARE := 8
const STARRY := 9
const CALM := 10
const GRIN := 11

const VISOR_CODE := """
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
uniform int face = 0;
uniform vec3 eye_col : source_color = vec3(0.25, 0.9, 1.0);
uniform vec3 glass_col : source_color = vec3(0.025, 0.018, 0.06);
uniform vec3 bezel_col : source_color = vec3(0.36, 0.14, 0.71);
uniform float glow_only = 0.0;
uniform vec2 half_ext = vec2(0.92, 0.46);
uniform float el0 = -0.04;
uniform float corner = 0.32;
uniform float bezel = 0.05;
uniform float eye_dx = 0.58;
uniform float eye_y = 0.14;
uniform vec2 look = vec2(0.0, 0.0);
uniform float tilt = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }

float sd_rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r; }
float sd_ell(vec2 p, vec2 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-4); }
float sd_arc(vec2 p, vec2 c, float r, float a0, float a1, float th) {
	vec2 q = p - c;
	float a = atan(q.y, q.x);
	if (a >= a0 && a <= a1) return abs(length(q) - r) - th;
	vec2 e0 = c + r * vec2(cos(a0), sin(a0));
	vec2 e1 = c + r * vec2(cos(a1), sin(a1));
	return min(length(p - e0), length(p - e1)) - th;
}
float sd_seg(vec2 p, vec2 a, vec2 b, float th) { vec2 pa = p - a; vec2 ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - th; }
float sd_star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0, 1);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float eyes_ell(vec2 p, vec2 L, vec2 R, vec2 r) { return min(sd_ell(p - L, r), sd_ell(p - R, r)); }

float face_sdf(vec2 p) {
	vec2 L = vec2(-eye_dx, eye_y) + look;
	vec2 R = vec2(eye_dx, eye_y) + look;
	vec2 M = vec2(0.0, -0.42) + look * 0.6;
	float d = 1e3;
	if (face == 0) {          // happy: ^ ^ and a smile
		d = min(sd_arc(p, L - vec2(0.0, 0.1), 0.23, 0.45, 2.69, 0.09), sd_arc(p, R - vec2(0.0, 0.1), 0.23, 0.45, 2.69, 0.09));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.26), 0.3, -2.55, -0.59, 0.08));
	} else if (face == 1) {   // wow: big round eyes, O mouth
		d = eyes_ell(p, L, R, vec2(0.22, 0.29));
		d = max(d, -sd_ell(p - L - vec2(-0.075, 0.1), vec2(0.065, 0.075)));
		d = max(d, -sd_ell(p - R - vec2(-0.075, 0.1), vec2(0.065, 0.075)));
		d = min(d, abs(sd_ell(p - M - vec2(0.0, -0.06), vec2(0.13, 0.16))) - 0.06);
	} else if (face == 2) {   // sad: droopy lids, small frown, a tear
		float el = sd_ell(p - L, vec2(0.18, 0.21));
		float er = sd_ell(p - R, vec2(0.18, 0.21));
		el = max(el, dot(p - L - vec2(0.0, 0.03), normalize(vec2(-0.55, 1.0))));
		er = max(er, dot(p - R - vec2(0.0, 0.03), normalize(vec2(0.55, 1.0))));
		d = min(el, er);
		d = min(d, sd_arc(p, M - vec2(0.0, 0.26), 0.27, 0.62, 2.52, 0.07));
		d = min(d, length(p - (R + vec2(0.16, -0.36))) - 0.07);
		d = min(d, sd_seg(p, R + vec2(0.16, -0.36), R + vec2(0.16, -0.22), 0.03));
	} else if (face == 3) {   // cheer: happy eyes and a big open grin
		d = min(sd_arc(p, L - vec2(0.0, 0.08), 0.24, 0.4, 2.74, 0.1), sd_arc(p, R - vec2(0.0, 0.08), 0.24, 0.4, 2.74, 0.1));
		float m = max(sd_ell(p - M - vec2(0.0, 0.1), vec2(0.36, 0.36)), p.y - (M.y + 0.1));
		d = min(d, m);
	} else if (face == 4) {   // pilot: tall pill eyes, small smile
		d = min(sd_rbox(p - L, vec2(0.15, 0.25), 0.15), sd_rbox(p - R, vec2(0.15, 0.25), 0.15));
		d = max(d, -sd_ell(p - L - vec2(-0.05, 0.1), vec2(0.05, 0.06)));
		d = max(d, -sd_ell(p - R - vec2(-0.05, 0.1), vec2(0.05, 0.06)));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.16), 0.24, -2.45, -0.69, 0.08));
	} else if (face == 5) {   // dots: round eyes, flat happy line
		d = eyes_ell(p, L, R, vec2(0.17, 0.17));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.32), 0.34, -2.2, -0.94, 0.065));
	} else if (face == 6) {   // scanner: one wide eye band
		d = sd_rbox(p - vec2(0.0, eye_y) - look, vec2(0.85, 0.13), 0.13);
		d = max(d, -sd_rbox(p - vec2(0.0, eye_y) - look - vec2(-0.25, 0.0), vec2(0.1, 0.06), 0.06));
		d = min(d, sd_seg(p, M + vec2(-0.2, 0.0), M + vec2(0.2, 0.0), 0.06));
	} else if (face == 7) {   // wink
		d = min(sd_arc(p, L - vec2(0.0, 0.08), 0.22, 0.45, 2.69, 0.085), sd_ell(p - R, vec2(0.19, 0.25)));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.26), 0.3, -2.55, -0.59, 0.08));
	} else if (face == 8) {   // square eyes, wide smile
		d = min(sd_rbox(p - L, vec2(0.17, 0.17), 0.05), sd_rbox(p - R, vec2(0.17, 0.17), 0.05));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.3), 0.4, -2.4, -0.74, 0.07));
	} else if (face == 9) {   // star eyes
		d = min(sd_star(p - L, 0.27, 0.45), sd_star(p - R, 0.27, 0.45));
		float m = max(sd_ell(p - M - vec2(0.0, 0.08), vec2(0.26, 0.26)), p.y - (M.y + 0.08));
		d = min(d, m);
	} else if (face == 10) {  // calm: closed U eyes
		d = min(sd_arc(p, L + vec2(0.0, 0.08), 0.2, -2.6, -0.54, 0.075), sd_arc(p, R + vec2(0.0, 0.08), 0.2, -2.6, -0.54, 0.075));
		d = min(d, sd_arc(p, M + vec2(0.0, 0.24), 0.22, -2.4, -0.74, 0.065));
	} else {                  // grin: oval eyes + D mouth
		d = eyes_ell(p, L, R, vec2(0.16, 0.24));
		d = max(d, -sd_ell(p - L - vec2(-0.06, 0.09), vec2(0.05, 0.06)));
		d = max(d, -sd_ell(p - R - vec2(-0.06, 0.09), vec2(0.05, 0.06)));
		float m = max(sd_ell(p - M - vec2(0.0, 0.12), vec2(0.3, 0.3)), p.y - (M.y + 0.12));
		d = min(d, m);
	}
	return d;
}

void fragment() {
	vec3 n = normalize(op);
	float az = atan(n.x, n.z);
	float el = asin(clamp(n.y, -1.0, 1.0));
	vec2 q = vec2(az, el - el0);
	float m = sd_rbox(q, half_ext, corner);
	if (m > bezel) { discard; }
	vec2 p = q / half_ext.y;
	float ct = cos(tilt); float st = sin(tilt);
	p = vec2(ct * p.x + st * p.y, -st * p.x + ct * p.y);
	float d = face_sdf(p);
	float aa = fwidth(d) * 0.75 + 0.004;
	float core = 1.0 - smoothstep(-aa, aa, d);
	float halo = exp(-max(d, 0.0) * 9.0) * (1.0 - core);
	float scr = 1.0 - smoothstep(-0.004, 0.004, m);
	if (glow_only > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = eye_col * core * 1.6 * scr;
	} else {
		float scan = 0.9 + 0.1 * sin(p.y * 70.0);
		vec3 screen = glass_col + eye_col * 0.035;
		ALBEDO = mix(bezel_col, screen, scr);
		ROUGHNESS = mix(0.32, 0.06, scr);
		METALLIC = mix(0.55, 0.0, scr);
		SPECULAR = mix(0.5, 0.85, scr);
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.05;
		EMISSION = eye_col * (core * 2.3 + halo * 0.55 * scan) * scr;
	}
}
"""

static var _shader: Shader

static func visor(face := HAPPY, eye := K.CYAN, bezel := K.VIOLET2, opts := {}) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = VISOR_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("face", face)
	m.set_shader_parameter("eye_col", eye)
	m.set_shader_parameter("bezel_col", bezel)
	for k in opts:
		m.set_shader_parameter(k, opts[k])
	m.set_meta("glowpass", true)
	return m

## A round robot head facing +Z: shell, visor screen, ear bolts and an antenna with a glowing bulb.
## o: shell (Color), face (int), eye (Color), bezel (Color), ears (Color or null), antenna ("bulb" | "spring" | "twin" | "none"),
##    bulb (Color), visor (Dictionary of shader params), squash (Vector3)
static func head(into: Node3D, at: Vector3, r: float, o := {}) -> Node3D:
	var h := K.group(into, at, o.get("rot", Vector3.ZERO))
	var sq: Vector3 = o.get("squash", Vector3(1.0, 0.94, 0.96))
	var shell_c: Color = o.get("shell", Color(0.96, 0.95, 1.0))
	var shell := K.candy(shell_c, 0.26, 1.0)
	var s := K.group(h, Vector3.ZERO, Vector3.ZERO, sq * r)
	K.ball(s, shell, Vector3.ZERO, Vector3.ONE * 2.0, Vector3.ZERO, 64)
	var vopt: Dictionary = o.get("visor", {})
	K.ball(s, visor(o.get("face", HAPPY), o.get("eye", K.CYAN), o.get("bezel", K.VIOLET2), vopt), Vector3.ZERO, Vector3.ONE * 2.05, Vector3.ZERO, 96)
	var ears: Variant = o.get("ears", K.GOLD)
	if ears != null:
		var em := K.anod(ears) if ears is Color else K.gold()
		for sx in [-1.0, 1.0]:
			var e := K.group(h, Vector3(sx * r * sq.x * 0.97, -r * 0.05, 0), Vector3(0, 0, 90))
			K.lathe(e, em, K.pill_profile(r * 0.26, r * 0.22, r * 0.07), Vector3.ZERO, Vector3.ZERO, 40)
			K.lathe(e, K.silver(), K.pill_profile(r * 0.12, r * 0.12, r * 0.04), Vector3(0, -sx * r * 0.1, 0), Vector3.ZERO, 24)
	var ant: String = o.get("antenna", "bulb")
	var bulb: Color = o.get("bulb", K.MAGENTA)
	var top := Vector3(0, r * sq.y * 0.96, 0)
	if ant == "bulb":
		K.cyl(h, K.silver(), top + Vector3(0, r * 0.05, 0), r * 0.16, r * 0.2, r * 0.12, Vector3.ZERO, 32)
		K.tube(h, K.silver(), PackedVector3Array([top, top + Vector3(0.0, r * 0.55, 0.0)]), r * 0.045, 12, false)
		K.ball(h, K.glow(bulb, 2.0), top + Vector3(0, r * 0.62, 0), Vector3.ONE * r * 0.3)
	elif ant == "spring":
		var hp := K.helix_path(r * 0.08, r * 0.5, 4.0, 80, top)
		K.tube(h, K.gold(), hp, r * 0.03, 10)
		K.ball(h, K.glow(bulb, 2.0), top + Vector3(0, r * 0.62, 0), Vector3.ONE * r * 0.28)
	elif ant == "twin":
		for sx in [-1.0, 1.0]:
			var base := top.rotated(Vector3.FORWARD, sx * 0.5)
			var tip := base * 1.5 + Vector3(sx * r * 0.12, r * 0.1, 0)
			K.tube(h, K.silver(), PackedVector3Array([base * 0.98, tip]), r * 0.04, 12, false)
			K.ball(h, K.glow(bulb, 2.0), tip, Vector3.ONE * r * 0.22)
	elif ant == "fin":
		var fin := K.fillet(PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.15, 0.9), Vector2(-0.1, 0.95)]), 0.18, 6)
		K.puff(h, K.candy(bulb, 0.3), [fin], top + Vector3(0, -r * 0.1, 0), Vector3(0, 90, 0), 0.12, 0.0, 0.0, 70, Vector3.ONE * r * 0.7)
	return h
