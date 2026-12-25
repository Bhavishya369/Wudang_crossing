shader_type spatial;
uniform sampler2D ripples : hint_normal, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wpos.xz * 0.04;
	vec3 a = texture(ripples, uv + vec2(TIME * 0.03, 0.0)).xyz;
	vec3 b = texture(ripples, uv * 2.3 + vec2(TIME * 0.05, TIME * 0.015)).xyz;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.35;
	ALBEDO = vec3(0.045, 0.09, 0.09);
	ROUGHNESS = 0.06; METALLIC = 0.45; SPECULAR = 0.6;
}
