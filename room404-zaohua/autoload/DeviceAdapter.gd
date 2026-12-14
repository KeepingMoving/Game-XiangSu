extends Node

signal device_changed(mobile: bool)
var is_mobile: bool = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var _cached_size: Vector2 = Vector2.ZERO
var _insets: Vector4 = Vector4.ZERO

func _ready() -> void:
	get_viewport().size_changed.connect(_invalidate)

func _invalidate() -> void:
	_cached_size = Vector2.ZERO

func select(enabled: bool) -> void:
	if is_mobile != enabled:
		is_mobile = enabled
		device_changed.emit(enabled)

func deadline(seconds: float = 10.0) -> float:
	return seconds*1.2 if is_mobile else seconds

func reading(panel: String, overlay: String) -> float:
	return 0.25 if is_mobile and (panel == "peek" or overlay in ["book","honors","jobs"]) else 1.0

func fragments(contract: bool) -> int:
	if contract:
		return 120 if is_mobile else 240
	return 25 if is_mobile else 50

func safe_margins() -> Vector4:
	if not is_mobile or DisplayServer.get_name()=="headless":
		return Vector4.ZERO
	var size: Vector2 = get_viewport().get_visible_rect().size
	if size == _cached_size: return _insets
	_cached_size = size
	_insets = Vector4.ZERO
	if OS.has_feature("web"):
		# Measure the CSS safe area once per viewport change, in canvas units.
		var raw: Variant = JavaScriptBridge.eval("""
		(() => {
		  const box = document.createElement('div');
		  box.style.cssText = 'position:fixed;visibility:hidden;pointer-events:none;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
		  document.body.appendChild(box);
		  const p = getComputedStyle(box);
		  const result = [p.paddingLeft,p.paddingTop,p.paddingRight,p.paddingBottom].map(v=>(parseFloat(v)||0)/Math.max(1,innerHeight));
		  box.remove();
		  return JSON.stringify(result);
		})()
		""")
		if raw is String:
			var values: Array = JSON.parse_string(raw)
			_insets = Vector4(values[0],values[1],values[2],values[3])*size.y
	elif OS.has_feature("mobile"):
		# Desktop simulation uses the window, not a monitor's virtual-desktop origin.
		var area: Rect2i = DisplayServer.get_display_safe_area()
		var screen: Vector2i = DisplayServer.screen_get_size()
		if area.has_area() and screen.x>=screen.y:
			_insets = Vector4(maxi(0,area.position.x),maxi(0,area.position.y),maxi(0,screen.x-area.end.x),maxi(0,screen.y-area.end.y)) * size.y / maxf(1,screen.y)
	return _insets
