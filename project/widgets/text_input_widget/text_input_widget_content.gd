extends LineEdit

var data: ReactiveWidget = null
var _label_field: ReactiveDynamicField = null
var _edit_action: ReactiveActionBinding = null

func _ready() -> void:
	text_submitted.connect(_on_commit_input)
	focus_exited.connect(_on_focus_exited)

func bind(reactive_widget: ReactiveWidget) -> void:
	_unbind()
	data = reactive_widget
	if data == null:
		return

	_label_field = data.properties.value.get("label")
	if _label_field != null:
		_label_field.resolved.connect_self_changed(_on_label_resolved)
		text = str(_label_field.resolved.value)

	# Adjust property key if your widget stores its action under a different name (e.g., "on_change")
	_edit_action = data.properties.value.get("on_submit")

func _unbind() -> void:
	if _label_field != null and _label_field.resolved.reactive_changed.is_connected(_on_label_resolved):
		_label_field.resolved.reactive_changed.disconnect(_on_label_resolved)
	_label_field = null
	_edit_action = null

func _exit_tree() -> void:
	_unbind()

func _on_label_resolved(r: ReactiveVariant) -> void:
	# Don't overwrite the field while the user is actively typing in it
	if has_focus():
		return
	text = str(r.value)

func _on_commit_input(new_text: String) -> void:
	if _edit_action != null:
		_edit_action.execute({ "widget_value": new_text })
	release_focus()

func _on_focus_exited() -> void:
	if _edit_action != null:
		_edit_action.execute({ "widget_value": text })
