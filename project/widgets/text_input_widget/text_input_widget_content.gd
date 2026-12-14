extends LineEdit

var data: ReactiveWidget = null
var _label_field: ReactiveDynamicField = null

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	_label_field = data.properties.value["label"]
	_label_field.resolved.connect_self_changed(_on_label_resolved)
	text = str(_label_field.resolved.value)

func _exit_tree() -> void:
	# Clean up signal listener if the content node is freed
	if _label_field and _label_field.resolved.reactive_changed.is_connected(_on_label_resolved):
		_label_field.resolved.reactive_changed.disconnect(_on_label_resolved)

func _on_label_resolved(r: ReactiveVariant) -> void:
	text = str(r.value)
