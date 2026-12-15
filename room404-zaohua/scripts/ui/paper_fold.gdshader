shader_type canvas_item;
render_mode unshaded;

// A thin strip beside the moving paper edge. The right corner curls farther
// than the left. No viewport, screen readback or live material after the turn.
void fragment(){
	float x = UV.x;
	float bow = 4. * x * (1. - x);
	float top = .335 - .225 * x - .075 * bow;
	float edge = .613 + .11 * x + .065 * bow;
	float t = (UV.y - top) / (edge - top);
	float shadow = (1. - smoothstep(edge, 1., UV.y)) * .53;
	float band = smoothstep(-.055, .01, t) * (1. - smoothstep(.983, 1., t));
	vec3 shade = vec3(.27, .14, .064);
	vec3 face = mix(vec3(.67, .48, .29), vec3(.99, .9, .71), smoothstep(.0, .38, t));
	face += .096 * (1. - smoothstep(.0, .18, abs(t - .43)));
	face *= 1. - .175 * smoothstep(.43, 1., t);
	face *= 1. - .09 * (1. - smoothstep(.0, .017, abs(x - .506)));
	face *= 1. - .105 * (1. - smoothstep(.0, .017, abs(t - .826)));
	float cast = smoothstep(-.28, .0, t) * shadow;
	COLOR = vec4(mix(shade, face, band), max(cast, band) * COLOR.a);
}
