@tool
extends RefCounted

const GRAIN := preload("res://wu_village/art_review/materials/mineral_grain.png")


static func weather(material: BaseMaterial3D, tiles_per_metre: float) -> void:
	material.albedo_texture = GRAIN
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * tiles_per_metre
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
