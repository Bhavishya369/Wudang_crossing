// Soft, drifting camera-facing mist card with depth fade so it never cuts hard into rock.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.82, 0.86, 0.87);
uniform float density = 0.45;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 0.13 + MODEL_MATRIX[3].z * 0.07;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
			MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float soft = clamp(1.0 - dot(p, p), 0.0, 1.0);
	float n = fbm(UV * vec2(4.0, 2.2) + vec2(TIME * 0.03 + seed, seed));
	float d = texture(depth_tex, SCREEN_UV).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float depth_fade = clamp((VERTEX.z - v.z / v.w) / 8.0, 0.0, 1.0);
	ALBEDO = tint;
	ALPHA = soft * soft * smoothstep(0.25, 0.75, n) * density * smoothstep(6.0, 30.0, -VERTEX.z) * depth_fade;
}
