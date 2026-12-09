shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
varying vec2 ground;
void vertex() { ground = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment() {
	vec2 p = ground;
	float grain = texture(mineral, p*0.09).r;
	float furrow = smoothstep(0.35,0.85,sin(p.x*2.2+0.23*sin(p.y*0.14)));
	vec3 pasture = mix(vec3(0.30,0.33,0.17),vec3(0.44,0.45,0.25),grain);
	vec3 field = mix(vec3(0.33,0.27,0.17),vec3(0.48,0.43,0.26),furrow);
	float plot = smoothstep(0.05,0.13,fract((p.x+124.0)/22.0))*smoothstep(0.04,0.12,fract((p.y-18.0)/19.0));
	float till = smoothstep(22.0,42.0,abs(p.x))*plot*(0.65+0.16*sin(floor(p.y/19.0)*5.2));
	ALBEDO = mix(pasture,field,till)*(0.93+0.07*grain);
	ROUGHNESS = 0.98;
}
