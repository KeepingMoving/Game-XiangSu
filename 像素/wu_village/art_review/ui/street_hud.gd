extends Control

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const Run = preload("res://wu_village/session/village_run.gd")
const Touch = preload("res://wu_village/ui/touch_hud.gd")
const ICONS := {
	"CashIcon": &"cash", "ClockIcon": &"clock",
	"PaperIcon": &"paper", "CaneIcon": &"cane",
	"SausageIcon": &"sausage", "DrinkIcon": &"drink"
}
var _heat := -1
var _owes_money := false


func _ready() -> void:
	for node_name: String in ICONS:
		get_node("%" + node_name).texture = Icons.icon(ICONS[node_name])


func setup(mobile: bool) -> void:
	%Hints.visible = not mobile
	%ActionCap.visible = not mobile
	%PortraitFrame.visible = not mobile
	if mobile:
		layout_mobile(Vector4.ZERO)


func layout_mobile(padding: Vector4) -> void:
	%StatusRail.offset_left = 18 + padding.x
	%StatusRail.offset_right = 296 + padding.x
	%StatusRail.offset_top = 14 + padding.y
	%Ledger.offset_left = -16 - padding.z
	%Ledger.offset_right = -16 - padding.z
	%Ledger.offset_top = 14 + padding.y
	var map_top := Touch.STREET_UTILITY_CENTER_Y + Touch.UTILITY_RADIUS + 12.0 + padding.y
	%VillageMinimap.offset_left = -136 - padding.z
	%VillageMinimap.offset_right = -16 - padding.z
	%VillageMinimap.offset_top = map_top
	%VillageMinimap.offset_bottom = map_top + 120
	%PlaceTab.hide()
	%Inventory.offset_left = -486 - padding.z
	%Inventory.offset_right = -232 - padding.z
	%Inventory.offset_top = -76 - padding.w
	%Inventory.offset_bottom = -16 - padding.w
	%Toast.anchor_left = 0.5
	%Toast.anchor_right = 0.5
	%Toast.offset_left = -157
	%Toast.offset_right = 157
	%Toast.offset_top = -130 - padding.w
	%Toast.offset_bottom = -130 - padding.w
	%PromptDock.offset_top = -106 - padding.w
	%PromptDock.offset_bottom = -47 - padding.w


func set_action_key_visible(value: bool) -> void:
	%ActionCap.visible = value


func render_state(state: Run) -> void:
	if _heat != state.heat:
		_heat = state.heat
		%Attention.visible = _heat > 0
		%Stars.modulate = Color.WHITE if _heat > 0 else Color("#ffffffbb")
		for index in %Stars.get_child_count():
			%Stars.get_child(index).texture = Icons.icon(&"star" if index < _heat else &"star_empty")
	%PaperSlot.visible = state.paper == Run.Paper.IN_HAND
	%TicketSlot.visible = state.ticket
	%CaneSlot.visible = state.carrying_cane
	%SausageSlot.visible = state.has_sausage
	%DrinkSlot.visible = state.drink_seconds > 0
	if state.drink_seconds > 0:
		%DrinkCaption.text = "%d 秒" % ceili(state.drink_seconds)
	var owes_money := state.debt > 0
	%Debt.visible = owes_money
	if _owes_money != owes_money:
		_owes_money = owes_money
		%Debt.add_theme_color_override("font_color", Color("#923e31") if owes_money else Color("#32261f"))
