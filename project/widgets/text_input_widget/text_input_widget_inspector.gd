extends VBoxContainer

var data: ReactiveWidget = null

@onready var label_editor: DynamicFieldEditor = %LabelDynamicFieldEditor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		label_editor.bind(null)
		return
	
	var label_field: ReactiveDynamicField = data.properties.value.get("label") as ReactiveDynamicField
	label_editor.bind(label_field)

func _exit_tree() -> void:
	label_editor.bind(null)
