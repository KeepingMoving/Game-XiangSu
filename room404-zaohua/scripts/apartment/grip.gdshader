shader_type spatial;
render_mode unshaded;
uniform float ambient=1.;
uniform sampler2D iron_map:repeat_enable,filter_linear_mipmap;
uniform sampler2D board_map:repeat_enable,filter_linear_mipmap;
varying flat vec3 tint;
varying flat float finish;
varying vec3 obj;
varying vec3 cube;
void vertex(){
	tint=INSTANCE_CUSTOM.rgb;
	finish=INSTANCE_CUSTOM.a;
	obj=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	cube=VERTEX;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec2 uv=abs(n.y)>.7?obj.xz:(abs(n.z)>.6?obj.xy:obj.zy);
	vec4 steel=texture(iron_map,uv*2.9+vec2(.24,.17));
	vec4 wood=texture(board_map,uv.yx*3.+vec2(.52,.37));
	vec3 src=tint;
	float gloss=.04;
	if(finish>2.5 && finish<3.5){src*=.55+wood.b*.87;gloss=.14;}
	if(finish>3.5 && finish<4.5 || finish>9.5){
		src*=.61+steel.b*.742;
		gloss=finish>13.5?.84:.46;
	}
	vec3 delta=.5-abs(cube);
	float e=min(max(delta.x,delta.y),min(max(delta.y,delta.z),max(delta.x,delta.z)));
	float edge=1.-smoothstep(.001,.013+min(.05,fwidth(e)),e);
	vec3 key=normalize(vec3(-.51,.69,.53));
	vec3 warm=vec3(.87,.704,.55)*max(0.,dot(key,n));
	vec3 rim=vec3(.12,.218,.29)*max(dot(normalize(vec3(.75,.41,-.61)),n),.0);
	vec3 fill=vec3(.426,.441,.511)+n.y*.093;
	float reflected=pow(max(0.,dot(normalize(VIEW+key),n)),18.);
	vec3 color=(src*(fill+warm+rim)+gloss*(.32*reflected+edge*.156)+.026*edge);
	ALBEDO=color*mix(vec3(.32,.47,.626),vec3(1.),ambient);
	if(finish>6.5 && finish<9.5)ALBEDO=tint;
}
