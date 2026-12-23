shader_type spatial;
render_mode cull_disabled;

uniform sampler2D ripples : hint_normal, repeat_enable;
varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 uv = wpos.xz * 0.05;
	vec3 a = texture(ripples, uv + vec2(TIME * 0.06, 0.0)).xyz;
	vec3 b = texture(ripples, uv * 2.1 + vec2(TIME * 0.09, TIME * 0.02)).xyz;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.7;
	float foam = smoothstep(0.62, 0.75, (a.x + b.y) * 0.5);
	ALBEDO = mix(vec3(0.17, 0.30, 0.31), vec3(0.75, 0.83, 0.85), foam);
	ROUGHNESS = 0.08;
	METALLIC = 0.25;
}
