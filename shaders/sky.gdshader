shader_type sky;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 horizon = vec3(0.94, 0.43, 0.27);
	vec3 dusk = vec3(0.48, 0.34, 0.43);
	vec3 zenith = vec3(0.15, 0.20, 0.34);
	vec3 col = mix(horizon, dusk, smoothstep(0.015, 0.34, up));
	col = mix(col, zenith, smoothstep(0.34, 0.96, up));
	float horizon_glow = exp(-abs(EYEDIR.y) * 9.0);
	col = mix(col, vec3(1.0, 0.53, 0.34), horizon_glow * 0.24);
	vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.22);
	float cloud = smoothstep(0.43, 0.78, fbm(uv * vec2(0.9, 2.0) + TIME * 0.004));
	col = mix(col, vec3(0.98, 0.66, 0.49), cloud * smoothstep(0.01, 0.34, EYEDIR.y) * 0.38);
	if (LIGHT0_ENABLED) {
		float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += LIGHT0_COLOR * (pow(sun, 10.0) * 0.24 + pow(sun, 520.0) * 1.8);
	}
	COLOR = col;
}
