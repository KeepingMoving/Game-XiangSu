extends Node3D
## 每处小事只写自己的物件和回访。角色、输入、跟踪、接待和离场由旅行团及原场负责。
const M=preload("../../scenery/shapes.gd")
const Props=preload("../stories/story_props.gd")
var site
var actors: Dictionary
var host
var diary
var state: Dictionary

func setup(stage,people: Dictionary,page: Dictionary) -> void:
	site=stage
	actors=people
	host=site.host
	diary=host.diary
	state=page
	build()

func build() -> void:
	pass

func offer(key: String,label: String,p: Vector3,hint: String,radius:=0.36,rank:=-0.02) -> void:
	site.offer(self,key,label,p,radius,hint,rank)

func close(at: Vector3,meters:=22.0) -> bool:
	return site.close(at,meters)

func say(text: String,cue:="click") -> void:
	site.say(text,cue)

func save() -> void:
	if diary.save()!=OK: say("这件事还没记住，暂停后再存一次。","paper")

func answer(_id: String,_choice: int) -> void:
	pass

func action(_id: String) -> String:
	return "idle"

func busy(_id: String) -> bool:
	return false

func rolling(_id: String) -> bool:
	return false

func shift(_morning: bool) -> void:
	pass
