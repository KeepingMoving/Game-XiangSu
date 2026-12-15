shader_type canvas_item;
render_mode unshaded;

uniform sampler2D hinge : source_color, filter_linear, repeat_disable;
uniform vec2 span = vec2(1920.,1080.);
uniform float seconds = 0.;

float glow(vec2 p) {
	return exp(-dot(p,p));
}

// Upper half of the atlas is the underpaint, lower half the actual loose 4.
// The corner casting a shadow and the digit both pivot about the same screw.
vec3 swing(vec2 p, float t) {
	vec2 local = p - vec2(168.,-64.);
	float angle = .129*sin(15.7*t)*exp(-4.55*t);
	float c = cos(angle);
	float s = sin(angle);
	mat2 swivel = mat2(vec2(c,-s),vec2(s,c));
	vec2 origin = vec2(128.,60.);
	vec2 size = vec2(256.,576.);
	vec2 plate = origin + swivel*local;
	vec2 shift = swivel*vec2(2.,5.);
	vec3 base = texture(hinge,(origin+local)/size).rgb;
	vec2 sample_at = clamp(plate,vec2(1.),vec2(255.,287.));
	vec4 tag = texture(hinge,(sample_at+vec2(0.,288.))/size);
	vec2 edge = abs(plate-shift-vec2(126.4,154.))-vec2(81.,108.);
	float shadow = smoothstep(-2.,6.,max(edge.x,edge.y));
	return mix(base*(.22+.78*shadow),tag.rgb,tag.a);
}

void fragment() {
	vec2 p = (UV-.5)*span;
	vec2 uv = clamp(p/vec2(1920,1080)+.5,vec2(.001),vec2(.999));
	vec3 enamel = texture(TEXTURE,uv).rgb;
	if (seconds>.24 && abs(p.x-168.)<126. && abs(p.y-20.)<142.) {
		enamel = swing(p,seconds-.24);
	}
	float pilot = smoothstep(.02,.14,seconds);
	float charge = .47*smoothstep(.16,.25,seconds)-.26*smoothstep(.25,.33,seconds);
	charge += .79*smoothstep(.32,.55,seconds);
	vec2 pin = p-vec2(48.,-110.);
	vec2 bulb = p+vec2(0.,279.);
	vec3 ruby = vec3(.96,.132,.048)*glow(pin/16.)+vec3(.44,.33,.16)*glow(pin/5.);
	ruby += vec3(.23,.023,.003)*glow(pin/47.);
	// Fluorescent glass spreads the first strike across the green lacquer.
	float cone = glow((bulb-vec2(0.,208.))/vec2(373.,378.))*smoothstep(-44.,8.,bulb.y);
	float spill = glow(bulb/vec2(103.,16.))+.33*glow(bulb/vec2(169.,60.));
	float reflection = glow(vec2((p.x+p.y*.32+381.-seconds*632.)/72.,p.y/176.));
	reflection *= 1.-smoothstep(330.,359.,abs(p.x));
	vec3 bounce = vec3(1.13,.78,.44)*enamel*cone;
	bounce += vec3(1.,.78,.53)*spill;
	bounce += vec3(.18,.153,.105)*reflection*(.41+enamel);
	vec3 lit = enamel+pilot*ruby+charge*bounce;
	// Roll off the lamp core without losing the grain in the ivory ink.
	vec3 highlight = max(lit-.74,vec3(0.));
	COLOR.rgb = min(lit,vec3(.74))+.26*(1.-exp(-highlight/.26));
}
