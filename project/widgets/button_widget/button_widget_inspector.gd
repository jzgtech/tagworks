extends VBoxContainer

var data: ReactiveWidget = null

@onready var _label_editor: DynamicFieldEditor = %LabelEditor
@onready var _on_click_editor: ActionBindingEditor = %OnClickEditor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		_label_editor.bind(null)
		return
	
	var _label_field: ReactiveDynamicField = data.properties.value.get("label") as ReactiveDynamicField
	_label_editor.bind(_label_field)
	var _on_click_action: ReactiveActionBinding = data.properties.value.get("on_click") as ReactiveActionBinding
	_on_click_editor.bind(_on_click_action)

func _exit_tree() -> void:
	_label_editor.bind(null)
	_on_click_editor.bind(null)
