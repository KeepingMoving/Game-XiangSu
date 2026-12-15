shader_type canvas_item;
render_mode unshaded;

// Printed blocks have dry flecks. Ink lines also follow a slightly uneven hand.
// The grain is stationary in paper coordinates, including during a page turn.
uniform float pressure = 0.;
varying vec2 paper;
void vertex(){
	paper = VERTEX;
	VERTEX.y += pressure * (sin(paper.x * .035 + paper.y * .07) + .42 * sin(paper.x * .113));
	VERTEX.x += pressure * .46 * sin(paper.x * .071 + paper.y * .13);
}
void fragment(){
	vec3 cell = fract(floor(paper.xyx) * vec3(.1031,.11369,.13787));
	cell += dot(cell,cell.zyx + 19.19);
	float grain = fract((cell.x + cell.y) * cell.z);
	float dry = pressure > .0 ? .045 : .095;
	COLOR.a *= 1. - dry * (grain + 3. * step(.97, grain));
}
