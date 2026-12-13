shader_type spatial;
render_mode unshaded;

// The foreground is rendered in a separate viewport. A warm key plus a cool
// reflection keep the bevels readable without generating per-light variants.
uniform vec4 paint : source_color = vec4(1.0);
uniform vec4 light_strip : source_color = vec4(0.26,0.8,1.0,1.0);
uniform float metal = 0.0;
uniform float self_light = 0.0;
uniform float ambient = 1.0;
uniform float pulse = 0.0;
uniform bool pieces = false;

void fragment() {
	vec3 n = normalize(NORMAL);
	float up = max(n.y, 0.);
	float rim = max(dot(n, normalize(vec3(-.7,.74,.4))), 0.);
	vec3 base = pieces ? COLOR.rgb : paint.rgb;
	vec3 bounce = vec3(.55,.60,.71) + rim*vec3(.51,.41,.27) + up*vec3(.30,.26,.19);
	vec3 lit = base * bounce * ambient;
	if (!pieces) {
		float band = smoothstep(.19,.49,abs(n.x)) * max(0.,1.-abs(VERTEX.z+1.36)*5.1);
		float glint = pow(max(dot(n,normalize(vec3(-.37,.94,-.12))),0.),9.0);
		lit += metal*vec3(.49,.47,.36)*glint*ambient;
		lit += light_strip.rgb * band * (.25+pulse*.38);
		lit = mix(lit,light_strip.rgb*vec3(1.35,1.22,1.15),self_light);
	}
	ALBEDO = lit;
}
