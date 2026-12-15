shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Use the apartment's atlas and material numbers. Coordinates follow each prop,
// keeping the weave, chipped corners and letterpress grain still as it moves.
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D chip_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D board_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D iron_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D weave_map : repeat_enable, filter_linear_mipmap;
uniform vec3 rim : source_color = vec3(.61,.78,.83);
uniform float edge_light = .24;
uniform bool reduced = false;
varying flat vec4 finish;
varying flat vec3 dimensions;
varying vec3 unit;
varying vec2 uv;
varying vec3 world_normal;

void vertex() {
	finish = INSTANCE_CUSTOM;
	unit = VERTEX;
	dimensions = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX * dimensions;
	vec3 n = abs(NORMAL);
	uv = n.y > .5 ? p.xz : n.z > .5 ? p.xy : p.zy;
	world_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	int kind = int(finish.a + .5) % 16;
	vec3 ink = finish.rgb;
	float rough = .79;
	float metal = 0.;
	float lit = .0;
	vec3 gap = (.5 - abs(unit)) * dimensions;
	// Distance from a box edge on the visible face, filtered below a pixel.
	float d = min(max(gap.x,gap.y),min(max(gap.y,gap.z),max(gap.x,gap.z)));
	float aa = max(fwidth(d),.00020);
	float edge = (1. - smoothstep(.0001, .001+aa, d))*min(1.,.0019/aa);
	float fresnel = pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
	if (kind == 1) {
		vec4 stucco = texture(wash_map, uv*.42);
		ink *= .53 + 1.02*stucco.b - .093*stucco.a;
		ink *= .83+.17*smoothstep(.0,.15,d);
	} else if (kind == 2) {
		vec4 stone = texture(chip_map, uv*.88);
		vec2 cut = abs(fract(uv*2.+.5)-.5);
		ink *= (.48+1.04*stone.b)*(1.-.28*smoothstep(.483,.5,max(cut.x,cut.y)));
		rough = .26+.32*stone.a;
	} else if (kind == 3) {
		vec4 wood = texture(board_map,uv*vec2(.85,1.32));
		ink *= .33+1.30*wood.b;
		rough = .47+wood.a*.21;
	} else if (kind == 4 || kind == 14) {
		vec4 oxide = texture(iron_map,uv*1.3);
		ink *= .58+.84*oxide.b;
		metal = kind == 14 ? .48 : .29;
		rough = .25+oxide.a*.29;
	} else if (kind == 5 || kind == 12) {
		vec4 cotton = texture(weave_map,uv*1.74);
		ink *= .53+.88*cotton.b;
		if (kind == 12) {
			vec2 petal = abs(fract(uv*vec2(12.,10.)+.5)-.5);
			ink = mix(ink,vec3(.92,.36,.35),.64*(1.-smoothstep(.08,.137,min(petal.x,petal.y)))*(1.-smoothstep(.14,.19,max(petal.x,petal.y))));
		}
		rough = .92;
	} else if (kind >= 6 && kind <= 9) {
		lit = kind==8 ? 1.03 : (kind==6 ? .51 : .78);
	} else if (kind == 10 || kind == 11 || kind == 13) {
		metal = .19;
		rough = .19;
	} else if (kind == 15) {
		ink += vec3(.045,.015,.0)*fresnel;
		rough = .88;
	} else if (!reduced) {
		ink *= .962+.074*texture(wash_map,uv*4.2).b;
	}
	if (kind < 5 || kind == 11 || kind == 14) {
		ink += vec3(.070,.058,.043)*edge;
	}
	float bounce = .48+.52*max(world_normal.y,.0);
	float back = .24 + .76 * smoothstep(-.2,.7,dot(world_normal,vec3(.68,.26,-.68)));
	ALBEDO = ink;
	ROUGHNESS = rough;
	SPECULAR = kind == 15 || kind == 0 ? .16 : .37;
	METALLIC = metal;
	EMISSION = ink*(lit+.034*bounce) + rim*fresnel*edge_light*back;
}
