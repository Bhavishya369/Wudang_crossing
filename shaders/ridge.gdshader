// Far mountain silhouettes: flat haze colour per layer, brighter in their mist-filled feet.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 body : source_color;
uniform vec3 haze : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float mist = 1.0 - smoothstep(0.0, 1.0, UV.y + (fbm(wp.xz * 0.012) - 0.5) * 0.45);
	vec3 c = body * (0.9 + 0.2 * fbm(vec2(wp.x + wp.z, wp.y * 1.3) * 0.016));
	ALBEDO = mix(c, haze, mist);
}
