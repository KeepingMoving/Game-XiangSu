extends RefCounted

const SHEET = preload("res://wu_village/art_review/ui/street_icons.png")
const NAMES: Array[StringName] = [
	&"star", &"star_empty", &"cash", &"clock", &"goal", &"receipt", &"paper", &"ticket",
	&"cane", &"sausage", &"drink", &"interact", &"jump", &"sprint", &"guide", &"pause",
	&"director", &"shop", &"station", &"tree", &"dog", &"arrow", &"water", &"check", &"hall"
]
static var _textures: Dictionary[StringName, AtlasTexture] = {}


static func icon(id: StringName) -> AtlasTexture:
	if not _textures.has(id):
		var index := NAMES.find(id)
		assert(index >= 0, "Missing street icon: " + str(id))
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = Rect2((index % 8) * 20, floori(index / 8.0) * 20, 20, 20)
		texture.filter_clip = true
		_textures[id] = texture
	return _textures[id]
