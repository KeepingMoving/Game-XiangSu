shader_type canvas_item;
render_mode unshaded;

// Worn enamel in raking hallway light. A single rectangle behind the live lens.
uniform vec2 extent = vec2(1920.,1080.);
float hash(vec2 p) {
	vec3 n = fract(p.xyx * vec3(.1031,.103,.0973));
	n += dot(n,n.yzx+33.33);
	return fract((n.x+n.y)*n.z);
}
float soft(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec2 p=UV*extent;
	float grain=hash(floor(p*.87));
	float coat=soft(p*.0027)*.51+soft(p*.012)*.29+soft(p*.045)*.13+soft(p*.117)*.07;
	float sun=1.-smoothstep(.0,.69,length((UV-vec2(.49,.25))*vec2(1.34,1.)));
	float wear=smoothstep(.68,.86,coat+.12*(grain-.5));
	vec3 wall=mix(vec3(.022,.036,.036),vec3(.125,.201,.193),sun*.9);
	wall+=vec3(.098,.125,.100)*(coat-.41)+.021*(grain-.5);
	wall=mix(wall,wall*.55+vec3(.21,.06,.018),wear*.47);
	wall*=1.-.41*smoothstep(.52,.98,length((UV-.42)*vec2(1.,1.4)));
	COLOR=vec4(wall,1.);
}
