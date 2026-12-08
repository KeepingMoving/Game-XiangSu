shader_type sky;

uniform vec4 zenith : source_color = vec4(0.42, 0.62, 0.77, 1.0);
uniform vec4 horizon : source_color = vec4(0.96, 0.78, 0.65, 1.0);
uniform vec4 cloud_light : source_color = vec4(1.0, 0.90, 0.77, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.84, 0.73, 0.73, 1.0);

float hash2(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float field(vec2 p) {
	vec2 ip = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash2(ip), hash2(ip + vec2(1.0, 0.0)), f.x),
		mix(hash2(ip + vec2(0.0, 1.0)), hash2(ip + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 base = mix(horizon.rgb, zenith.rgb, smoothstep(0.0, 0.55, elevation));
	vec2 plane = EYEDIR.xz / (0.15 + elevation);
	vec2 stamp = floor(plane * 92.0) / 92.0;
	float mass = field(stamp * 2.1) * 0.55 + field(stamp * 4.3) * 0.30 + field(stamp * 9.4) * 0.15;
	float cloud = smoothstep(0.54, 0.64, mass) * smoothstep(0.01, 0.12, elevation);
	vec3 light = mix(cloud_shade.rgb, cloud_light.rgb, smoothstep(0.54, 0.72, mass));
	COLOR = mix(base, light, cloud * 0.85);
}
