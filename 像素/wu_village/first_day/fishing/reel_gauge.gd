extends Control

@export var tracking_color := Color("#78cdac")
@export var seeking_color := Color("#49897e")

@onready var lane: ColorRect = $Lane
@onready var band: ColorRect = $Lane/TargetBand
@onready var hook: Node2D = $Lane/Hook
@onready var progress_lane: ColorRect = $ProgressLane
@onready var fill: ColorRect = $ProgressLane/Fill
@onready var status: Label = $Status


func set_safe_padding(padding: Vector4) -> void:
	offset_right = -24.0 - padding.z
	offset_left = offset_right - 124.0
	var remaining := padding.y + padding.w
	offset_top = padding.y - anchor_top * remaining
	offset_bottom = padding.y - anchor_bottom * remaining


func display(values: Dictionary) -> void:
	var top := clampf(values.center + values.half_width, 0.0, 1.0)
	var bottom := clampf(values.center - values.half_width, 0.0, 1.0)
	var height := lane.size.y
	band.offset_top = (1.0 - top) * height
	band.offset_bottom = (1.0 - bottom) * height
	band.color = tracking_color if values.in_band else seeking_color
	hook.position = Vector2(lane.size.x * 0.5, (1.0 - float(values.hook)) * height)
	fill.offset_top = (1.0 - float(values.progress)) * progress_lane.size.y
	fill.offset_bottom = progress_lane.size.y
	var caption := "%s  %d%%" % ["收紧" if values.in_band else "跑线", floori(values.progress * 100.0)]
	if status.text != caption:
		status.text = caption
