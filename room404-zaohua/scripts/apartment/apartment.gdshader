shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear;
uniform sampler2D wash_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D chip_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D board_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D iron_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D weave_map : repeat_enable, filter_linear_mipmap;
uniform float powered = 1.0;
uniform float morning = 0.0;
uniform float cozy = 1.0;
uniform float dusk = 0.0;
uniform bool reduced = false;
uniform float tv_live = 1.;
uniform float altar_live = .0;
uniform float curtain_open = 0.;
uniform int channel = 1;
uniform bool disturbed = false;
uniform bool advertisement = false;
uniform bool indoor = true;
// Keep this lookup local. Godot 4.7.2 retains the name of a global
// shader constant array at shutdown on the headless renderer.
float surface_roughness(int i){
	if(i<4)return vec4(.89,.74,.72,.81)[i];
	if(i<8)return vec4(.51,.68,.39,.43)[i-4];
	if(i<12)return vec4(.32,.75,.7,.74)[i-8];
	return .53;
}
varying vec3 ws;
varying flat float finish;
varying flat vec3 coat;
varying flat vec3 spec;
varying flat vec3 face;
varying flat vec3 axis_u;
varying flat vec3 axis_v;
varying vec3 box;
varying flat vec3 extent;
varying vec2 local;
varying flat float swatch;

void vertex(){
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(mat3(MODEL_MATRIX)*NORMAL);
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	box=VERTEX;
	vec3 a=abs(NORMAL);
	vec3 at=VERTEX*extent;
	if(a.y>.6){
		axis_u=normalize(MODEL_MATRIX[0].xyz);
		axis_v=normalize(MODEL_MATRIX[2].xyz);
		local=at.xz;
	}else{
		axis_u=normalize(a.z>.6 ? MODEL_MATRIX[0].xyz : MODEL_MATRIX[2].xyz);
		axis_v=normalize(MODEL_MATRIX[1].xyz);
		local=a.z>.6?at.xy:at.zy;
	}
	int code=int(INSTANCE_CUSTOM.a+.5);
	finish=float(code%16);
	int idx=clamp(code/16,0,15);
	swatch=float(idx);
	coat=INSTANCE_CUSTOM.rgb;
	float intensity=idx==12 ? 1.8 : (idx==15 ? 2. : (idx>=13 ? 2.2 : 1.07));
	spec=vec3(surface_roughness(idx),idx==7?.16:(idx==8?.33:.0),intensity);
}

float pixel(vec2 p){return texture(grain,(floor(p)+vec2(.5))/256.).r;}
float field(vec2 p){
	vec2 u=smoothstep(vec2(0.),vec2(1.),fract(p));
	return texture(grain,(floor(p)+u+vec2(.5))/256.).r;
}
float spot(vec2 uv,vec2 scl){vec2 q=uv/scl;return 1.-smoothstep(0.,1.,dot(q,q));}
float seam(vec2 uv,float tile){
	vec2 d=abs(fract((uv+4.)*tile)-.5);
	return max(d.x,d.y);
}
vec3 flower(vec2 p,vec3 c){
	vec2 q=fract(p)-.5;
	q=floor(q*22.)/22.;
	vec2 d=abs(q);
	bool petals=max(d.x,d.y)<.182 && min(d.x,d.y)<.091;
	bool heart=max(d.x,d.y)<.055;
	bool leaf=abs(q.x+q.y-.086)<.068 && abs(q.x-.156)<.091 && q.y<0.;
	if(petals)c=mix(c,vec3(.94,.64,.5),.85);
	if(heart)c=vec3(.95,.801,.47);
	if(leaf)c=vec3(.26,.39,.23);
	return c;
}

void fragment(){
	vec3 n=abs(face);
	vec2 uv=n.y>.6?ws.xz:(n.z>.6?ws.xy:ws.zy);
	int mat_id=int(finish+.5);
	int pigment=int(swatch+.5);
	float dust=pixel(uv*80.);
	vec3 c=coat*(.986+dust*.028);
	float ao=1.;
	float glow=0.;
	float rough=spec.x;
	float metal=spec.y;
	vec2 bump=vec2(0.);
	vec3 gap=(.5-abs(box))*extent;
	float edge=min(max(gap.x,gap.y),min(max(gap.y,gap.z),max(gap.x,gap.z)));
	float aa=clamp(fwidth(edge),.00065,.036);
	float rim=(1.-smoothstep(.0008,.0017+aa,edge))*min(1.,.0038/aa);
	float sheen=1.-max(dot(VIEW,NORMAL),0.);
	vec3 bounce=vec3(0.);
	bool screen=mat_id>=6 && mat_id<=9;
	if(mat_id==1){
		vec2 v=floor(uv*138.)/138.;
		float border=n.y>.6 ? min(4.-abs(ws.x),4.-abs(ws.z)) : min(min(4.-abs(uv.x),ws.y),3.6-ws.y);
		float seep=1.-smoothstep(0.,1.12,border);
		if(!indoor)seep*=.28;
		vec4 m=texture(wash_map,uv/2.73+face.xz*.233);
		float aged=.55*field(v*1.6)+.31*field(v*vec2(10.,1.95))+.14*field(v*19.);
		float damp=smoothstep(.46,.93,aged+seep*.16);
		float fissure=smoothstep(.722,.79,aged+m.a*.124+seep*.109);
		float lime=m.b*1.45+.25;
		c*=lime*(1.01-.105*damp-.052*seep);
		vec3 plaster=(pigment==1?vec3(.65,.571,.457):vec3(.436,.36,.293));
		c=mix(c,plaster*(.88+.13*dust),clamp(.122*m.a+.294*fissure,0.,.46));
		ao*=1.-seep*.275;
		if(n.y<.6){
			ao*=.78+.22*smoothstep(.04,.54,ws.y);
			if(indoor){
				float at_moulding=1.-smoothstep(.0,.163,abs(ws.y-1.2));
				c*=1.-.072*at_moulding;
				// Soft directional falloff where the conduits and large furnishings meet the wall.
				float shade=spot(ws.xy-vec2(.23,.78),vec2(1.68,1.13))*step(ws.z,-3.74);
				shade+=spot(ws.zy-vec2(2.57,1.16),vec2(1.21,1.34))*step(ws.x,-3.74);
				shade+=spot(ws.xy-vec2(3.33,1.21),vec2(1.11,1.58))*step(ws.z,-3.74);
				ao*=1.-.23*shade;
			}
		}
		rough=.96-.18*m.a;
		bump=(m.rg-.5)*.87;
		metal=0.;
	}else if(mat_id==2){
		vec4 m=texture(chip_map,uv);
		float grout=seam(uv,2.);
		float border=1.-smoothstep(.464,.499,grout);
		float crack=1.-smoothstep(.0006,.009+aa,abs(.484-grout));
		vec2 step_uv=uv+.0031;
		float side=step(seam(step_uv,2.),grout);
		c*=vec3(1.+.118*(m.a-.5),1.,1.-.141*(m.a-.5))*(.38+1.19*m.b)*(.95+.092*pixel(uv*2.));
		c*=.61+.39*border+.06*crack*side;
		bump=(m.rg-.5)*.68+vec2(.172*crack*(side-.5));
		rough=.39+.25*(1.-m.b)+.36*(1.-border);
		metal=.028;
		if(indoor)ao*=.49+.51*smoothstep(.0,.93,min(4.-abs(ws.x),4.-abs(ws.z)));
		// A diffuse reflection of the CRT pools in the polished aggregate.
		if(indoor && n.y>.7){
			bounce+=vec3(.077,.169,.257)*spot(ws.xz-vec2(.2,-2.45),vec2(1.,1.23))*tv_live*(.4+.6*m.b);
			bounce+=vec3(.27,.065,.023)*spot(ws.xz-vec2(2.96,-2.84),vec2(1.1,1.2))*altar_live;
		}
	}else if(mat_id==3){
		bool upright=extent.y>max(extent.x,extent.z)*1.22 && n.y<.55;
		// Continuous top grain even when a circular table is built out of slats.
		vec2 wood=n.y>.6?ws.xz:local+vec2(.41,.54);
		vec4 m=texture(board_map,(upright?wood.yx:wood)*vec2(.77,1.16)+vec2(.71,.26));
		float stain=smoothstep(.56,.71,field(uv*2.4));
		c*=vec3(.47,.405,.33)+vec3(.965,1.04,1.165)*m.b;
		c*=1.-.108*stain;
		c*=vec3(.956,.922,.897);
		c+=rim*vec3(.172,.126,.058);
		rough=clamp(.61-.28*m.a+.09*stain,.27,.76);
		metal=.012;
		bump=(upright?m.gr:m.rg)-.5;
	}else if(mat_id==4 || mat_id==14){
		vec4 m=texture(iron_map,local*1.43+vec2(.243,.813));
		float along=1.-smoothstep(.002,.046,edge);
		float chipped=smoothstep(.745,.821,m.a+along*.183);
		bool polished=pigment==8 || mat_id==14;
		vec3 rust=mix(vec3(.52,.247,.112),vec3(.266,.173,.14),m.a*.77);
		c*=.39+1.18*m.b;
		c=mix(c,rust,chipped*(polished?.25:.86));
		c+=vec3(.235,.215,.187)*rim*(1.-chipped*.6);
		metal=mix(polished?.66:.29,.076,chipped);
		rough=clamp((polished?.228:.396)+.112*m.a+.28*chipped-rim*.128,.16,.9);
		bump=(m.rg-.5)*.86;
		bounce+=vec3(.096,.109,.121)*pow(sheen,4.)*(1.-chipped);
	}else if(mat_id==5 || mat_id==12){
		vec4 m=texture(weave_map,local*2.3);
		// Fabrics move with the actor, sleeve, or piece of bedding.
		vec2 cloth=local;
		vec2 grid=fract(cloth*3.5);
		vec2 gingham=1.-smoothstep(vec2(.068),vec2(.081),abs(grid-.5));
		if(mat_id==12){
			c=flower(cloth*vec2(4.,4.)+vec2(.5*mod(floor(cloth.y*4.),2.),0.),c);
		}else{
			c*=1.-.12*(gingham.x+gingham.y);
			c*=.993-.08*step(.945,max(grid.x,grid.y));
		}
		c*=.58+.79*m.b;
		bump=(m.rg-.5)*.78;
		rough=.94;
		metal=0.;
		bounce+=c*.068*sheen*sheen;
	}else if(mat_id==15){
		float warmth=clamp(.41+.48*face.y,.0,1.);
		c*=mix(vec3(.901,.79,.759),vec3(1.02,.974,.922),warmth);
		rough=.78;
		metal=.0;
		bounce+=c*vec3(.128,.072,.061)*(.3+sheen)+vec3(.046,.023,.018)*rim;
	}else if(mat_id==6){
		float scan=mod(floor(uv.y*182.),2.);
		float snow=pixel(floor(uv*151.)+floor(TIME*18.));
		c=vec3(.396,.623,.77);
		if(channel==2)c=vec3(.486,.493,.673);
		if(channel==3)c=vec3(.263,.62,.537);
		if(channel==4){
			c=vec3(.23+snow*.37);
			if(disturbed && fract(TIME*1.18)<.18)c+=vec3(.35)*step(.78,fract(uv.y*12.));
		}
		if(advertisement)c=vec3(.78,.123,.056);
		c*=(.87+scan*.106+snow*.11)*(.047+powered*.953);
		c*=1.-.151*smoothstep(.0,.1,abs(fract(uv.y*.9-TIME*.29)-.4));
		glow=1.24*powered;
		rough=.224;
	}else if(screen){
		glow=spec.z*(mat_id==7?1.:powered);
		c*=mat_id==7?1.:.11+.89*powered;
	}else if(mat_id==10 || mat_id==13){
		// Old silvering under slightly cloudy glass. Moving specular horizon, flecks at the edge.
		vec4 m=texture(iron_map,uv*.89);
		vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
		float stripe=1.-smoothstep(.057,.2,abs(ray.y-.21*ray.x-.23));
		float weathered=mat_id==13 ? .0 : smoothstep(.79,.95,m.a+.28*(1.-smoothstep(.001,.074,edge)));
		c=mix(c*(.97+m.b*.22),vec3(.31,.235,.167),weathered);
		metal=.22;
		rough=.136+.56*weathered;
		bump=(m.rg-.5)*.224;
		bounce+=vec3(.18,.272,.34)*(.235+.4*stripe+.3*sheen)*(1.-weathered);
	}else{
		if(mat_id==11 || pigment==6){
			vec4 m=texture(iron_map,local*2.1);
			rough=.213+m.a*.167;
			metal=.025;
			c+=vec3(.129,.086,.058)*(rim+m.a*.058);
			bounce+=vec3(.115,.086,.066)*pow(sheen,3.);
		}else{
			c+=vec3(.081,.061,.055)*rim;
			rough=clamp(rough,.35,.96);
		}
	}
	if(!reduced){
		vec3 d=mat3(VIEW_MATRIX)*(bump.x*axis_u+bump.y*axis_v);
		NORMAL=normalize(NORMAL+d);
	}
	bounce+=c*mix(vec3(.087,.068,.058),vec3(.077,.135,.218),dusk);
	if(!screen && indoor){
		c*=mix(vec3(1.),vec3(1.,.958,.87),cozy);
		float opening=(1.-smoothstep(-4.,-1.02,ws.x))*(1.-smoothstep(.24,2.57,abs(ws.z+.4)));
		bounce+=c*vec3(.04,.119,.263)*opening*(1.-morning)*(.29+.71*curtain_open);
		bounce+=c*vec3(.077,.142,.206)*spot(ws.xz-vec2(.15,-3.58),vec2(1.98,1.35))*tv_live;
		if(morning>.0){
			float reach=max(0.,ws.x+3.84);
			vec2 q=vec2(ws.z+.4-.394*reach,ws.y+.564*reach-2.);
			float blur=.031+.037*reach;
			vec2 gate=vec2(1.)-smoothstep(vec2(.96,.61),vec2(1.1,.78)+blur,abs(q));
			float slit=smoothstep(.012,.036+blur,abs(fract(q.x/.27+.5)-.5)*.27);
			slit*=smoothstep(.017,.057+blur,abs(q.y-.29));
			bounce+=c*vec3(1.28,.862,.37)*gate.x*gate.y*(.34+.66*slit);
			if(ws.x< -3.83 && abs(ws.y-2.)<.7 && abs(ws.z+.4)<1.11)bounce+=vec3(.68,.39,.19);
		}
	}
	ALBEDO=c*ao;
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=c*glow+bounce*ao;
}
