shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded;

uniform sampler2D streaks : repeat_enable;

void fragment() {
	float a = texture(streaks, vec2(UV.x * 2.0, UV.y * 0.6 - TIME * 0.75)).r;
	float b = texture(streaks, vec2(UV.x * 4.3 + 0.37, UV.y * 1.1 - TIME * 1.25)).r;
	float body = a * 0.6 + b * 0.6;
	float edge = smoothstep(0.0, 0.28, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x));
	ALBEDO = mix(vec3(0.62, 0.72, 0.76), vec3(0.98), clamp(body, 0.0, 1.0));
	ALPHA = clamp(edge * (body * 1.3 - 0.1) * smoothstep(0.0, 0.05, UV.y), 0.0, 0.95);
}
