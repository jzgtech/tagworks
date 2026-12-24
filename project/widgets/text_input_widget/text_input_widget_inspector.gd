extends VBoxContainer

var data: ReactiveWidget = null

@onready var label_editor: DynamicFieldEditor = %LabelDynamicFieldEditor
@onready var on_submit_editor: ActionBindingEditor = %ActionBindingEditor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		label_editor.bind(null)
		return
	
	var label_field: ReactiveDynamicField = data.properties.value.get("label") as ReactiveDynamicField
	label_editor.bind(label_field)
	
	var on_submit_action: ReactiveActionBinding = data.properties.value.get("on_submit") as ReactiveActionBinding
	on_submit_editor.bind(on_submit_action)

func _exit_tree() -> void:
	label_editor.bind(null)
	on_submit_editor.bind(null)
