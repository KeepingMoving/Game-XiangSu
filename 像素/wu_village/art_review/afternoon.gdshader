shader_type sky;

uniform vec4 zenith : source_color = vec4(0.53, 0.60, 0.76, 1.0);
uniform vec4 horizon : source_color = vec4(0.92, 0.70, 0.66, 1.0);
uniform vec4 cloud_light : source_color = vec4(1.0, 0.83, 0.68, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.73, 0.61, 0.67, 1.0);
uniform vec3 phase = vec3(0.0);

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
	vec3 sun_direction = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(-0.82, 0.54, 0.16));
	float alignment = max(dot(EYEDIR, sun_direction), 0.0);
	vec3 base = mix(horizon.rgb, zenith.rgb, smoothstep(0.0, 0.68, elevation));
	base = mix(base, cloud_light.rgb, pow(alignment, 9.0) * 0.60);
	vec2 plane = EYEDIR.xz / (0.12 + elevation);
	vec2 stamp = floor(plane * 130.0) / 130.0;
	vec2 wind = vec2(stamp.x * 1.6 + stamp.y * 0.23, stamp.y * 3.3);
	float mass = 0.55 * field(wind) + 0.27 * field(wind * 2.4)
		+ 0.12 * field(wind * 5.7) + 0.06 * field(wind * 12.1);
	float cloud = smoothstep(0.49, 0.64, mass) * smoothstep(0.015, 0.10, elevation);
	vec3 clouds = mix(cloud_shade.rgb, cloud_light.rgb, smoothstep(0.49, 0.69, mass) + alignment * 0.12);
	vec3 color = mix(base, clouds, cloud * 0.83);
	float halo = 0.40 * pow(alignment, 90.0) + 0.28 * pow(alignment, 390.0);
	color = mix(color, vec3(1.0, 0.87, 0.64), halo * (1.0 - cloud * 0.48));
	float sun = smoothstep(0.9991, 0.9996, alignment) * (1.0 - cloud * 0.75);
	color = mix(color, vec3(1.0, 0.95, 0.78), sun);
	vec3 night_sky = mix(vec3(.17,.21,.31),vec3(.037,.059,.117),smoothstep(0.0,.61,elevation));
	color = mix(color, color * vec3(.94,.72,.73), phase.x*.65);
	color = mix(color, night_sky + cloud*vec3(.038,.044,.055), phase.y*.89);
	COLOR = mix(color, mix(vec3(.39,.24,.39),vec3(.115,.073,.21),elevation) + cloud*.038, phase.z*.80);
}
