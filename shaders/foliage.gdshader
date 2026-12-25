// Alpha-cut leaf, needle and blossom cards with wind and backlight.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.12;
global uniform float wind_gust;
varying float shade;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sway * (1.0 + wind_gust * 3.0);
	VERTEX.x += sin(TIME * 1.6 + w.x * 0.7 + w.z * 0.5) * a * COLOR.a;
	VERTEX.y += sin(TIME * 2.3 + w.z * 0.9) * a * 0.4 * COLOR.a;
	shade = COLOR.r;
}
void fragment() {
	vec4 t = texture(card, UV);
	float lod = textureQueryLod(card, UV).x;
	ALPHA = t.a * (1.0 + max(lod, 0.0) * 0.3);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = t.rgb * tint * shade;
	BACKLIGHT = ALBEDO * 0.6;
	ROUGHNESS = 0.85; SPECULAR = 0.15;
}
