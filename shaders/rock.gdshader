// Karst sandstone: vertical streaks, horizontal strata and moss on upward faces.
shader_type spatial;
render_mode cull_back;

uniform vec3 rock_light : source_color = vec3(0.62, 0.55, 0.43);
uniform vec3 rock_dark : source_color = vec3(0.27, 0.27, 0.25);
uniform vec3 moss : source_color = vec3(0.17, 0.29, 0.15);

varying vec3 wpos;
varying vec3 wnormal;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float streak = noise(vec2((wpos.x + wpos.z) * 0.7, wpos.y * 0.06));
	float strata = noise(vec2(wpos.y * 0.55, (wpos.x - wpos.z) * 0.04));
	vec3 col = mix(rock_dark, rock_light, clamp(streak * 0.75 + strata * 0.55 - 0.2, 0.0, 1.0));
	float patch_n = noise(wpos.xz * 0.25 + wpos.y * 0.17) * 0.7 + noise(wpos.xy * 1.3) * 0.3;
	float green = smoothstep(0.35, 0.75, wnormal.y + patch_n * 0.6);
	green = max(green, smoothstep(0.62, 0.72, patch_n));
	ALBEDO = mix(col, moss * (0.7 + 0.6 * noise(wpos.xz * 2.0)), green);
	ROUGHNESS = 0.95;
}
