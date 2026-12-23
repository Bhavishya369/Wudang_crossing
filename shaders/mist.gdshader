// Soft camera-facing mist card.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D wisps : repeat_enable;
uniform vec3 tint : source_color = vec3(0.82, 0.86, 0.87);
uniform float density = 0.45;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
			MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float soft = clamp(1.0 - dot(p, p), 0.0, 1.0);
	float n = texture(wisps, UV * 0.8 + vec2(TIME * 0.008, 0.0)).r;
	float near_fade = smoothstep(8.0, 30.0, -VERTEX.z);
	ALBEDO = tint;
	ALPHA = soft * soft * smoothstep(0.2, 0.8, n) * density * near_fade;
}
