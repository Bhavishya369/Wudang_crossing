// Curved blades: wind waves, gusts, and they bend away from the player's feet.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
global uniform float wind_gust;
global uniform vec3 player_pos;
varying float h; varying float patch_n;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = UV.y;
	patch_n = noise(root.xz * 0.09);
	float wave = sin(TIME * 1.8 + root.x * 0.35 + root.z * 0.22 + noise(root.xz * 0.2) * 4.0);
	vec3 off = vec3(0.09, 0.0, 0.04) * (wave * (1.0 + wind_gust * 2.5) + wind_gust * 2.0) * h * h;
	vec3 away = w - player_pos;
	float near = 1.0 - smoothstep(0.3, 1.3, length(away.xz));
	if (abs(away.y) < 1.5) { off.xz += normalize(away.xz + 0.001) * near * 0.45 * h; off.y -= near * 0.25 * h; }
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	NORMAL = normalize(mix(NORMAL, vec3(0, 1, 0), 0.8));
}
void fragment() {
	vec3 base = vec3(0.018, 0.058, 0.012);
	vec3 tip = mix(vec3(0.13, 0.34, 0.05), vec3(0.38, 0.42, 0.08), smoothstep(0.45, 0.85, patch_n));
	ALBEDO = mix(base, tip, h);
	NORMAL = normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz);
	BACKLIGHT = ALBEDO * 0.7;
	ROUGHNESS = 0.8; SPECULAR = 0.1;
}
