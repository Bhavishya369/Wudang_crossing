// Waving silk: UV.x = 0 is the fixed end.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(0.72, 0.07, 0.06);
uniform float strength = 0.5;
uniform float trim = 0.0;   // 1 = banner with gilt border and forked tail

void vertex() {
	float w = sin(UV.x * 9.0 - TIME * 5.0) + 0.5 * sin(UV.x * 17.0 - TIME * 8.0);
	VERTEX.z += w * strength * UV.x;
	VERTEX.y += sin(UV.x * 6.0 - TIME * 3.0) * strength * 0.6 * UV.x;
}

void fragment() {
	vec3 c = tint * (0.82 + 0.18 * sin(UV.x * 60.0) * sin(UV.y * 14.0) + 0.1 * sin(UV.x * 9.0 - TIME * 5.0));
	if (trim > 0.5) {
		if (UV.x > 0.8 && abs(UV.y - 0.5) < (UV.x - 0.8) * 1.6) {
			discard;
		}
		float edge = max(step(UV.y, 0.11), step(0.89, UV.y));
		float key = step(0.5, fract(UV.x * 22.0)) * step(abs(UV.y - 0.5), 0.1) * step(UV.x, 0.74);
		c = mix(c, vec3(0.55, 0.37, 0.09), max(edge, key));
	}
	ALBEDO = c;
	BACKLIGHT = c * 0.4;
	ROUGHNESS = 0.6;
}
