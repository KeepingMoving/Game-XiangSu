shader_type canvas_item;
void vertex(){
	VERTEX.x+=2.*sin(49.*TIME+floor(VERTEX.y/3.));
}
void fragment(){
	vec4 ink=texture(TEXTURE,UV);
	vec2 nudge=vec2(TEXTURE_PIXEL_SIZE.x*1.45,0.);
	float ghost=texture(TEXTURE,UV+nudge).a;
	COLOR=vec4(mix(vec3(.01,.31,.36),vec3(.69,.05,.05),ink.a),max(.64*ghost,ink.a));
}
