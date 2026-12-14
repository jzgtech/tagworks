extends Label

var data: ReactiveWidget = null
var _text_field: ReactiveDynamicField = null
var _horizontal_alignment_field: ReactiveDynamicField = null
var _vertical_alignment_field: ReactiveDynamicField = null

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	_text_field = data.properties.value["text"]
	_text_field.resolved.connect_self_changed(_on_label_resolved)
	text = str(_text_field.resolved.value)
	
	_horizontal_alignment_field = data.properties.value["horizontal_alignment"]
	_horizontal_alignment_field.resolved.connect_self_changed(_on_horizontal_alignment_resolved)
	horizontal_alignment = _horizontal_alignment_field.resolved.value
	
	_vertical_alignment_field = data.properties.value["vertical_alignment"]
	_vertical_alignment_field.resolved.connect_self_changed(_on_vertical_alignment_resolved)
	vertical_alignment = _vertical_alignment_field.resolved.value

func _exit_tree() -> void:
	# Clean up signal listener if the content nodse is freed
	if _text_field and _text_field.resolved.reactive_changed.is_connected(_on_label_resolved):
		_text_field.resolved.reactive_changed.disconnect(_on_label_resolved)

func _on_label_resolved(r: ReactiveVariant) -> void:
	text = str(r.value)

func _on_horizontal_alignment_resolved(r: ReactiveVariant) -> void:
	horizontal_alignment = r.value as HorizontalAlignment

func _on_vertical_alignment_resolved(r: ReactiveVariant) -> void:
	vertical_alignment = r.value as VerticalAlignment
