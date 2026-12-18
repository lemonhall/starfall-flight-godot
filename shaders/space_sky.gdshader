shader_type sky;

uniform vec3 deep_space : source_color = vec3(0.009, 0.017, 0.04);
uniform vec3 zenith_space : source_color = vec3(0.035, 0.055, 0.13);
uniform vec3 nebula_teal : source_color = vec3(0.04, 0.36, 0.48);
uniform vec3 nebula_violet : source_color = vec3(0.34, 0.15, 0.5);
uniform vec3 sun_direction = vec3(-0.55, 0.23, -0.805);

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
		mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
		mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float sum = 0.0;
	float amplitude = 0.52;
	for (int i = 0; i < 5; i++) {
		sum += amplitude * value_noise(p);
		p = p * 2.07 + vec3(11.3, 5.7, 8.1);
		amplitude *= 0.5;
	}
	return sum;
}

float star_layer(vec3 direction, float scale, float threshold) {
	vec3 p = direction * scale;
	vec3 id = floor(p);
	vec3 local = fract(p) - 0.5;
	float seed = hash31(id + vec3(3.7, 1.9, 8.2));
	float chosen = step(threshold, seed);
	vec3 offset = (vec3(hash31(id + 7.1), hash31(id + 13.2), hash31(id + 19.3)) - 0.5) * 0.58;
	float distance_to_star = length(local - offset);
	float radius = mix(0.065, 0.17, hash31(id + 31.4) * hash31(id + 31.4));
	float star = smoothstep(radius, 0.0, distance_to_star) * chosen;
	return star * (0.35 + 0.65 * hash31(id + 5.3));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 color = mix(deep_space, zenith_space, smoothstep(-0.65, 0.9, dir.y));

	// A diagonal river of dust and emission. Five octaves keep it soft enough
	// to sit behind gameplay silhouettes without any texture assets.
	float large_noise = fbm(dir * 2.15 + vec3(1.7, 0.3, 4.1));
	float detail = fbm(dir * 4.9 + vec3(9.2, 1.2, 3.4));
	float ribbon = smoothstep(0.47, 0.77, large_noise + detail * 0.17);
	vec3 cloud_color = mix(nebula_teal, nebula_violet, smoothstep(0.32, 0.7, detail));
	color += cloud_color * ribbon * 0.52;
	color *= mix(1.0, 0.72, smoothstep(0.48, 0.76, detail));

	// Three scales of pin-sharp procedural stars.
	float stars_bright = star_layer(dir, 150.0, 0.982);
	float stars_fine = star_layer(dir + vec3(2.1, 4.7, 1.3), 285.0, 0.976);
	float stars_warm = star_layer(dir + vec3(8.4, 1.6, 3.3), 205.0, 0.988);
	color += vec3(0.7, 0.84, 1.0) * stars_bright * 2.4;
	color += vec3(0.44, 0.64, 0.9) * stars_fine * 0.9;
	color += vec3(1.0, 0.68, 0.4) * stars_warm * 1.7;

	// The warm sun is a deliberate composition anchor at the upper left.
	float sun_dot = max(dot(dir, normalize(sun_direction)), 0.0);
	vec3 sun_color = vec3(1.0, 0.62, 0.32);
	color += sun_color * (pow(sun_dot, 1300.0) * 11.0 + pow(sun_dot, 110.0) * 0.55 + pow(sun_dot, 12.0) * 0.11);
	COLOR = color;
}
