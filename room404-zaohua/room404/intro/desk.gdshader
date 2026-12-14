shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
varying flat vec4 paint;
varying vec3 p;
varying vec3 unit;

float rand_at(vec2 x) {
	vec3 a = fract(x.xyx * vec3(.1031,.103,.0973));
	a += dot(a, a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise_at(vec2 uv) {
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(uv));
	vec2 i = floor(uv);
	return mix(mix(rand_at(i),rand_at(i+vec2(1.,0.)),f.x),
		mix(rand_at(i+vec2(0.,1.)),rand_at(i+1.),f.x),f.y);
}
void vertex() {
	paint = INSTANCE_CUSTOM;
	p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	unit = VERTEX;
}
void fragment() {
	float grain = rand_at(floor(p.xz*1550.0));
	vec3 c = paint.rgb;
	float r = .8;
	float m = 0.;
	if (paint.a > 3.5) {
		r = .32 + grain*.17;
		m = .48;
		c *= .87+.16*grain;
	} else if (paint.a>2.5) {
		float k = noise_at(p.xz*vec2(5.,26.));
		float fibers = noise_at(vec2(p.x*12.,p.z*458.+k*6.));
		c *= vec3(.72,.65,.56)+(.30*k+.29*fibers+.083*grain);
		r = .57;
	} else if (paint.a>0.5) {
		vec2 fold = abs(unit.xz);
		float d = smoothstep(.38,.53,max(fold.x,fold.y));
		float line = smoothstep(0.,.009,abs(unit.z));
		c *= vec3(.976,.966,.94)+.075*grain-.18*d*noise_at(p.xz*130.)-.089*(1.-line);
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
}
