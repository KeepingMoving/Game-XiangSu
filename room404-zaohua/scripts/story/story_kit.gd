extends RefCounted
## One tool per story lease. The original lease still uses its permanent first slot.
const CAPACITY:=4

static func prepare(s:Dictionary,carry:Dictionary)->void:
	# A fresh state inherits the original belt template. Only real carry may own it.
	if not carry.has("slots"):
		s.slots[0]=""
		s.f["tool_found"]=false
		s.f["tool_uses"]=0
	elif not s.f.has("tool_found") and not s.f.has("tool_uses"):
		restore(s)
	s.hand=s.slots[s.selected]

static func restore(s:Variant)->bool:
	# Old leases always had the tool. Opened bricks are the only recorded uses.
	if not s is Dictionary or not s.get("f") is Dictionary or not s.get("opened") is Array:return false
	if not s.get("slots") is Array or s.slots.size()!=4:return false
	if not s.slots[0] is String or s.slots[0]!="tool":return false
	if s.f.has("tool_found") or s.f.has("tool_uses"):return false
	s.f["tool_found"]=true
	s.f["tool_uses"]=CAPACITY-s.opened.size()
	return true

static func discover(s:Dictionary)->bool:
	if s.f.get("tool_found")!=false or s.slots[0]!="":return false
	s.f.tool_found=true
	s.f.tool_uses=CAPACITY
	s.slots[0]="tool"
	s.selected=0
	s.hand="tool"
	return true

static func available(s:Dictionary)->bool:
	return s.slots[0]=="tool" and s.f.get("tool_found")==true and s.f.get("tool_uses",0)>0

static func spend(s:Dictionary)->bool:
	# The caller has already validated the target or contract action.
	if not available(s):return false
	s.f.tool_uses-=1
	return true

static func valid(s:Dictionary)->bool:
	if not s.slots[0] is String:return false
	if not s.f.get("tool_found") is bool or not s.f.get("tool_uses") is int:return false
	if not s.f.tool_found:return s.slots[0]=="" and s.f.tool_uses==0 and s.opened.is_empty()
	return s.slots[0]=="tool" and s.f.tool_uses>=0 and s.f.tool_uses<=CAPACITY-s.opened.size()
