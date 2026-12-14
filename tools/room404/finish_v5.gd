extends SceneTree
## Run with Godot --headless --script <this file> -- <material directory>.
## Each seamless tile stores the local normal XY, the albedo modulation and a material mask.
## Authored at real scale, for example one terrazzo tile spans one metre.
const N:=512
var rng:=RandomNumberGenerator.new()
var base:=PackedFloat32Array()
var output:String
var height:=PackedFloat32Array()
var luminance:=PackedFloat32Array()
var mask:=PackedFloat32Array()

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1: quit(1);return
	output=args[0]
	if DirAccess.make_dir_recursive_absolute(output)!=OK: quit(1);return
	rng.seed=404050
	for a:PackedFloat32Array in [height,luminance,mask,base]:a.resize(N*N)
	for i:int in N*N: base[i]=rng.randf()
	for name_tag:String in ["lime","stone","timber","metal","cloth"]:
		for y:int in N:
			for x:int in N:
				var i:=y*N+x
				var u:=float(x)/N
				var v:=float(y)/N
				match name_tag:
					"lime": lime(x,y,i,u,v)
					"stone": stone(x,y,i,u,v)
					"timber": timber(x,y,i,u,v)
					"metal": metal(x,y,i,u,v)
					"cloth": cloth(x,y,i,u,v)
		if name_tag=="stone": aggregate()
		if name_tag=="metal": scratches()
		var image:=Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
		var power:float={"lime":.91,"stone":.41,"timber":.48,"metal":.52,"cloth":.68}[name_tag]
		for y:int in N:
			for x:int in N:
				var i:=y*N+x
				var dx:=height[y*N+((x-1)&511)]-height[y*N+((x+1)&511)]
				var dy:=height[((y-1)&511)*N+x]-height[((y+1)&511)*N+x]
				image.set_pixel(x,y,Color(.5+power*dx,.5+power*dy,luminance[i],mask[i]).clamp())
		var err:=image.save_png(output.path_join(name_tag+".png"))
		if err!=OK: quit(1);return
		print(name_tag," ",image.get_size())
	quit()

func noise(u:float,v:float,sx:int,sy:int,off:int=0)->float:
	u*=sx
	v*=sy
	var x:=floori(u)
	var y:=floori(v)
	var x0:=posmod(x,sx)
	var y0:=posmod(y,sy)
	var x1:=(x0+1)%sx
	var y1:=(y0+1)%sy
	var t:=smoothstep(0.,1.,u-x)
	var f:=smoothstep(0.,1.,v-y)
	var i:=y0*N+off
	var j:=y1*N+off
	return lerpf(lerpf(base[i+x0],base[i+x1],t),lerpf(base[j+x0],base[j+x1],t),f)

func lime(_x:int,_y:int,i:int,u:float,v:float)->void:
	var b:=noise(u,v,5,6)*.35+noise(u,v,13,13,13)*.24+noise(u,v,27,27,52)*.21+noise(u,v,47,47,140)*.12+.08*base[i]
	var flake:=smoothstep(.676,.713,b)
	var border:=smoothstep(.636,.686,b)*(1.-smoothstep(.681,.715,b))
	var run:=noise(u,v,67,4,100)*.33+noise(u,v,7,3,31)*.67
	var drip:=smoothstep(.58,.98,run)
	height[i]=.54+.068*base[i]+.113*b-.257*flake+.164*border
	luminance[i]=.603+.11*(base[i]-.5)-.163*drip-.17*flake+.083*border-.181*(b-.4)
	mask[i]=clampf(flake*.74+drip*.23+border*.18,0.,1.)

func stone(_x:int,_y:int,i:int,u:float,v:float)->void:
	var tone:=noise(u,v,28,28,43)*.45+base[i]*.55
	height[i]=.4+tone*.086
	luminance[i]=.408+tone*.212
	mask[i]=.18+base[i]*.16

func aggregate()->void:
	# Staggered crushed stone, with chips pointing in independent directions.
	for j:int in 4750:
		var px:=rng.randi_range(0,511)
		var py:=rng.randi_range(0,511)
		var angle:=rng.randf_range(-PI,PI)
		var w:=1.+pow(rng.randf(),1.65)*6.
		var h:=w*rng.randf_range(.35,1.14)
		var l:float=[.18,.27,.71,.77,.488,.63,.9,.43,.53][rng.randi_range(0,8)]
		var hue:=rng.randf()
		var c:=cos(angle)
		var d:=sin(angle)
		for y:int in range(-9,10):
			for x:int in range(-9,10):
				var xx:float=(x*c+y*d)/w
				var yy:float=(x*d-y*c)/h
				var e:=maxf(maxf(absf(xx)-.06*yy,absf(yy)),.77*absf(xx+yy))
				if e>1.04:continue
				var i:=((py+y)&511)*N+((px+x)&511)
				var blend:=1.-smoothstep(.66,1.03,e)
				height[i]=lerpf(height[i],.548-(1.-blend)*.17,blend)
				luminance[i]=lerpf(luminance[i],l+base[i]*.06,blend)
				mask[i]=lerpf(mask[i],hue,blend)

func timber(_x:int,_y:int,i:int,u:float,v:float)->void:
	var knot:=Vector2((u-.51)*2.4,(v-.37)*5.)
	var r:=knot.length()
	var shift:=sin(u*TAU*2.+2.*sin(v*TAU))*.009
	shift+=noise(u,v,4,7,103)*.043+.081*knot.y*(1.-smoothstep(0.,.79,r))
	var lane:=v+shift
	var band:=noise(u,lane,3,79,19)*.47+noise(u,lane,9,143,28)*.3+noise(u,lane,5,28,39)*.23
	var pores:=noise(u,lane,39,190)*.76+base[i]*.24
	var seasonal:=smoothstep(.65,.95,.5+.5*sin(lane*TAU*31.+3.*band))
	var burl:=smoothstep(.19,.015,r)
	height[i]=.42+band*.1+pores*.085-.094*seasonal-.09*burl
	luminance[i]=.33+.36*band+.085*pores-.073*seasonal-.212*burl+.093*sin(r*131.)*(1.-smoothstep(.1,.29,r))
	mask[i]=pores*.66+.34*seasonal

func metal(_x:int,_y:int,i:int,u:float,v:float)->void:
	var rust:=noise(u,v,7,7,28)*.35+noise(u,v,17,17,33)*.33+noise(u,v,53,53,19)*.21+base[i]*.11
	var rough:=smoothstep(.645,.786,rust)
	var streak:=noise(u,v,5,249)
	height[i]=.454+.044*base[i]+.031*streak-.217*rough
	luminance[i]=.478+.057*base[i]+.046*streak-.142*rough
	mask[i]=rust

func scratches()->void:
	for j:int in 130:
		var a:=rng.randf()*TAU
		var dx:=cos(a)
		var dy:=sin(a)
		var x:=rng.randf()*512.
		var y:=rng.randf()*512.
		var steps:=rng.randi_range(3,68)
		for k:int in steps:
			var i:=(int(y)&511)*512+(int(x)&511)
			height[i]-=.108
			luminance[i]+=.04+.125*sin(PI*k/steps)
			mask[i]=.153
			x+=dx
			y+=dy

func cloth(x:int,y:int,i:int,u:float,v:float)->void:
	var weave:=sin(128.*u*TAU)*cos(128.*v*TAU)
	var thread:=.5+.5*sin(v*TAU*64.) if x%8<4 else .5+.5*cos(u*TAU*64.)
	var hem:=1. if x%128<6 or y%128<6 else 0.
	height[i]=.421+.049*weave+thread*.086+hem*.051
	luminance[i]=.457+thread*.069+base[i]*.09+.049*weave
	mask[i]=.6*thread+hem*.28
