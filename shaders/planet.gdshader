shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 color_low : source_color = vec3(0.035, 0.07, 0.23);
uniform vec3 color_high : source_color = vec3(0.2, 0.36, 0.62);
uniform vec3 atmo_color : source_color = vec3(0.16, 0.56, 1.0);
uniform vec3 sun_direction = vec3(-0.62, 0.3, 0.58);

varying vec3 world_normal;
varying vec3 world_position;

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
	float amplitude = 0.55;
	for (int i = 0; i < 4; i++) {
		sum += amplitude * value_noise(p);
		p = p * 2.08 + vec3(7.1, 2.3, 4.7);
		amplitude *= 0.5;
	}
	return sum;
}

void vertex() {
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 sun_dir = normalize(sun_direction);
	// A slightly camera-side key angle exposes the cloud bands on the nightside
	// giant while the sky sun and scene light stay on the same upper-left side.
	float day = smoothstep(-0.24, 0.56, dot(n, sun_dir));
	float bands = 0.5 + 0.5 * sin(world_position.y * 0.0065
		+ sin(world_position.x * 0.0031 + world_position.z * 0.0024) * 1.9);
	vec3 surface = mix(color_low, color_high, bands);
	float storm = fbm(world_position * 0.0048 + vec3(1.2, 3.4, 0.7));
	surface = mix(surface, surface * 1.58 + vec3(0.035, 0.04, 0.1), smoothstep(0.52, 0.72, storm) * 0.46);
	float limb = 1.0 - clamp(dot(n, normalize(CAMERA_POSITION_WORLD - world_position)), 0.0, 1.0);
	float rim = pow(limb, 3.3);
	vec3 color = surface * (0.06 + day * 1.12);
	color += atmo_color * rim * (0.16 + day * 1.12);
	color += vec3(0.12, 0.28, 0.5) * pow(day, 4.0) * 0.18;
	ALBEDO = color;
}
