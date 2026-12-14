extends RefCounted
## Hand-drawn miniatures on a 28-pixel grid. No emoji or platform fallback icons.
const C:={"o":"231d1b","r":"af201c","R":"ed4430","p":"691914","g":"c38942","G":"ffd171","y":"ffecab","e":"e5dabf","w":"fff4dc","d":"514947","m":"82776d","b":"325568","B":"528198","a":"62e9ff","s":"a4c5c4","t":"487854","h":"b3784c","n":"744124","k":"282633","u":"526071"}
var node:CanvasItem

func _init(host:CanvasItem)->void:node=host

func block(x:int,y:int,w:int,h:int,key:String)->void:
	node.draw_rect(Rect2(x,y,w,h),Color(C[key]))

func line(x:int,y:int,x2:int,y2:int,w:int,key:String)->void:
	node.draw_line(Vector2(x,y),Vector2(x2,y2),Color(C[key]),w)

func ring(x:float,y:float,r:float,key:String)->void:node.draw_circle(Vector2(x,y),r,Color(C[key]))

func draw(item:String,p:Vector2,width:float,angle:float=0.)->void:
	node.draw_set_transform(p,angle,Vector2.ONE*(width/28.))
	match item:
		"tool":
			block(-13,-8,21,10,"o")
			block(-14,-7,4,8,"b")
			block(-14,-6,3,2,"s")
			block(-10,-7,9,9,"B")
			block(-10,-6,8,5,"a")
			for j:int in 3:block(-9+3*j,-6,1,5,"w")
			block(-12,-1,12,2,"g")
			block(-2,-9,14,12,"o")
			block(-2,-8,13,8,"B")
			block(0,-6,12,8,"b")
			block(1,-5,6,5,"k")
			for j:int in 2:line(1+j*3,-1,3+j*3,-5,2,"G")
			block(9,-5,2,3,"s")
			block(3,2,6,8,"o")
			block(5,3,5,6,"d")
			block(6,10,6,2,"o")
			block(-13,-10,2,3,"G")
		"thermos":
			block(-6,-9,11,20,"o")
			block(-5,-10,9,22,"p")
			block(-6,-8,10,18,"r")
			block(-5,-8,6,17,"R")
			block(-4,-12,7,3,"g")
			block(-3,-13,5,2,"G")
			block(-4,-6,1,12,"e")
			for j:int in [-8,8]:
				block(-6,j,11,2,"g")
				block(-6,j,10,1,"G")
			block(4,-6,5,2,"R")
			block(7,-5,2,11,"r")
			block(4,5,5,2,"p")
			block(-3,0,6,2,"w")
			block(-1,-2,2,6,"e")
			block(-1,0,2,2,"G")
			block(-4,11,8,1,"g")
		"hot","noodles":
			var at:int=-3 if item=="hot" else -6
			block(-10,at+2,20,11,"p")
			block(-8,at+4,16,11,"o")
			block(-8,at+1,16,13,"r")
			block(-7,at+4,10,8,"R")
			block(-11,at+1,22,3,"e")
			block(-9,at-1,18,3,"g")
			block(-7,at+13,14,1,"y")
			block(-6,at+6,11,4,"G")
			block(-5,at+6,1,4,"p")
			block(-2,at+7,6,1,"p")
			if item=="hot":
				for j:int in 4: block(j*4-8,at-1+j%2,3,2,"y")
				for j:int in 2:
					line(2+3*j,at+1,6+4*j,-12,1,"e")
					block(-7+5*j,at-5,1,3,"e")
					block(-6+5*j,at-8,1,3,"w")
			else:
				block(-9,at-1,19,3,"R")
				block(-6,at-2,12,1,"G")
		"mop":
			block(-1,-13,3,18,"n")
			block(-1,-13,1,17,"G")
			block(-2,-13,4,4,"R")
			block(-4,2,8,3,"B")
			block(-4,4,8,2,"s")
			for i:int in 9:
				line((i-4)*.7,5,(i-4)*2,12-i%2,2,["m","e","s"][i%3])
				block((i-4)*2,12-i%2,2,1,"d")
		"tape":
			ring(0,1,11,"o")
			ring(0,-1,11,"m")
			ring(0,-1,10,"k")
			ring(0,-1,6,"e")
			ring(0,-1,4,"d")
			ring(0,0,3,"o")
			block(-12,0,4,12,"k")
			block(-11,2,1,9,"m")
			block(4,-8,3,1,"u")
		"money":
			block(-12,-7,25,16,"o")
			block(-12,-5,25,13,"h")
			block(-12,-8,24,13,"g")
			block(-12,-8,24,12,"y")
			block(-11,-7,22,10,"n")
			block(-10,-6,20,8,"g")
			ring(-2,-2,4,"y")
			block(-3,-5,2,6,"n")
			block(-5,-3,6,1,"n")
			block(5,-9,3,17,"r")
			block(6,-8,1,12,"R")
		"driver":
			block(-1,-13,2,14,"m")
			block(-1,-12,1,13,"s")
			block(-2,-13,4,2,"e")
			block(-3,-1,6,2,"b")
			block(-3,1,6,11,"r")
			block(-2,1,3,10,"R")
			block(-2,2,1,8,"G")
		"smoke":
			for i:int in 4:
				block(i*3-6,-10-i%2*2,2,10,"w")
				block(i*3-6,-10-i%2*2,2,4,"g")
			block(-8,-4,16,17,"p")
			block(-7,-5,13,16,"R")
			block(-7,-3,15,2,"e")
			block(-7,10,13,1,"G")
			ring(-1,4,4,"G")
			ring(-1,4,3,"r")
			block(-3,3,5,1,"y")
			block(-1,2,1,5,"y")
		"dumpling":
			block(-9,3,18,4,"b")
			block(-7,5,14,4,"s")
			block(-4,9,8,2,"b")
			block(-11,1,22,4,"B")
			block(-11,1,22,1,"e")
			for j:int in 5:
				var x:=4*j-8
				var y:=-2-(j%2)*4
				block(x-3,y,6,3,"e")
				block(x-2,y-2,4,2,"w")
				block(x-1,y-3,2,1,"y")
		"white","incense":
			for j:int in range(-1,2):
				line(j,11,j*4,-12,2,"R" if item=="incense" else "e")
				block(j*4-1,-13,2,2,"G" if item=="incense" else "m")
			block(-4,2,8,3,"G")
			block(-4,4,8,1,"g")
		_:
			block(-5,0,10,1,"m")
	node.draw_set_transform(Vector2.ZERO)
