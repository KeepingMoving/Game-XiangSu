shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded;

// One small translucent surface. Keep the terrazzo visible through it and
// suggest the bulb and window without copying the viewport on mobile.
uniform float illumination:hint_range(0.0,1.0) = 1.0;

float ring(vec2 p,vec2 mid,vec2 radii) {
	return length((p-mid)/radii);
}

void fragment() {
	vec2 p=(floor(UV*vec2(84.,65.))+.5)/vec2(84.,65.);
	float level=ring(p,vec2(.48,.47),vec2(.398,.259));
	level=min(level,ring(p,vec2(.31,.58),vec2(.179,.219)));
	level=min(level,ring(p,vec2(.78,.42),vec2(.142,.174)));
	level=min(level,ring(p,vec2(.21,.16),vec2(.044,.052)));
	level=min(level,ring(p,vec2(.72,.79),vec2(.071,.037)));
	level=min(level,ring(p,vec2(.79,.85),vec2(.017,.022)));
	level+=.058*sin(39.*p.y+7.*p.x)+.041*sin(52.*p.x-17.*p.y);
	if(level>1.) discard;
	vec3 reflection=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	float shine=1.-smoothstep(.0,.065,abs(reflection.z-.235*reflection.x+.32+.016*sin(40.*p.y)));
	float edge=step(.932,level)*(.4+.6*smoothstep(.05,.78,p.y));
	float glint=step(.95,level)*step(.55,sin(56.*p.y-27.*p.x));
	float lamp=1.-smoothstep(.0,.13,length((p-vec2(.29,.74))*vec2(1.,1.6)));
	float sparkle=.14*shine+.17*edge+.41*glint+.34*lamp;
	vec3 base=mix(vec3(.027,.040,.039),vec3(.39,.51,.54),.15+.22*p.y);
	ALBEDO=(base+sparkle*vec3(.95,1.,1.04))*illumination;
	ALPHA=clamp(.47+sparkle,.42,.90);
}
