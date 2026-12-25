// Triplanar weathered stone with moss on upward faces (boulders, peaks, masonry).
shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor : hint_normal, repeat_enable;
uniform vec3 tint : source_color = vec3(0.92, 0.88, 0.8);
uniform float scale = 0.18;
uniform float moss_amount = 0.6;
uniform float strata = 0.6;
uniform float lichen = 0.3;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 b = pow(abs(wn), vec3(4.0)); b /= (b.x + b.y + b.z);
	vec3 c = texture(rock_tex, wp.zy * scale).rgb * b.x + texture(rock_tex, wp.xz * scale).rgb * b.y + texture(rock_tex, wp.xy * scale).rgb * b.z;
	float lum = dot(c, vec3(0.33));
	c = mix(vec3(0.22), vec3(lum), 0.45) * tint * 1.25;
	float big = fbm(vec2((wp.x + wp.z) * 0.11, wp.y * 0.07));
	float bands = noise(vec2(wp.y * 0.35 + noise(wp.xz * 0.05) * 3.0, 0.3));
	float streak = fbm(vec2((wp.x + wp.z) * 0.55, wp.y * 0.045));
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(noise(vec2((wp.x - wp.z) * 0.45, wp.y * 0.12) + big * 2.0) - 0.5));
	c *= mix(1.0, (0.4 + 1.2 * streak) * (0.8 + 0.4 * bands) * (0.75 + 0.5 * big), strata);
	c *= 1.0 - crack * strata * 0.45;
	// pale lichen crusts break up broad faces
	float crust = fbm(wp.zy * 1.6) * b.x + fbm(wp.xz * 1.6) * b.y + fbm(wp.xy * 1.6) * b.z;   // per face, no skew on slopes
	c = mix(c, c * 0.5 + vec3(0.19, 0.21, 0.15), smoothstep(0.56, 0.7, crust) * lichen);
	float patchy = fbm(wp.xz * 0.16 + vec2(wp.y * 0.13, -wp.y * 0.09));
	float m = smoothstep(0.5, 0.72, wn.y * 0.55 + patchy - (1.0 - moss_amount) * 0.75);
	vec3 moss = mix(vec3(0.025, 0.072, 0.016), vec3(0.12, 0.21, 0.04), fbm(wp.xz * 0.9 + wp.y * 0.7));
	// fine fissures, visible up close on boulders
	float grain = fbm(wp.zy * 1.1) * b.x + fbm(wp.xz * 1.1) * b.y + fbm(wp.xy * 1.1) * b.z;
	c *= 1.0 - (1.0 - smoothstep(0.0, 0.035, abs(grain - 0.5))) * strata * 0.35;
	ALBEDO = mix(c, moss, m);
	NORMAL_MAP = texture(rock_nor, (b.x > b.z ? wp.zy : wp.xy) * scale).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.92; SPECULAR = 0.2;
}
