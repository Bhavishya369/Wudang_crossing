// Half-round Chinese roof tiles. UV is in metres: x along the eave, y down the slope.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.19, 0.2, 0.2);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float col = fract(UV.x / 0.55), row = fract(UV.y / 0.55);
	float ridge = sqrt(max(0.0, 1.0 - pow((col - 0.5) * 2.6, 2.0)));
	float id = hash(floor(vec2(UV.x / 0.55, UV.y / 0.55)));
	vec3 c = tint * (0.65 + 0.7 * id) * (0.2 + 1.25 * ridge) * (0.4 + 0.6 * smoothstep(0.0, 0.25, row));
	float moss = smoothstep(0.45, 0.72, fbm(wp.xz * 0.55 + wp.y));
	ALBEDO = mix(c, vec3(0.11, 0.14, 0.05) * (0.4 + ridge), moss * 0.8);
	// broken and missing tiles, as on the reference hall
	ALBEDO *= 1.0 - 0.75 * step(0.955, hash(floor(vec2(UV.x / 0.55, UV.y / 0.55)) + 7.0));
	float slope = (col - 0.5) * 2.0;
	NORMAL_MAP = vec3(0.5 + clamp(slope, -0.8, 0.8) * 0.45 * step(abs(slope), 0.8), 0.5 + (1.0 - smoothstep(0.0, 0.2, row)) * 0.25, 0.85);
	ROUGHNESS = 0.6; SPECULAR = 0.35;
}
