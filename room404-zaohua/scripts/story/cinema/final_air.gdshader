shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float density = .14;
uniform float seconds = .0;
uniform bool steam = false;

void fragment() {
	vec2 p = vec2(UV.x-.5, UV.y);
	float eddy = texture(wash_map,UV*vec2(.69,1.11)+vec2(.21,seconds*.37)).b;
	float shape;
	if(steam) {
		float h = 1.-p.y;
		float curl = .15*sin(6.*h-seconds*2.3) + .10*sin(11.*h-seconds*2.8);
		float r = abs(p.x - (curl + .7*(eddy-.45))*h);
		shape = (1.-smoothstep(.0,.26+.19*h,r))*p.y*smoothstep(.0,.13,h);
		shape *= smoothstep(.24,.63,eddy);
	} else {
		shape = 1.-smoothstep(.0,.08+.40*p.y,abs(p.x));
		shape *= (1.-smoothstep(.0,1.,p.y))*smoothstep(.0,.1,p.y);
		shape *= .94+.2*eddy;
	}
	ALBEDO = tint;
	ALPHA = shape*density;
}
