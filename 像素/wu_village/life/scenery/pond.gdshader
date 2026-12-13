shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D terrain : filter_linear, repeat_disable;
uniform float clock;
uniform vec3 shade : source_color = vec3(.09,.43,.47);
uniform vec3 reflection : source_color = vec3(1.0,.8,.49);
varying vec3 pos;

float cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.122,.317,.22));
	a += dot(a, a.yzx + 11.17);
	return fract((a.x+a.y)*a.z);
}

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec3 grid = texture(terrain,pos.xz/256.+.5).rgb;
	float deep = smoothstep(.46,.85,grid.b-grid.r*.94);
	if (deep <= .01) discard;
	vec2 p = floor(pos.xz*vec2(9.,16.))/vec2(9.,16.);
	vec2 a = floor(p*vec2(1.1,8.)+vec2(clock*.87,cos(clock*.31)));
	float v = cell(a);
	float sparkle = step(.939,v) * (.5+.5*sin(clock*2.6+v*134.+p.x*.45));
	float sky = smoothstep(0.,1.,1.-abs(VIEW.y));
	vec3 water = mix(shade, reflection, .19*sky+sparkle*.76);
	ALBEDO = water;
	ALPHA = (.28+.3*sky+sparkle*.30)*deep;
}
