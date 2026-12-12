shader_type spatial;
render_mode specular_disabled;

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
	float verge = min(abs(p.x+3.0)-4.3, abs(p.y - p.x * 0.63) - 3.45);
	verge = min(verge, length((p - vec2(6.,3.)) * vec2(0.72,1.0))-6.8);
	verge += noise * 4. + hash(floor(p * 2.0));
	vec3 sand = vec3(0.59,0.433,0.307);
	vec3 earth = mix(sand, vec3(0.38,0.264,0.171),smoothstep(-2.5,0.,verge));
	earth = mix(earth, vec3(0.172,0.218,0.058), smoothstep(0.05,1.8,verge));

	// Staggered, irregular slabs at the bus stop and at the threshold.
	float row = floor(p.y * 2.);
	vec2 tile = vec2((p.x + mod(row, 2.) * 0.5), p.y*2.);
	float variation = hash(floor(tile));
	float stone = min(abs(p.x+3.)-3.2, length((p-vec2(2.,1.))*vec2(0.69,1.))-3.5);
	float flags = step(stone + variation * 2.8,0.0);
	vec2 joint = fract(tile);
	float seam = (1.0-step(0.059,min(joint.x,joint.y))) * clear;
	vec3 granite = mix(vec3(0.34,0.282,0.235), vec3(0.52,0.415,0.31),variation) * (1.-seam*0.12);
	// Pebbles, wear at slab corners and a few ochre leaves under the crown.
	float pebble = step(0.984,grain) * step(0.53,grit) * clear;
	float leaf = step(0.973,grit) * (1.-smoothstep(2.0,6.5,length(p + vec2(0.,5.)))) * step(0.35,grain);
	vec3 base = mix(earth, granite, flags) * (1.+noise);
	base = mix(base, mix(vec3(.17,.137,.089),vec3(.64,.53,.44),patches),pebble);
	ALBEDO = mix(base,vec3(.68,.38,.064),leaf);
	ROUGHNESS = 1.;
}
