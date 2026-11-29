// Gloob: glossy translucent jelly drawn with signed distances (crisp at any size).
// The quad spans [-EXT, EXT] in units of the Gloob radius.
shader_type canvas_item;
render_mode blend_mix;

const float EXT = 1.4;

uniform vec4 col_light : source_color = vec4(1.0, 0.70, 0.85, 1.0);
uniform vec4 col_base : source_color = vec4(1.0, 0.36, 0.64, 1.0);
uniform vec4 col_dark : source_color = vec4(0.62, 0.10, 0.38, 1.0);
uniform vec2 squash = vec2(1.0, 1.0);
uniform float wobble = 0.0;
uniform float wob_t = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float mood = 0.0;          // 0 happy, 1 angry, 2 dizzy, 3 shocked
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform vec2 look = vec2(0.0);
uniform float shell : hint_range(0.0, 1.0) = 0.0;
uniform float ghost : hint_range(0.0, 1.0) = 1.0;
uniform float frozen : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 2.0) = 0.0;
uniform float face = 1.0;          // 0 hides the face (tiny comets)
uniform float boss = 0.0;
uniform float mouth = 0.0;         // regular Gloobs show the HP number instead of a mouth

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float fill(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

vec4 over(vec4 dst, vec4 src) {
	float a = src.a + dst.a * (1.0 - src.a);
	if (a <= 0.0001) return vec4(0.0);
	return vec4((src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / a, a);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * EXT;
	vec2 q = p / squash;
	float ang = atan(q.y, q.x);
	float rad = 1.0 + wobble * (0.045 * sin(3.0 * ang + wob_t * 7.0) + 0.03 * sin(5.0 * ang - wob_t * 5.0));
	float len = length(q);
	float d = len - rad;
	float aa = max(fwidth(len) * 1.1, 0.003);
	vec4 col = vec4(0.0);

	// soft outer glow (night / fever / boss)
	if (glow > 0.0) {
		float g = exp(-max(d, 0.0) * 7.0) * glow * 0.55 * step(0.0, d);
		col = vec4(col_light.rgb, g);
	}
	// crystal shell (Shellback): faceted translucent ring outside the body
	if (shell > 0.0) {
		float ds = len - (rad + 0.13);
		float sa = fill(ds, aa) * (1.0 - fill(d - 0.01, aa));
		float facet = 0.6 + 0.4 * abs(sin(floor((ang + 3.1416) / 0.5236) * 1.7));
		vec3 sc = mix(vec3(0.55, 0.85, 1.0), vec3(1.0), facet * 0.5);
		col = over(col, vec4(sc, sa * 0.75 * shell));
		float edge = fill(abs(ds) - 0.012, aa);
		col = over(col, vec4(1.0, 1.0, 1.0, edge * 0.8 * shell));
	}
	// soft contact shadow behind the body (lifts it off the backdrop)
	float dsh = length(q - vec2(0.06, 0.1)) - rad;
	col = over(col, vec4(0.04, 0.02, 0.1, 0.26 * (1.0 - smoothstep(0.0, 0.2, dsh)) * ghost));
	// dark sticker outline, a touch deeper on the underside
	float outline = fill(d - 0.085, aa);
	vec3 oc = mix(col_dark.rgb * 0.42, col_dark.rgb * 0.2, smoothstep(-1.0, 1.0, q.y));
	col = over(col, vec4(oc, outline));

	// body with pseudo-3D sphere shading
	float body = fill(d, aa);
	float lr = len / max(rad, 0.001);            // 0 at the centre, 1 at the edge
	vec2 n2 = q / max(rad, 0.001);
	float nz = sqrt(max(0.0, 1.0 - dot(n2, n2)));
	vec3 n = normalize(vec3(n2, nz + 0.0001));
	vec3 L = normalize(vec3(-0.45, -0.65, 0.75));
	float diff = clamp(dot(n, L) * 0.5 + 0.55, 0.0, 1.0);
	vec3 c = mix(col_dark.rgb, col_base.rgb, smoothstep(0.08, 0.68, diff));
	c = mix(c, col_light.rgb, smoothstep(0.74, 1.0, diff) * 0.62);
	// subsurface glow: light scattered inside the jelly brightens its lower middle
	float sss = 1.0 - smoothstep(0.0, 0.95, length(q - vec2(0.12, 0.3)));
	c = mix(c, col_base.rgb * 1.16 + col_light.rgb * 0.14, sss * 0.36);
	// translucency: light passing through the jelly brightens the lower-right edge
	float trans = smoothstep(0.55, 1.0, lr) * smoothstep(-0.3, 0.8, q.y + q.x * 0.3);
	c += col_light.rgb * trans * 0.3;
	// warm bounce light from the ground on the underside
	c += vec3(1.0, 0.92, 0.78) * smoothstep(0.35, 1.0, n2.y) * smoothstep(0.6, 1.0, lr) * 0.15;
	// edge occlusion just inside the outline (away from the light) gives volume
	c *= 1.0 - 0.2 * smoothstep(0.8, 1.0, lr) * smoothstep(-0.4, 0.9, q.y * 0.8 + q.x * 0.4);
	// Fresnel rim facing the light
	float rim = smoothstep(0.84, 0.99, lr) * clamp(dot(n2 / max(lr, 0.001), vec2(-0.57, -0.82)), 0.0, 1.0);
	c = mix(c, col_light.rgb * 0.45 + vec3(0.55), rim * 0.5);
	// slow caustic shimmer inside the body
	float shim = sin(q.x * 7.0 + wob_t * 1.4 + sin(q.y * 5.0 - wob_t)) * sin(q.y * 6.0 - wob_t * 1.1);
	c += col_light.rgb * max(shim, 0.0) * 0.07 * (1.0 - lr);
	// inner floating bubbles
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 bp = vec2(sin(wob_t * 0.6 + fi * 2.1) * 0.35 + (fi - 1.0) * 0.18, 0.35 - fract(wob_t * 0.07 + fi * 0.33) * 0.9);
		float bd = length(q - bp) - (0.045 + 0.02 * fi);
		c = mix(c, col_light.rgb + 0.15, fill(bd, aa) * 0.35);
	}
	// specular: soft gloss with a crisp crescent edge, a sharp sparkle pair and a small glint below
	vec2 hp = (q - vec2(-0.36, -0.46)) / vec2(0.35, 0.22);
	vec2 hp2 = (q - vec2(-0.3, -0.39)) / vec2(0.35, 0.2);
	float soft_hl = (1.0 - smoothstep(0.35, 1.0, length(hp))) * 0.5;
	float crescent = (1.0 - smoothstep(0.82, 1.0, length(hp))) * smoothstep(0.75, 1.05, length(hp2));
	c = mix(c, vec3(1.0), clamp(soft_hl + crescent * 0.75, 0.0, 0.9));
	c = mix(c, vec3(1.0), fill(length(q - vec2(-0.56, -0.2)) - 0.058, aa) * 0.9);
	c = mix(c, vec3(1.0), fill(length(q - vec2(-0.47, -0.07)) - 0.026, aa) * 0.7);
	c = mix(c, vec3(1.0), fill(length((q - vec2(0.4, 0.58)) / vec2(1.7, 0.75)) - 0.07, aa) * 0.3);
	// cracks at low HP
	if (crack > 0.0) {
		float cr = abs(sin(ang * 4.0 + len * 9.0 + sin(ang * 11.0) * 0.6));
		float lines = (1.0 - smoothstep(0.0, 0.05 + 0.04 * crack, cr)) * smoothstep(0.25, 0.6, len) * crack;
		c = mix(c, col_dark.rgb * 0.35, lines * 0.85);
	}
	// frozen tint
	c = mix(c, vec3(0.72, 0.92, 1.0), frozen * 0.6);
	col = over(col, vec4(c, body));

	// ---- face
	if (face > 0.5) {
		float fs = mix(0.78, 0.95, boss);
		vec2 f = q / fs;
		float ey = mix(-0.56, -0.34, boss);
		float ex = mix(0.3, 0.3, boss);
		vec2 lk = look * 0.07;
		for (int s = -1; s <= 1; s += 2) {
			vec2 e = f - vec2(float(s) * ex, ey);
			vec2 er = vec2(0.17, 0.2) * (mood > 2.5 ? 1.18 : 1.0);
			float de = length(e / er) - 1.0;
			float ew = fill(de * 0.17, aa);
			// eyelid (blink) closes from the top
			float lid = step(e.y, -er.y + blink * er.y * 2.0);
			vec3 ecol = mix(vec3(1.0), c, lid);
			col = over(col, vec4(col_dark.rgb * 0.35, fill((length(e / (er + 0.035)) - 1.0) * 0.17, aa) * body));
			col = over(col, vec4(ecol, ew * body));
			if (blink < 0.6) {
				vec2 pp = e - lk;
				float pr = mood > 2.5 ? 0.06 : 0.095;
				if (mood > 1.5 && mood < 2.5) {
					// dizzy: pupils circle around
					pp = e - vec2(cos(wob_t * 8.0 + float(s)), sin(wob_t * 8.0 + float(s))) * 0.06;
				}
				float dp = length(pp) - pr;
				col = over(col, vec4(vec3(0.08, 0.04, 0.16), fill(dp, aa) * ew * body));
				col = over(col, vec4(vec3(1.0), fill(length(pp - vec2(-0.03, -0.035)) - 0.03, aa) * ew * body));
			}
			// angry brows
			if (mood > 0.5 && mood < 1.5 || boss > 0.5) {
				vec2 a = vec2(float(s) * 0.12, ey - 0.27);
				vec2 b = vec2(float(s) * 0.44, ey - 0.33 + (boss > 0.5 && mood < 0.5 ? 0.0 : 0.1));
				if (mood > 0.5) { a.y += 0.06; b.y -= 0.08; }
				float db = sd_seg(f, a, b) - 0.045;
				col = over(col, vec4(col_dark.rgb * 0.3, fill(db, aa) * body));
			}
		}
		// mouth (bosses, or regular Gloobs when asked)
		vec2 m = f - vec2(0.0, -0.1);
		if (mouth > 0.5 || boss > 0.5) {
		float dm;
		if (mood < 0.5) {
			dm = abs(length(m - vec2(0.0, -0.1)) - 0.14) - 0.028;
			dm = max(dm, -(m.y - 0.0));
		} else if (mood < 1.5) {
			dm = sd_seg(m, vec2(-0.09, 0.03), vec2(0.09, 0.0)) - 0.03;
		} else if (mood < 2.5) {
			dm = abs(m.y - 0.03 * sin(m.x * 40.0)) - 0.022;
			dm = max(dm, abs(m.x) - 0.1);
		} else {
			dm = length(m / vec2(0.06, 0.08)) - 1.0;
			dm *= 0.06;
		}
		col = over(col, vec4(vec3(0.16, 0.04, 0.12), fill(dm, aa) * body));
		}
	}
	col.rgb = mix(col.rgb, vec3(1.0), flash * 0.85);
	col.a *= ghost;
	COLOR = col * COLOR;
}
