shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
uniform vec4 dry_earth : source_color = vec4(0.677, 0.650, 0.643, 1.0);
uniform vec4 wheel_track : source_color = vec4(0.595, 0.569, 0.563, 1.0);
uniform vec4 verge : source_color = vec4(0.570, 0.527, 0.446, 1.0);
uniform vec4 turf : source_color = vec4(0.482, 0.517, 0.374, 1.0);
uniform vec4 stubble : source_color = vec4(0.564, 0.552, 0.412, 1.0);
uniform vec4 tilled : source_color = vec4(0.565, 0.459, 0.369, 1.0);
uniform float earth_reflectance : hint_range(0.12, 1.2) = 0.74;
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Rounded track ends let a worn lane enter another without a rectangular seam.
float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 axis = b - a;
	return length(p - a - axis * clamp(dot(p-a, axis)/dot(axis,axis), 0.0, 1.0));
}

void fragment() {
	vec2 p = ground;
	float mottling = (texture(mineral, p * 0.081).r - 0.86)*5.5;
	float grain = (texture(mineral, p * 0.54).r - 0.88)*4.5;
	float weather = 0.45*sin(p.x*0.60+p.y*0.41) + 0.35*cos(p.x*0.93-p.y*0.38) + 0.2*sin(p.y*1.8);
	float bend = 0.18*sin(p.y*0.49) + 0.16*sin(p.y*0.17);
	float edge = segment_distance(p, vec2(0,-32), vec2(0,16)) - 2.60;
	edge = min(edge, segment_distance(p-vec2(bend,0), vec2(-15.8,-24.8),vec2(-15.8,8.3))-1.52);
	edge = min(edge, segment_distance(p, vec2(6.9,-15.1),vec2(6.9,9.5))-2.57);
	edge = min(edge, segment_distance(p, vec2(-15.8,-19.2),vec2(6,-19.2))-1.87);
	edge = min(edge, segment_distance(p, vec2(-16.4,0),vec2(5.9,0))-1.85);
	edge = min(edge, segment_distance(p, vec2(-16.1,10.4),vec2(6,10.4))-1.85);
	edge = min(edge, segment_distance(p, vec2(-15.8,-13.7),vec2(-6.7,-11))-0.50);
	edge += weather*0.38 + (mottling-0.65)*0.45;
	float rut_strength = 1.0-smoothstep(0.035,0.27,abs(edge+0.84 + 0.1*sin(p.x+p.y)));
	float worn = (1.0-smoothstep(-0.26,0.20,edge)) * rut_strength * (0.55+0.35*sin(p.y*0.44+p.x*0.81));
	vec3 road = mix(dry_earth.rgb,wheel_track.rgb,clamp(worn+0.14*weather,0.0,0.83));
	vec3 shoulder = mix(verge.rgb,road,1.0-smoothstep(-0.40,0.24,edge));
	vec3 grass = mix(turf.rgb,stubble.rgb,clamp(0.48+weather*0.42+(mottling-.65)*0.41,0.0,1.0));
	vec3 soil = mix(shoulder,grass,smoothstep(-0.12,0.88,edge));
	// Shallow plough ridges continue beneath the field plants and outside the village wall.
	vec2 cane_edge = min(p-vec2(-13.8,-19.7),vec2(-7.84,-11.0)-p);
	float crop = smoothstep(-0.25,0.2,min(cane_edge.x,cane_edge.y)+weather*.13);
	float far_field = smoothstep(23.4,26.2,-p.x) * (1.0-smoothstep(12.0,19.0,abs(p.y+12.0)));
	float furrow = 0.63 + 0.28*sin((p.x + 0.06*weather)*6.55);
	soil = mix(soil,tilled.rgb*furrow, max(crop,far_field*0.63));
	// Compatibility writes sRGB directly. The approved GLBs supply linear
	// COLOR_0 through the post-importer; match that response on procedural soil.
	vec3 calibrated = OUTPUT_IS_SRGB ? pow(soil, vec3(2.2)) : soil;
	ALBEDO = calibrated * earth_reflectance * clamp(0.99 + 0.24*mottling + 0.23*grain + weather*0.085,0.69,1.27);
	// The entrance wash carries the packed lane's palette at its northern rim.
	// The plain field mesh uses its default opaque vertex color throughout.
	if (COLOR.a < 1.0) {
		vec3 packed = COLOR.rgb * texture(mineral, vec2(p.x, -p.y) * 0.38).rgb;
		float aggregate = texture(mineral, (floor(p * 20.0) + 0.5) * 0.087).r;
		packed *= clamp(0.99 + (aggregate - 0.86) * 0.90, 0.88, 1.10);
		ALBEDO = mix(packed, ALBEDO, COLOR.a);
	}
	ROUGHNESS = 0.98;
}
