extends Control

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const Run = preload("res://wu_village/session/village_run.gd")
const ICONS := {
	"CashIcon": &"cash", "ClockIcon": &"clock", "GoalIcon": &"goal", "ReceiptIcon": &"receipt",
	"PaperIcon": &"paper", "TicketIcon": &"ticket", "CaneIcon": &"cane",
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
	%IdentityName.visible = not mobile
	if mobile:
		layout_mobile(Vector4.ZERO)


func layout_mobile(padding: Vector4) -> void:
	%TaskCard.offset_left = 16 + padding.x
	%TaskCard.offset_right = 284 + padding.x
	%TaskCard.offset_top = 12 + padding.y
	%AttentionCard.offset_top = 12 + padding.y
	%Ledger.offset_left = -269 - padding.z
	%Ledger.offset_right = -16 - padding.z
	%Ledger.offset_top = 10 + padding.y
	%StreetMap.offset_left = -110 - padding.z
	%StreetMap.offset_right = -16 - padding.z
	%StreetMap.offset_top = 135 + padding.y
	%StreetMap.offset_bottom = 229 + padding.y
	%PlaceTab.hide()
	%Inventory.offset_left = -486 - padding.z
	%Inventory.offset_right = -232 - padding.z
	%Inventory.offset_top = -76 - padding.w
	%Inventory.offset_bottom = -16 - padding.w
	%Toast.anchor_left = 0.5
	%Toast.anchor_right = 0.5
	%Toast.offset_left = -157
	%Toast.offset_right = 157
	%Toast.offset_top = -198 - padding.w
	%PromptDock.offset_top = -106 - padding.w
	%PromptDock.offset_bottom = -47 - padding.w


func render_state(state: Run) -> void:
	if _heat != state.heat:
		_heat = state.heat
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
	if _owes_money != owes_money:
		_owes_money = owes_money
		%Debt.add_theme_color_override("font_color", Color("#923e31") if owes_money else Color("#32261f"))
