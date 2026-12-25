// Falling water: ragged, broken streams that thin into spray.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
#include "res://shaders/noise.gdshaderinc"
uniform sampler2D streaks : repeat_enable;
void fragment() {
	float a = texture(streaks, vec2(UV.x * 1.5, UV.y * 0.5 - TIME * 0.7)).r;
	float b = noise(vec2(UV.x * 14.0 + sin(UV.y * 9.0) * 0.6, UV.y * 7.0 - TIME * 6.0));
	float wobble = (noise(vec2(UV.y * 8.0 - TIME * 2.0, 1.0)) - 0.5) * 0.25;
	float edge = 1.0 - smoothstep(0.12, 0.5, abs(UV.x - 0.5 + wobble));
	ALBEDO = vec3(0.75, 0.8, 0.82);
	EMISSION = vec3(0.12, 0.1, 0.09);
	ALPHA = clamp(edge * (a * 0.9 + b * 0.8 - 0.35), 0.0, 0.75) * smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y) * 0.6);
	ROUGHNESS = 0.3;
}
