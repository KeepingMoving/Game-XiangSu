shader_type spatial;
// Baked-scale casting pits, panel edges and stepped patina follow the actual block surfaces.
varying vec3 point_ws;
varying vec3 face_uv;
varying vec3 facing;
float hash3(vec3 v) {
	v=fract(v*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex() {
	point_ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face_uv=VERTEX;
	facing=abs(NORMAL);
}
void fragment() {
	vec2 plane=face_uv.xy;
	if (facing.y>.8) { plane=face_uv.xz; }
	else if (facing.x>.8) { plane=face_uv.zy; }
	vec2 border=.5-abs(plane);
	float groove=min(border.x/max(fwidth(plane.x),.001), border.y/max(fwidth(plane.y),.001));
	float rim=1.-smoothstep(.2,1.25,groove);
	float grit=hash3(floor(point_ws/.073));
	float patch=hash3(floor(point_ws/.31));
	float tiny=step(.80,grit)*step(.52,patch);
	vec3 color = COLOR.rgb*(.83+.12*patch+.10*grit);
	color=mix(color,color*vec3(.54,.74,.75),tiny*.31);
	ALBEDO=mix(color,color*1.10+vec3(.016,.014,.012),rim*.58);
	ROUGHNESS=.70+.23*grit;
	SPECULAR=.32;
}
