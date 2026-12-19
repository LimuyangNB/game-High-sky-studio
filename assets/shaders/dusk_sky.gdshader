shader_type sky;

// 2.1.1 视觉版：程序化黄昏天空 + 分层云 + 方向光驱动的太阳。
// 方向光在天空中的位置与场景里第一盏 DirectionalLight3D 保持一致。

uniform vec3 sky_top_color : source_color = vec3(0.055, 0.11, 0.28);
uniform vec3 sky_upper_color : source_color = vec3(0.22, 0.28, 0.56);
uniform vec3 sky_horizon_color : source_color = vec3(1.0, 0.48, 0.26);
uniform vec3 sky_horizon_cool_color : source_color = vec3(0.52, 0.35, 0.55);
uniform vec3 ground_color : source_color = vec3(0.035, 0.04, 0.065);
uniform vec3 sun_color : source_color = vec3(1.0, 0.72, 0.40);
uniform vec3 cloud_dark_color : source_color = vec3(0.12, 0.14, 0.27);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.58, 0.34);
uniform vec3 cloud_rim_color : source_color = vec3(1.0, 0.86, 0.66);

uniform float sun_disk_intensity : hint_range(1.0, 64.0, 0.5) = 18.0;
uniform float sun_glow_intensity : hint_range(0.0, 3.0, 0.01) = 1.0;
uniform float cloud_coverage : hint_range(0.0, 1.0, 0.01) = 0.54;
uniform float cloud_scale : hint_range(0.1, 4.0, 0.01) = 0.85;
uniform float cloud_speed : hint_range(0.0, 0.2, 0.001) = 0.010;
uniform float cloud_opacity : hint_range(0.0, 1.0, 0.01) = 0.92;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	mat2 rotate = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		value += amplitude * value_noise(p);
		p = rotate * p * 2.03 + vec2(11.7, 5.3);
		amplitude *= 0.5;
	}
	return value;
}

void sky() {
	float y = EYEDIR.y;
	float h = clamp(y, 0.0, 1.0);

	vec3 light_dir = vec3(0.0, 0.25, 0.30);
	if (LIGHT0_ENABLED) {
		// Godot 4.6 passes the side the directional light comes from here.
		light_dir = normalize(LIGHT0_DIRECTION);
	}
	light_dir = normalize(light_dir);

	// Flat azimuth direction toward the sun, used to warm the horizon.
	vec3 flat_eye = normalize(vec3(EYEDIR.x, 0.0, EYEDIR.z) + vec3(0.0001));
	vec3 flat_sun = normalize(vec3(light_dir.x, 0.0, light_dir.z) + vec3(0.0001));
	float azimuth_to_sun = pow(max(dot(flat_eye, flat_sun), 0.0), 1.4);

	vec3 horizon = mix(sky_horizon_cool_color, sky_horizon_color, 0.35 + 0.65 * azimuth_to_sun);
	vec3 color = mix(horizon, sky_upper_color, smoothstep(0.0, 0.30, h));
	color = mix(color, sky_top_color, smoothstep(0.22, 0.92, h));

	float sun_dot = max(dot(EYEDIR, light_dir), 0.0);
	float sun_angle = acos(clamp(dot(EYEDIR, light_dir), -1.0, 1.0));

	// Broad sunset scattering + bright halo.
	color += sun_color * pow(sun_dot, 5.0) * 0.12 * sun_glow_intensity;
	color += sun_color * pow(sun_dot, 24.0) * 0.30 * sun_glow_intensity;
	color += sun_color * pow(sun_dot, 180.0) * 0.70 * sun_glow_intensity;

	// Clouds are projected onto a virtual plane above the camera.
	float cloud_visible = smoothstep(0.015, 0.20, y);
	if (y > 0.0) {
		vec2 uv = EYEDIR.xz / (y + 0.16);
		vec2 wind = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.34);
		float base_noise = fbm(uv * cloud_scale + wind);
		float detail_noise = fbm(uv * cloud_scale * 2.55 - wind * 1.35 + vec2(4.1, 1.7));
		float density = base_noise * 0.74 + detail_noise * 0.26;
		float threshold = 1.0 - cloud_coverage;
		float cloud_mask = smoothstep(threshold - 0.18, threshold + 0.18, density) * cloud_visible;

		float sunward = pow(sun_dot, 2.0);
		float low_cloud = 1.0 - smoothstep(0.03, 0.58, h);
		vec3 cloud_color = mix(cloud_dark_color, cloud_lit_color, clamp(sunward * 1.05 + low_cloud * 0.38, 0.0, 1.0));
		cloud_color = mix(cloud_color, sun_color, sunward * 0.26);
		float rim = smoothstep(0.10, 0.46, density) * (1.0 - smoothstep(0.46, 0.80, density));
		cloud_color += cloud_rim_color * rim * (0.10 + 0.35 * sunward);

		color = mix(color, cloud_color, cloud_mask * cloud_opacity);
	}

	// Sun disk, partly veiled by clouds. LIGHT0_SIZE is the angular diameter.
	float sun_radius = max(LIGHT0_SIZE * 0.5, 0.004);
	float sun_disk = 1.0 - smoothstep(sun_radius * 0.72, sun_radius * 1.18, sun_angle);
	color = mix(color, sun_color * sun_disk_intensity, sun_disk);

	// Fade into a dark ground color below the horizon.
	float below_horizon = 1.0 - smoothstep(-0.14, 0.0, y);
	color = mix(color, ground_color, below_horizon);

	COLOR = color;
}
