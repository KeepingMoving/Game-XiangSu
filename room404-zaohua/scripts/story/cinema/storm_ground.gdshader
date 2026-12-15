shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D chip_map : repeat_enable, filter_linear_mipmap;
uniform float seconds;
uniform float lightning;
uniform vec3 estate;
varying vec3 loc;
void vertex(){loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-estate;}
vec2 hash(vec2 xy){
	return fract(sin(vec2(dot(xy,vec2(127.1,311.7)),dot(xy,vec2(269.5,183.3))))*397.1879);
}
float ripples(vec2 p){
	vec2 cell=floor(p);
	vec2 seed=hash(cell);
	vec2 q=fract(p)-(.2+.6*seed);
	float t=fract(seed.x+seconds*(1.12+seed.y*.76));
	float d=length(q)-.19*t;
	return (1.-smoothstep(.0,.037,abs(d)))*(1.-t)*smoothstep(.0,.12,t);
}
float shine(vec3 p, vec3 r, vec3 lamp, vec2 extent){
	vec3 gap=(lamp-p);
	vec2 hit=p.xy+r.xy*(gap.z/min(-.001,r.z))-lamp.xy;
	float d=length(hit/extent);
	return .61*exp(-d*d*1.2)+.39*exp(-1.29*d);
}
void fragment() {
	vec2 p=loc.xz;
	float grit=texture(chip_map,p*.72).b;
	float water=texture(wash_map,p*.34).b;
	float ripple=ripples(p*3.)*.55+.54*ripples(p*5.+1.);
	vec3 eye=CAMERA_POSITION_WORLD-estate;
	vec3 view_ray=normalize(loc-eye);
	vec3 r=reflect(view_ray,vec3(.0,1.,.0));
	float wet=smoothstep(.18,.71,water+.21*grit);
	vec2 shift=vec2(grit-.52,texture(wash_map,p*vec2(2.9,7.)).r-.42);
	r.xy+=shift*vec2(.19,.37)*(1.28-wet*.76)+vec2(.066,-.13)*ripple;
	vec2 inset=abs(fract(p*vec2(1.14,1.73))-.5);
	float line=smoothstep(.477,.50,max(inset.x,inset.y));
	vec3 tarmac=vec3(.029,.059,.068)*(.63+grit*.78-line*.39);
	vec3 color=mix(tarmac,vec3(.054,.109,.139),wet*.65);
	color+=vec3(.29,.44,.50)*lightning*(.27+grit)*(.55+wet);
	vec3 lights=vec3(.99,.52,.125)*shine(loc,r,vec3(-3.25,4.57,4.26),vec2(.63,3.9));
	lights+=vec3(.50,.88,.79)*shine(loc,r,vec3(.1,2.73,1.1),vec2(1.28,2.83));
	lights+=vec3(.98,.088,.032)*shine(loc,r,vec3(3.18,5.8,.84),vec2(.78,5.64));
	lights+=vec3(.28,.64,.75)*shine(loc,r,vec3(-5.98,7.54,.3),vec2(.93,3.2));
	color+=lights*(.18+.89*wet)*(.44+grit-line*.37)*(.65+.54*ripple);
	color+=ripple*vec3(.12,.213,.237)*(.19+wet);
	ALBEDO=color;
}
