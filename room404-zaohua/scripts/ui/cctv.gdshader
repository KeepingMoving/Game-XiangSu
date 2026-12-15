shader_type canvas_item;
render_mode unshaded;

// The bound texture is the unmodified last frame. Crop in source pixels so
// the photographed room keeps its proportions when the player resizes.
uniform vec2 crop_start = vec2(.25,0.);
uniform vec2 crop_span = vec2(.50,1.);
uniform float interference:hint_range(0.,1.) = 0.;
uniform vec4 shadow_tint:source_color=vec4(.164706,.031373,.031373,1.);
uniform bool daylight=false;

float random(vec2 cell){
	vec3 p=fract(cell.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
varying vec4 tint;
void vertex(){ tint=COLOR; }
void fragment(){
	float frame=floor(TIME*23.);
	float row=random(vec2(floor(FRAGCOORD.y*.24),frame));
	float noise=random(floor(FRAGCOORD.xy)+frame*13.);
	float y=UV.y;
	float splice=1.-smoothstep(.003,.022,abs(y-.136));
	float tear=(row-.5)*(.0008+splice*.016+interference*.034);
	vec2 uv=crop_start+vec2(UV.x+tear,y)*crop_span;
	vec3 rgb=texture(TEXTURE,clamp(uv,vec2(.0),vec2(1.))).rgb;
	float lum=dot(rgb,vec3(.23,.68,.09));
	float emulsion=smoothstep(.025,.92,lum);
	vec3 shadows=daylight?vec3(.112,.103,.082):shadow_tint.rgb;
	vec3 highlights=daylight?vec3(.953,.93,.862):vec3(.98,.903,.875);
	vec3 color=mix(shadows*.5,highlights,emulsion);
	color+=shadows*(1.-emulsion)*(.38+.48*emulsion);
	color*=1.-.34*smoothstep(.24,.69,length(UV-.5));
	float scan=.5+.5*sin(FRAGCOORD.y*2.094395);
	color*=.965+.048*scan+.012*row;
	color+=(noise-.5)*.048+splice*(noise-.64)*.13;
	color=mix(color,vec3(noise)*.73,interference*(.46+.44*row));
	COLOR=vec4(clamp(color,vec3(.0),vec3(1.)),1.)*tint;
}
