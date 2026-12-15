shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Artwork is engraved in 1920 x 1080 door coordinates. Only the baked
// textures ship. 0 is the first frame, 1 the bare enamel, 2 the loose 4.
uniform int part;
uniform sampler2D letters : filter_linear, repeat_disable;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patina(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
		mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),f.x),f.y);
}

float bloom(vec2 p) {
	return exp(-dot(p,p));
}

float box(vec2 p, vec2 half_size, float radius) {
	vec2 d = abs(p) - half_size + radius;
	return min(max(d.x, d.y), 0.) + length(max(d, vec2(0.))) - radius;
}

float ink(float distance) {
	return 1.-smoothstep(-.4,.4,distance);
}

vec2 turn(vec2 p, float a) {
	return vec2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));
}

// The stencil's narrow ties keep both counters attached to the metal sheet.
float four(vec2 p) {
	p.x -= 6.;
	float stem = box(p-vec2(29,0),vec2(14.5,91),1.6);
	float arm = box(p-vec2(0,31),vec2(70,13),1.3);
	float leg = max(abs(p.x+.597*p.y+42.)-16.,abs(p.y+31.)-60.);
	leg = max(leg,-p.x-70.);
	return min(stem, max(min(arm,leg),p.x-9.5));
}

float zero(vec2 p) {
	float outer = box(p,vec2(63,92),56.);
	float inner = box(p,vec2(33.5,65),30.);
	return max(max(outer,-inner),2.5-abs(p.x));
}

vec3 fastener(vec3 under, vec2 p, float angle, float radius, float grit) {
	float r = length(p);
	vec3 c = under * (1.-.79*bloom((p-vec2(1,4))/(radius*1.43)));
	float d = r-radius;
	vec2 q = turn(p,angle);
	float slot = box(q,vec2(radius-.7,radius*.143),.6);
	float slope = clamp(.53-.53*p.y/radius,0.,1.);
	vec3 brass = mix(vec3(.095,.065,.034),vec3(.78,.62,.38),slope);
	brass += .47*bloom((p+vec2(.26,.64)*radius)/vec2(radius*.51,radius*.18));
	brass *= .77+grit*.35;
	brass *= 1.-.79*ink(slot);
	brass += .22*ink(abs(slot-.47)-.61)*step(0.,q.y);
	c = mix(c,vec3(.055,.047,.029),ink(d-2.2));
	c = mix(c,brass,ink(d));
	return c;
}

vec3 timber(vec2 p, float grit, float flake) {
	float warp = patina(p/vec2(44,203));
	float rings = patina(vec2(p.x*.141+warp*1.6,p.y*.005));
	float cut = patina(vec2(p.x*.73+rings*2.,p.y*.023));
	float stain = patina(p/78.)*.55+patina(p/27.)*.26+patina(p/8.)*.19;
	float worn = smoothstep(.69,.84,stain*.38+flake*.31+cut*.31);
	vec3 c = mix(vec3(.118,.183,.156),vec3(.25,.19,.122),worn);
	c *= .41 + stain*.47+cut*.26+grit*.23+rings*.2;
	// Two raised stiles with exposed varnish at their inside edges.
	float x = abs(p.x+3.+.003*p.y);
	c *= .66+.34*smoothstep(0.,72.,439.-x);
	for (int i=0; i<2; i++) {
		float start = i==0 ? 440. : 534.;
		float s = x-start;
		c *= 1.-.74*bloom(vec2((s+6.)/5.,0.));
		c += vec3(.109,.099,.062)*bloom(vec2(s/2.7,0.))*(.45+cut);
		c *= 1.-.77*bloom(vec2((s-23.)/8.,0.));
		c += vec3(.05,.074,.052)*bloom(vec2((s-12.)/6.,0.));
	}
	c += vec3(.168,.104,.046)*bloom((p-vec2(-67,-197))/vec2(370,303));
	c += vec3(.084,.094,.066)*bloom((p-vec2(184,-200))/vec2(110,360))*stain;
	return c*(.6+.55*flake);
}

vec3 peephole(vec3 under, vec2 p, float grit) {
	float d = length(p);
	vec3 brass = vec3(.38,.285,.164)*(.54-.38*p.y/max(d,1.)+.28*grit);
	vec3 c = under * (1.-.93*bloom((p-vec2(0,12))/vec2(36,39)));
	c = mix(c,brass,ink(d-26.));
	c *= 1.-.75*ink(abs(d-22.)-1.);
	c = mix(c,brass*.51,ink(d-19.));
	c = mix(c,vec3(.016,.023,.021),ink(d-13.));
	c += vec3(.44,.58,.49)*bloom((p-vec2(-3,-7))/vec2(5,1.8));
	c += vec3(.36,.184,.105)*bloom((p-vec2(6,4))/vec2(3,4));
	return c;
}

vec3 light_fixture(vec3 under, vec2 p, float grit, float flake) {
	vec3 c = under * (1.-.78*bloom((p-vec2(3,1))/vec2(171,68)));
	vec3 brass = vec3(.31,.252,.167)*(.47+.7*flake+.34*grit);
	float pipe = box(p+vec2(0,181),vec2(11,162),2.);
	c = mix(c,brass*(.22+.52*bloom(vec2((p.x+5.)/3.6,0.))),ink(pipe));
	float mount = box(p+vec2(0,36),vec2(87,29),13.);
	c = mix(c,brass*(.19+.59*ink(abs(mount+2.)-1.)),ink(mount));
	float glass = box(p-vec2(0,3),vec2(92,22),19.);
	float ridges = .08*cos(p.x*1.09)+.04*cos(p.x*2.18);
	float filament = bloom(p/vec2(88,19));
	vec3 bulb = vec3(.46,.32,.186)+vec3(.46,.46,.34)*filament+ridges+.05*grit;
	bulb *= .63+.37*smoothstep(-1.,13.,glass*-1.);
	c = mix(c,bulb,ink(glass));
	float hood = box(p+vec2(0,16),vec2(119.-.39*(p.y+16.),17),10.);
	c = mix(c,brass*(.31+.47*bloom(vec2((p.x+28.)/48.,0.))+.34*ink(abs(hood+2.)-1.)),ink(hood));
	float lip = box(p,vec2(133,4),3.);
	c = mix(c,brass*(.59+.8*step(2.,p.y)),ink(lip));
	c *= 1.-.7*ink(abs(abs(p.x)-70.)-2.2)*ink(abs(p.y-13.)-9.);
	c += vec3(.17,.108,.047)*bloom((p-vec2(0,11))/vec2(139,36));
	return c;
}

vec3 porcelain(vec2 p, float d, float grit, float flake, bool loose) {
	float pits = .38*patina(p/18.)+.35*patina(p/5.7)+.17*flake+.10*grit;
	float chips = smoothstep(.74,.786,pits+.152*smoothstep(-18.,-3.,d));
	float light = .34+.66*bloom((p+vec2(72,137))/vec2(391,328));
	vec3 c = loose ? vec3(.113,.247,.202) : vec3(.089,.214,.185);
	c *= .64+.39*flake+.36*pits;
	c += vec3(.13,.127,.079)*bloom((p+vec2(84,175))/vec2(193,142));
	c += vec3(.047,.086,.09)*bloom((p-vec2(256,-74))/vec2(127,248));
	float mark = four(p-vec2(168,34));
	float rim = ink(abs(d+6.)-.76)*.38;
	if (!loose) {
		mark = min(four(p-vec2(-168,34)),zero(p-vec2(0,34)));
		vec2 text_uv = (p+vec2(168,134))/vec2(336,48);
		float text = texture(letters, text_uv).a;
		float rule = box(vec2(abs(p.x)-223.,p.y+110.),vec2(51.,1.1),.5);
		rim = max(text,max(ink(rule),max(ink(abs(d+17.)-2.3),ink(abs(d+25.)-.8))));
	}
	float wear = .74+.22*flake+.1*grit;
	float stroke = ink(mark+(grit-.5)*.9);
	vec3 ivory = vec3(.94,.853,.659)*wear;
	c = mix(c,ivory,max(stroke,rim));
	c += vec3(.09,.072,.041)*ink(abs(mark+.91)-.79);
	// Rounded rolled lip, fine edge rust and chipped vitreous glaze.
	c *= 1.-.53*ink(abs(d+10.)-2.);
	c += vec3(.46,.37,.244)*ink(abs(d+4.)-1.52)*(.62-.35*p.y/168.);
	c = mix(c,mix(vec3(.145,.081,.043),vec3(.51,.26,.112),grit),chips*(1.-.4*stroke));
	c += vec3(.12,.121,.098)*bloom(vec2((p.x+p.y*.42+133.)/68.,(p.y+161.)/192.));
	c *= light * (.86+.22*grit);
	return c;
}

void fragment() {
	vec2 p = (UV-.5)*vec2(1920,1080);
	float grit = grain(floor(p));
	float flake = patina(p/2.7)*.5+patina(p/13.)*.32+grit*.18;
	vec3 c = timber(p,grit,flake);
	c = light_fixture(c,p+vec2(0,292),grit,flake);
	c = peephole(c,p-vec2(-3,330),grit);
	float edge = box(p,vec2(347,169),31.);
	float shadow = box(p-vec2(5,23),vec2(352,174),31.);
	c *= .17+.83*smoothstep(-18.,24.,shadow);
	c = mix(c,vec3(.025,.024,.017),ink(box(p-vec2(0,7),vec2(348,170),31.)));
	vec3 plate = porcelain(p,edge,grit,flake,false);
	c = mix(c,plate,ink(edge));
	c = fastener(c,vec2(abs(p.x)-300.,p.y+1.),p.x<0.?-.82:.39,13.,grit);
	vec2 pin = p-vec2(48,-110);
	c = fastener(c,pin,.7,10.,grit);
	c = mix(c,vec3(.48,.056,.029)+vec3(.4,.09,.025)*bloom(pin/5.),ink(length(pin)-8.1));
	c += vec3(.71,.44,.31)*bloom((pin+vec2(3,4))/vec2(2.3,1.7));
	c += vec3(.17,.022,.009)*bloom(pin/18.);
	vec2 tag = turn(p-vec2(168,-64),-.017)-vec2(0.,94.);
	float tag_edge = box(tag,vec2(81.,108.),6.);
	float tag_shadow = box(tag-vec2(2.,5.),vec2(81.,108.),6.);
	vec3 numeral = porcelain(tag+vec2(168,30),tag_edge,grit,flake,true);
	numeral = fastener(numeral,p-vec2(168,-64),-.29,7.2,grit);
	float alpha = 1.;
	if (part==0) {
		c *= .22+.78*smoothstep(-2.,6.,tag_shadow);
		c = mix(c,numeral,ink(tag_edge));
	} else if (part==2) {
		c = numeral;
		alpha = ink(tag_edge);
	}
	float falloff = bloom(p/vec2(583,553)) * (1.-smoothstep(.74,1.,max(abs(UV.x-.5),abs(UV.y-.5))*2.));
	vec3 ambient = mix(vec3(.027,.047,.047),c*vec3(.75,.852,.862),falloff);
	COLOR = vec4(ambient,alpha);
}
