// Waving silk: UV.x = 0 is the fixed end.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(0.72, 0.07, 0.06);
uniform float strength = 0.5;

void vertex() {
	float w = sin(UV.x * 9.0 - TIME * 5.0) + 0.5 * sin(UV.x * 17.0 - TIME * 8.0);
	VERTEX.z += w * strength * UV.x;
	VERTEX.y += sin(UV.x * 6.0 - TIME * 3.0) * strength * 0.6 * UV.x;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.6;
}
