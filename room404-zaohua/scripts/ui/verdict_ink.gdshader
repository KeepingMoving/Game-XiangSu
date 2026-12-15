shader_type canvas_item;
render_mode unshaded;

uniform float spread:hint_range(0.,1.)=0.;
float hash(vec2 p){
	vec3 n=fract(p.xyx*vec3(.1031,.103,.0973));
	n+=dot(n,n.yzx+33.33);
	return fract((n.x+n.y)*n.z);
}
float blot(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float paper=hash(floor(UV*vec2(480.,110.)));
	vec2 p=(UV-vec2(.69,.69))*vec2(1.55,2.94);
	float fibre=blot(UV*vec2(6.,9.))*.25+blot(UV*vec2(43.,26.))*.14+.082*paper;
	float d=length(p)+fibre;
	float stain=1.-smoothstep(.22+spread*.57,.35+spread*.91,d);
	float bleed=1.-smoothstep(.08,.38,abs(d-spread*.87));
	float rim=(1.-smoothstep(.0,.10,abs(UV.y-.74+.045*fibre)))*(1.-smoothstep(.64,.94,abs(UV.x-.5)*2.));
	float fade=smoothstep(0.,.16,UV.x)*(1.-smoothstep(.88,1.,UV.x))*smoothstep(.0,.22,UV.y)*(1.-smoothstep(.7,1.,UV.y));
	COLOR=vec4(.52,.041,.024,fade*spread*(.62*stain+.17*bleed+.22*rim));
}
