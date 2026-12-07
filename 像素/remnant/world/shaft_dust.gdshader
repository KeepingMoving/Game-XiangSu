shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 target = vec3(0.0,-3.0,0.0);
uniform vec4 dye : source_color;
uniform float spread = 1.0;
uniform float density = 0.08;

void vertex() {
	float t=UV.y;
	vec3 across=normalize(cross(normalize(target), normalize(INV_VIEW_MATRIX[2].xyz)));
	VERTEX=target*t+across*((UV.x-.5)*2.0*spread*(.14+1.05*t));
}

void fragment() {
	float line=UV.x*2.-1.;
	float edge=exp(-3.2*line*line)*(1.-smoothstep(.69,1.,abs(line)));
	float envelope=smoothstep(.0,.12,UV.y)*(1.-smoothstep(.52,1.,UV.y));
	ALBEDO=dye.rgb;
	ALPHA=edge*envelope*density;
}
