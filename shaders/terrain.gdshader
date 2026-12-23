shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 world_position;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float broad = noise(world_position.xz * 0.035);
	float medium = noise(world_position.xz * 0.22);
	float fine = noise(world_position.xz * 1.2);
	float variation = broad * 0.44 + medium * 0.34 + fine * 0.22;
	float slope = smoothstep(0.42, 0.86, 1.0 - NORMAL.y);
	float vegetation = smoothstep(0.0, 0.12, COLOR.g - COLOR.r);

	vec3 grass = mix(vec3(0.08, 0.16, 0.06), vec3(0.25, 0.36, 0.15), variation);
	float flecks = smoothstep(0.78, 0.96, fine) * 0.08;
	grass += vec3(flecks * 0.75, flecks, flecks * 0.45);
	vec3 rock_tint = mix(vec3(0.73, 0.69, 0.62), vec3(1.0, 0.94, 0.83), variation);
	vec3 rock = COLOR.rgb * rock_tint;
	vec3 ground = mix(COLOR.rgb, grass, vegetation * 0.78);
	ALBEDO = mix(ground, rock, slope * 0.9);
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
