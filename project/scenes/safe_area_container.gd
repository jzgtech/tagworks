extends MarginContainer

const BASE_MARGIN_LEFT: int   = 16
const BASE_MARGIN_TOP: int    = 16
const BASE_MARGIN_RIGHT: int  = 16
const BASE_MARGIN_BOTTOM: int = 16

func _ready() -> void:
	# Recalculate margins if the screen rotates or resizes
	get_tree().root.size_changed.connect(_update_safe_area)
	_update_safe_area()

func _update_safe_area() -> void:
	var margin_left: int   = BASE_MARGIN_LEFT
	var margin_top: int    = BASE_MARGIN_TOP
	var margin_right: int  = BASE_MARGIN_RIGHT
	var margin_bottom: int = BASE_MARGIN_BOTTOM

	if BreakpointManager.is_mobile():
		var safe_area: Rect2i = DisplayServer.get_display_safe_area()
		var window_pos: Vector2i = DisplayServer.window_get_position()
		var window_size: Vector2i = DisplayServer.window_get_size()
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size

		if safe_area.size != Vector2i.ZERO and window_size.x > 0 and window_size.y > 0:
			var scale_x: float = viewport_size.x / float(window_size.x)
			var scale_y: float = viewport_size.y / float(window_size.y)

			# Convert screen-space safe_area into window-local insets
			var inset_left: int   = maxi(0, safe_area.position.x - window_pos.x)
			var inset_top: int    = maxi(0, safe_area.position.y - window_pos.y)
			var inset_right: int  = maxi(0, (window_pos.x + window_size.x) - safe_area.end.x)
			var inset_bottom: int = maxi(0, (window_pos.y + window_size.y) - safe_area.end.y)

			margin_left   += int(inset_left * scale_x)
			margin_top    += int(inset_top * scale_y)
			margin_right  += int(inset_right * scale_x)
			margin_bottom += int(inset_bottom * scale_y)

	add_theme_constant_override("margin_left", margin_left)
	add_theme_constant_override("margin_top", margin_top)
	add_theme_constant_override("margin_right", margin_right)
	add_theme_constant_override("margin_bottom", margin_bottom)
