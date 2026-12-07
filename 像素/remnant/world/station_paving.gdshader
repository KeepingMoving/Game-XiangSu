shader_type spatial;
// The workman's 72 x 38 cm flags are set in half bond. Details follow a 6 cm voxel grid.
varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patch(vec2 p) {
	vec2 a = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash21(a),hash21(a + vec2(1.,0.)),f.x),
		mix(hash21(a + vec2(0.,1.)),hash21(a + vec2(1.)),f.x),f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 grid = p / vec2(0.80, 0.43);
	grid.x += mod(floor(grid.y),2.) * 0.5;
	vec2 id = floor(grid), uv = fract(grid);
	vec2 border = min(uv,1.-uv) * vec2(0.80,0.43);
	float edge = min(border.x,border.y), aa = max(0.004, fwidth(p.x)+fwidth(p.y));
	float chipped = step(.77,hash21(floor(p/.09)))*step(.61,hash21(id+.43));
	float flag = smoothstep(0.007+chipped*.027-aa*0.21,0.018+chipped*.027+aa*0.21,edge);
	float fleck = hash21(floor(p / 0.06));
	float wear = hash21(id);
	float damp = smoothstep(0.60,0.72,patch(floor(p/0.12)*0.041 + vec2(7.3,14.)));
	vec3 granite = mix(vec3(.265,.295,.320), vec3(.394,.361,.324), wear);
	granite *= 0.78 + 0.25*wear + 0.12*fleck;
	float crack_x = mix(uv.x,1.-uv.x,step(.5,hash21(id+vec2(7.,1.))));
	float fault_line = abs(uv.y-(.19+.48*crack_x+floor(crack_x*9.)*.022+floor(crack_x*3.)*.036));
	float fault = (1.-smoothstep(.004,.029+aa*.38,fault_line))*step(.86,wear);
	granite *= 1.-.42*fault;
	granite *= .87+.21*patch(floor(p/.09)*.048);
	granite *= mix(vec3(1.), vec3(.49,.59,.64), damp);
	float lip = (1.-smoothstep(0.,0.044+aa,edge)) * flag;
	vec3 bed = mix(vec3(.114,.127,.131),granite,flag) + vec3(.066,.064,.058)*lip;
	ALBEDO = bed * mix(vec3(1.), COLOR.rgb*1.65, 0.18);
	ROUGHNESS = mix(0.88,0.40,damp*flag);
	METALLIC = damp*0.19;
	SPECULAR = mix(0.32,0.7,damp);
}
