// Splatted ground: COLOR.r = path, COLOR.g = bare rock; steep faces turn to rock.
shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nor : hint_normal, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor : hint_normal, repeat_enable;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float macro = fbm(wp.xz * 0.045);
	vec3 g = texture(grass_tex, wp.xz * 0.16).rgb * mix(vec3(0.38, 0.80, 0.34), vec3(0.78, 1.0, 0.45), macro);
	g *= 0.8 + 0.4 * noise(wp.xz * 0.6);
	g *= 0.72 + 0.56 * fbm(wp.xz * 0.21 + 13.0);   // darker sedge and lighter clover patches
	g = mix(g, g * vec3(1.45, 1.3, 0.75), smoothstep(0.62, 0.85, noise(wp.xz * 2.7)) * 0.6);
	vec3 soil = texture(rock_tex, wp.xz * 0.22).rgb * vec3(1.12, 0.98, 0.82);
	float steep = smoothstep(0.2, 0.42, 1.0 - wn.y + (macro - 0.5) * 0.12);
	// cliff faces: side projections with horizontal strata
	vec3 b = pow(abs(wn), vec3(4.0)); b /= (b.x + b.y + b.z);
	// stretched vertically so the face reads as fluted stone, not gravel
	vec3 cliff = texture(rock_tex, wp.zy * vec2(0.11, 0.032)).rgb * b.x + texture(rock_tex, wp.xy * vec2(0.11, 0.032)).rgb * b.z + soil * b.y;
	cliff = mix(vec3(0.24, 0.22, 0.18), vec3(dot(cliff, vec3(0.33))), 0.55);
	cliff *= mix(vec3(0.62, 0.64, 0.62), vec3(1.45, 1.32, 1.12), noise(vec2(wp.y * 0.45 + macro * 3.0, (wp.x + wp.z) * 0.03)));
	float flute = fbm(vec2((wp.x + wp.z) * 0.6, wp.y * 0.055));
	cliff *= 0.35 + 1.35 * flute;
	cliff *= 0.6 + 0.4 * smoothstep(0.0, 0.07, abs(noise(vec2((wp.x - wp.z) * 0.5, wp.y * 0.13) + macro * 2.0) - 0.5));
	cliff = mix(cliff, g * 0.7, smoothstep(0.36, 0.56, fbm(wp.xy * 0.13 + wp.z * 0.09) + smoothstep(120.0, 220.0, length(wp.xz)) * 0.14));
	float path = smoothstep(0.25, 0.75, COLOR.r + (noise(wp.xz * 1.7) - 0.5) * 0.6);
	vec3 col = mix(g, soil, max(path, COLOR.g * 0.8));
	ALBEDO = mix(col, cliff, steep);
	vec3 n1 = texture(grass_nor, wp.xz * 0.16).rgb, n2 = texture(rock_nor, wp.xz * 0.22).rgb;
	NORMAL_MAP = mix(n1, n2, max(path, steep));
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.95; SPECULAR = 0.15;
}
