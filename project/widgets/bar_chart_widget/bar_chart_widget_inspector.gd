extends VBoxContainer

var data: ReactiveWidget = null

@onready var value_editor: DynamicFieldEditor = %ValueDynamicFieldEditor
@onready var min_value_editor: ConstantFieldEditor = %MinValueDynamicFieldEditor
@onready var max_value_editor: ConstantFieldEditor = %MaxValueDynamicFieldEditor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		value_editor.bind(null)
		return
	
	var value_field: ReactiveDynamicField = data.properties.value.get("value") as ReactiveDynamicField
	value_editor.bind(value_field)
	var min_value_field: ReactiveConstantField = data.properties.value.get("min_value") as ReactiveConstantField
	min_value_editor.bind(min_value_field)
	var max_value_field: ReactiveConstantField = data.properties.value.get("max_value") as ReactiveConstantField
	max_value_editor.bind(max_value_field)

func _exit_tree() -> void:
	value_editor.bind(null)
	min_value_editor.bind(null)
	max_value_editor.bind(null)
