shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear;
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D chip_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D board_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D iron_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D weave_map : repeat_enable, filter_linear_mipmap;
uniform float powered = 1.0;
uniform float morning = 0.0;
uniform float cozy = 1.0;
varying vec3 position_ws;
varying vec3 face;
varying flat vec4 finish;
varying vec3 unit;
varying flat vec3 dimensions;

void vertex() {
	position_ws = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(mat3(MODEL_MATRIX) * NORMAL);
	unit = VERTEX;
	dimensions = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	finish = INSTANCE_CUSTOM;
}

float grain_at(vec2 cell) {
	return texture(grain, (floor(cell) + vec2(0.5)) / 256.0).r;
}

float patch(vec2 cell) {
	vec2 u = smoothstep(vec2(0.0), vec2(1.0), fract(cell));
	// The texture unit interpolates four samples in one tap, including on WebGL.
	return texture(grain, (floor(cell) + u + vec2(.5)) / 256.).r;
}

void fragment() {
	vec3 c = finish.rgb;
	vec3 p = position_ws;
	vec3 n = abs(face);
	vec2 uv = n.y > .6 ? p.xz : (n.z > .6 ? p.xy : p.zy);
	vec2 v = floor(uv * 64.0) / 64.0;
	int material = int(finish.a + 0.5);
	float dust = grain_at(v * 64.0);
	float ao = 1.0;
	float rough = .81;
	float metal = .0;
	float glow = 0.0;
	c *= .977 + dust * .046;
	vec2 cloth_uv = (n.y>.6 ? unit.xz*dimensions.xz : (n.z>.6 ? unit.xy*dimensions.xy : unit.zy*dimensions.zy));
	float frost = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	if (material == 1) {
		vec4 lime=texture(wash_map,uv/2.15);
		c*=(lime.b*1.13+.426)*(1.-.12*lime.a);
		// Limewash, damp and chipped paint. Match patterns across adjacent voxel faces.
		v += vec2(dot(floor(face*1.1),vec3(4.,7.,13.)),0.);
		float wet = patch(v * vec2(5.0, 1.8)) * .5 + patch(v * 1.2) * .5;
		float chip = patch(v * 8.0) * .27 + patch(v * 2.0) * .64 + .09 * dust;
		float edge = n.y > .6 ? min(4.-abs(p.x), 4.-abs(p.z)) :
			min(min(4.-abs(uv.x),p.y),3.6-p.y);
		float damp = smoothstep(.49,.76,wet+.08*(1.-smoothstep(.0,.8,edge)));
		c *= 1.018 - wet*.14 - floor(damp*5.)*.019;
		if (chip > .814 - damp*.123) {
			c = mix(c,vec3(.41,.365,.30),.104 + chip * .35);
		}
		ao *= .63 + .37*smoothstep(.0,.79,edge);
		if (n.y>.6 && p.y>3.3) {
			ao *= 1.0 - .21 * smoothstep(.35,4.65,length(p.xz));
		}
		if (n.y < .6) {
			ao *= .81 + .19*smoothstep(.1,.62,p.y);
			float drip = patch(v * vec2(12.0,1.35))*.72 + .28*grain_at(v*34.);
			c *= 1.0 - step(.71,drip)*.16*(1.-smoothstep(.0,1.24,edge));
		}
	} else if (material == 2) {
		// Pressed terrazzo tiles and dirty grouting.
		vec4 stone=texture(chip_map,p.xz);
		c*=.44+1.06*stone.b;
		rough=.433+.31*stone.a;
		vec2 tile = (p.xz + 4.0)*2.0;
		vec2 border = abs(fract(tile)-.5);
		float d = max(border.x,border.y);
		float cell = grain_at(floor(tile)*3.0);
		c *= (.937 + cell*.1) * (.822 + grain_at(uv * 32.) * .24 + dust*.09);
		if (grain_at(uv*42.) > .935) { c *= 1.20; }
		c *= 1.0 - .24*smoothstep(.465,.5,d);
		ao *= .51+.49*smoothstep(.0,1.04,min(4.-abs(p.x),4.-abs(p.z)));
		rough = .66;
	} else if (material == 3) {
		float g = patch(v * vec2(4.0, 66.0)) * .42 + patch(v * vec2(2.0, 17.)) * .58;
		c *= vec3(.79,.73,.72) + vec3(.40,.52,.54) * g;
		c*=.42+texture(board_map,uv*.93).b*1.12;
		rough = .615;
	} else if (material == 4) {
		vec4 iron=texture(iron_map,uv*1.24);
		c*=.48+iron.b;
		float rust = patch(v * 14.0) * .48 + dust * .11+iron.a*.41;
		c = mix(c,vec3(.52,.28,.16),smoothstep(.825,.91,rust));
		rough = .54;
		metal = .26;
	} else if (material == 5 || material==12) {
		vec4 yarn=texture(weave_map,cloth_uv*2.16+vec2(.371,.429));
		c*=.54+.884*yarn.b;
		float fold=abs(fract(cloth_uv.x*8.75+.5)-.5);
		c*=.898+.117*smoothstep(.08,.37,fold);
		if(material==5){
			vec2 weave = mod(floor(cloth_uv*28.),vec2(4.0));
			c *= 1.0 - .076 * (step(weave.x,.1) + step(weave.y,.1));
		}else{
			vec2 stitch=abs(floor((fract(cloth_uv*vec2(11.6,9.1)+.5)-.5)*27.+.5));
			if(max(stitch.x,stitch.y)<4. && min(stitch.x,stitch.y)<2.)c=mix(c,vec3(.94,.462,.414),.5);
			if(stitch.x+stitch.y<1.43)c=mix(c,vec3(1.,.83,.56),.7);
			float seam=1.-smoothstep(.001,.004,abs(abs(cloth_uv.y)-.254));
			c+=seam*.05;
		}
		c+=vec3(.07,.09,.084)*frost;
		rough=.899;
	} else if (material == 6) {
		float stripe = mod(floor(uv.y * 180.), 2.);
		float noise = grain_at(floor(uv * 140.) + floor(TIME * 20.0));
		c *= (.78 + stripe*.16 + noise*.19) * (.04 + powered*.96);
		c *= 1.0 - .23 * smoothstep(.0,.1,abs(fract(uv.y*.9 - TIME*.29)-.4));
		glow = 1.25 * powered;
	} else if (material >= 7) {
		glow = (material == 7 ? 1.07 : (material == 8 ? 3.5 * powered : 1.31 * powered));
		c *= material == 7 ? 1. : .11+.89*powered;
	}
	if (material == 0 || material == 3 || material == 4) {
		// Half-millimetre rim wear on hard surfaces; filter into the pixel footprint.
		vec3 gap = (.5 - abs(unit)) * dimensions;
		float edge = min(max(gap.x,gap.y),min(max(gap.y,gap.z),max(gap.x,gap.z)));
		float aa = max(fwidth(edge),.0008);
		float wear = 1.-smoothstep(.0005,.0005 + aa,edge);
		c += vec3(.126,.101,.081) * wear * min(1.,.002 / aa) * (.5+dust);
	}
	// Light pools are analytic so their falloff also survives the low preset.
	vec3 bounce = vec3(0.0);
	if(material==0){
		float facing=clamp(dot(face,normalize(vec3(-.615,.51,.49)))*.5+.5,.0,1.);
		c*=.77+.317*facing;
		c*=.87+.16*smoothstep(1.12,1.78,p.y);
		bounce+=vec3(.22,.31,.264)*frost*(.42+.43*smoothstep(1.,2.1,p.y));
	}
	if (material<6 || material==12) {
		vec3 offset = p - vec3(0.,2.82,-.2);
		float indirect = clamp(1.-dot(offset,offset)*.036,0.,1.);
		c *= mix(vec3(1.),vec3(1.0,.943,.821),cozy);
		c *= mix(vec3(.94,.95,1.),vec3(1.022,1.,.99),indirect);
		// A band of cold window light across the west wall and curtain.
		float glass = (1.-smoothstep(-4.,-1.02,p.x)) * (1.-smoothstep(.23,2.57,abs(p.z+.4)));
		bounce += c*vec3(.035,.092,.216)*glass*(1.-morning);
		if (morning>.0 && p.x<-3.83 && abs(p.y-2.)<.7 && abs(p.z+.4)<1.11) {
			bounce += vec3(.68,.39,.19);
		}
		if (morning > .0) {
			// Project light through the west window bars with a soft penumbra.
			float reach = max(0.,p.x+3.84);
			vec2 q = vec2(p.z+.4-.394*reach,p.y+.564*reach-2.);
			float blur = .031+.037*reach;
			vec2 gate = vec2(1.) - smoothstep(vec2(.96,.61),vec2(1.1,.78)+blur,abs(q));
			float slit = smoothstep(.012,.036+blur,abs(fract(q.x/.27+.5)-.5)*.27);
			slit *= smoothstep(.017,.057+blur,abs(q.y-.29));
			float beam = gate.x*gate.y*(.34+.66*slit);
			bounce += c*vec3(1.28,.862,.37)*beam;
		}
	}
	ALBEDO = c * ao;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = c * glow + bounce;
}
