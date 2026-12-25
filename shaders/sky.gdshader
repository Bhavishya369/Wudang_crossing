// Golden-hour sky: warm haze, broad sun halo and lit cloud banks.
shader_type sky;
#include "res://shaders/noise.gdshaderinc"
void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	vec3 col = mix(vec3(0.98, 0.56, 0.21), vec3(0.93, 0.57, 0.31), smoothstep(0.02, 0.15, up));
	col = mix(col, vec3(0.52, 0.42, 0.48), smoothstep(0.12, 0.40, up));
	col = mix(col, vec3(0.12, 0.22, 0.43), smoothstep(0.36, 0.92, up));
	col += vec3(1.0, 0.66, 0.24) * (pow(s, 3.0) * 0.26 + pow(s, 24.0) * 0.42);
	vec2 uv = EYEDIR.xz / (up + 0.12);
	float broad = fbm(uv * vec2(0.7, 1.7));
	float fine = fbm(uv * vec2(2.2, 5.5));
	float c = smoothstep(0.42, 0.70, broad * 0.72 + fine * 0.36);
	vec3 cloud = mix(vec3(0.56, 0.32, 0.34), vec3(1.35, 0.90, 0.42), clamp(pow(s, 1.5) + (fine - 0.5) * 0.9, 0.0, 1.0));
	col = mix(col, cloud, c * smoothstep(0.02, 0.15, up) * (1.0 - smoothstep(0.6, 0.95, up)) * 0.85);
	col += vec3(1.0, 0.9, 0.7) * smoothstep(0.9994, 0.9997, s) * 4.0;
	COLOR = col;
}
