shader_type spatial;
render_mode specular_disabled;

uniform sampler2D terrain : filter_linear, repeat_disable;
varying vec2 ground;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	// All footprints are in metres in the Street scene. Tiny pixels are
	// attenuated with distance so the ground doesn't shimmer as the camera turns.
	vec2 cell = floor(ground * 16.0);
	vec2 p = cell / 16.0;
	float grain = hash(cell);
	float patches = hash(floor(cell * 0.25));
	float grit = hash(floor(cell * 0.5));
	float clear = 1.0 - smoothstep(0.025, 0.14, length(fwidth(ground)));
	float noise = ((grain - 0.5) * 0.13 + (grit - 0.5) * 0.13) * clear + 0.12 * (patches - 0.5);
	// Baked deliberately as data channels (not sRGB): street, paving, water.
	vec3 map = texture(terrain, p / 256.0 + 0.5).rgb;
	float north = smoothstep(12., 65., -p.y);
	float east = smoothstep(12., 37., p.x) * smoothstep(17., 38., p.y);
	float grass_tone = hash(floor(p / 3.0)) * .4 + hash(floor(p)) * .28 + patches * .32;
	vec3 meadow = mix(vec3(.118,.214,.053), vec3(.264,.321,.074), grass_tone);
	meadow = mix(meadow, vec3(.348,.339,.09), north * .48);
	vec3 red_soil = mix(vec3(.399,.153,.058), vec3(.53,.219,.081), grass_tone);
	float plot = (1.-smoothstep(22., 27., abs(p.x - 48.))) * (1.-smoothstep(18., 23., abs(p.y-52.)));
	meadow = mix(meadow, red_soil, max(east * .37, plot));
	float root = length(p - vec2(55., 58.));
	meadow = mix(meadow, vec3(.146,.068,.048) * (.82 + .38 * grass_tone), 1.-smoothstep(5.,7.,root));
	float verge = map.r * 1.35 - .17 + noise * 1.85;
	vec3 sand = vec3(0.59,0.433,0.307);
	vec3 earth = mix(vec3(0.38,0.264,0.171), sand, smoothstep(.46,1.2,verge));
	earth = mix(meadow, earth, smoothstep(.08,.49,verge));

	// Staggered, irregular slabs along the four main axes and at front doors.
	float row = floor(p.y * 2.);
	vec2 tile = vec2((p.x + mod(row, 2.) * 0.5), p.y*2.);
	float variation = hash(floor(tile));
	float flags = smoothstep(.61,1.,map.g + variation * .4);
	vec2 joint = fract(tile);
	float seam = (1.0-step(0.059,min(joint.x,joint.y))) * clear;
	vec3 granite = mix(vec3(0.34,0.282,0.235), vec3(0.52,0.415,0.31),variation) * (1.-seam*0.12);
	// Pebbles, wear at slab corners and a few ochre leaves under the crown.
	float pebble = step(0.984,grain) * step(0.53,grit) * clear;
	float leaf = step(0.973,grit) * (1.-smoothstep(2.0,6.5,length(p + vec2(0.,5.)))) * step(0.35,grain);
	vec3 base = mix(earth, granite, flags) * (1.+noise);
	base = mix(base, mix(vec3(.17,.137,.089),vec3(.64,.53,.44),patches),pebble);
	// Keep a dry path wherever the lane crosses a shallow creek.
	float ripple = step(.93,hash(floor(p * vec2(1.1,7.0)) + vec2(floor(TIME * 1.6), 0.)));
	float depth = smoothstep(.46,.94,map.b);
	vec3 water = mix(vec3(.126,.374,.237),vec3(.039,.231,.206),depth) * (1.+noise);
	water += vec3(.16,.24,.2) * ripple * .65;
	base = mix(base, water, smoothstep(.25,.66,map.b - map.r * .94 + .26 * noise));
	ALBEDO = mix(base,vec3(.68,.38,.064),leaf);
	ROUGHNESS = 1.;
}
