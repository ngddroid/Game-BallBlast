// Animated planet sky: 3-stop gradient, sun/moon glow, drifting clouds (noise texture),
// twinkling stars, aurora ribbons and nebula wisps depending on the planet.
shader_type canvas_item;

uniform vec4 top : source_color = vec4(0.2, 0.4, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(0.5, 0.7, 1.0, 1.0);
uniform vec4 horizon : source_color = vec4(1.0, 0.85, 0.9, 1.0);
uniform float mid_pos = 0.55;
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.7, 1.0);
uniform vec2 sun_pos = vec2(0.72, 0.28);
uniform float sun_size = 0.07;
uniform float moon = 0.0;
uniform vec4 cloud_col : source_color = vec4(1.0, 1.0, 1.0, 0.8);
uniform float clouds = 0.6;
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform vec4 aurora_col : source_color = vec4(0.3, 1.0, 0.7, 1.0);
uniform float nebula = 0.0;
uniform vec4 nebula_col : source_color = vec4(0.9, 0.3, 0.9, 1.0);
uniform float aspect = 0.5;        // width / height of the rect
uniform float time_s = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float y = uv.y;
	vec3 c = y < mid_pos ? mix(top.rgb, mid.rgb, smoothstep(0.0, mid_pos, y)) : mix(mid.rgb, horizon.rgb, smoothstep(mid_pos, 1.0, y));
	vec2 asp = vec2(aspect, 1.0);
	// stars
	if (stars > 0.0) {
		vec2 g = uv * asp * 70.0;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 sp = fract(g) - vec2(hash(cell + 1.3), hash(cell + 7.1));
		float tw = 0.55 + 0.45 * sin(time_s * (1.5 + h * 3.0) + h * 40.0);
		float st = step(0.93, h) * (1.0 - smoothstep(0.0, 0.06 + 0.04 * h, length(sp))) * tw;
		c += vec3(1.0, 0.95, 1.0) * st * stars * (1.0 - y * 0.8);
	}
	// nebula wisps
	if (nebula > 0.0) {
		float n1 = texture(noise_tex, uv * vec2(0.9, 0.6) + vec2(time_s * 0.004, 0.0)).r;
		float n2 = texture(noise_tex, uv * vec2(1.7, 1.1) - vec2(0.0, time_s * 0.006)).r;
		float neb = smoothstep(0.45, 0.85, n1 * 0.6 + n2 * 0.5) * (1.0 - y * 0.6);
		c = mix(c, nebula_col.rgb, neb * nebula * 0.6);
		c += vec3(0.4, 0.6, 1.0) * smoothstep(0.7, 0.95, n2) * nebula * 0.25;
	}
	// aurora ribbons
	if (aurora > 0.0) {
		float band = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float yy = 0.18 + fi * 0.07 + 0.05 * sin(uv.x * 6.0 + time_s * 0.4 + fi * 2.0) + 0.02 * sin(uv.x * 17.0 - time_s * 0.7);
			band += exp(-pow((y - yy) * 22.0, 2.0)) * (0.6 + 0.4 * sin(uv.x * 30.0 + time_s + fi));
		}
		c += aurora_col.rgb * band * aurora * 0.55;
	}
	// sun / moon
	vec2 d = (uv - sun_pos) * asp;
	float r = length(d);
	c += sun_col.rgb * exp(-r / (sun_size * 2.6)) * 0.35;
	float disc = 1.0 - smoothstep(sun_size - 0.003, sun_size + 0.003, r);
	vec3 dc = sun_col.rgb;
	if (moon > 0.5) {
		float crater = smoothstep(0.012, 0.0, length(d - vec2(0.02, -0.015)) - 0.012) * 0.25 + smoothstep(0.01, 0.0, length(d - vec2(-0.025, 0.02)) - 0.008) * 0.2;
		dc = mix(sun_col.rgb, sun_col.rgb * 0.75, crater);
	}
	c = mix(c, dc, disc);
	// clouds
	if (clouds > 0.0) {
		vec2 cu = vec2(uv.x * aspect * 0.8 + time_s * 0.006, uv.y * 1.6);
		float n = texture(noise_tex, cu).r * 0.65 + texture(noise_tex, cu * 2.1 + vec2(time_s * 0.004, 0.3)).r * 0.35;
		float band = smoothstep(0.05, 0.25, y) * (1.0 - smoothstep(0.55, 0.85, y));
		float cl = smoothstep(0.5, 0.72, n) * band * clouds;
		vec3 cc = mix(cloud_col.rgb, vec3(1.0), smoothstep(0.6, 0.9, n) * 0.5);
		c = mix(c, cc, cl * cloud_col.a);
	}
	COLOR = vec4(c, 1.0);
}
