extends Control

var data: ReactiveWidget = null
var _value: float = 0.0
var _hovered: bool = false

var _value_field: ReactiveDynamicField = null

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	_value_field = data.properties.value["value"]
	_value_field.resolved.connect_self_changed(_on_value_resolved)
	_value = float(_value_field.resolved.value)
	
	for prop: String in ["min_value", "max_value", "bar_color", "warning_threshold", "warning_color", "no_data_color", "show_extremes", "extremes_color"]:
		var field: ReactiveDynamicField = data.properties.value[prop]
		field.resolved.connect_self_changed(func(_r: ReactiveVariant) -> void: queue_redraw())

	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(queue_redraw)

func _on_value_resolved(r: ReactiveVariant) -> void:
	_value = r.value if (r.value is float or r.value is int) else NAN
	queue_redraw()

func _on_mouse_entered() -> void:
	_hovered = true
	queue_redraw()

func _on_mouse_exited() -> void:
	_hovered = false
	queue_redraw()

func _draw() -> void:
	var min_value: float = data.properties.value["min_value"].resolved.value as float
	var max_value: float = data.properties.value["max_value"].resolved.value as float
	var bar_color: Color = data.properties.value["bar_color"].resolved.value
	var warning_threshold: float = data.properties.value["warning_threshold"].resolved.value
	var warning_color: Color = data.properties.value["warning_color"].resolved.value
	var no_data_color: Color = data.properties.value["no_data_color"].resolved.value
	var show_extremes: bool = data.properties.value["show_extremes"].resolved.value
	var extremes_color: Color = data.properties.value["extremes_color"].resolved.value

	var range_span: float = max(max_value - min_value, 0.0001)

	if is_nan(_value):
		draw_rect(Rect2(Vector2.ZERO, size), no_data_color)
	else:
		var clamped_v: float = clamp(_value, min_value, max_value)
		var normalized: float = (clamped_v - min_value) / range_span
		var bar_top_y: float = size.y * (1.0 - normalized)

		var color: Color = warning_color if _value >= warning_threshold else bar_color
		if _hovered:
			color = color.lightened(0.25)

		draw_rect(Rect2(Vector2(0.0, bar_top_y), Vector2(size.x, size.y - bar_top_y)), color)

	if show_extremes:
		var font: Font = ThemeDB.fallback_font
		var font_size: int = 12

		var max_text: String = "%.2f" % max_value
		draw_string(font, Vector2(size.x * 0.5, float(font_size)), max_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, extremes_color)

		var min_text: String = "%.2f" % min_value
		draw_string(font, Vector2(size.x * 0.5, size.y - 4.0), min_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, extremes_color)

func _exit_tree() -> void:
	# Clean up signal listener if the content node is freed
	if _value_field and _value_field.resolved.reactive_changed.is_connected(_on_value_resolved):
		_value_field.resolved.reactive_changed.disconnect(_on_value_resolved)

	for prop: String in ["min_value", "max_value", "bar_color", "warning_threshold", "warning_color", "no_data_color", "show_extremes", "extremes_color"]:
		var field: ReactiveDynamicField = data.properties.value[prop]
		if field.resolved.reactive_changed.is_connected(queue_redraw):
			field.resolved.reactive_changed.disconnect(queue_redraw)
