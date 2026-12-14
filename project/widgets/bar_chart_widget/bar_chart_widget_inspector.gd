extends VBoxContainer

var data: ReactiveWidget = null

@onready var value_editor: DynamicFieldEditor = %Value
@onready var min_value_editor: DynamicFieldEditor = %MaxValue
@onready var max_value_editor: DynamicFieldEditor = %MinValue
@onready var show_extremes_editor: DynamicFieldEditor = %ShowExtremes
@onready var extremes_color_editor: DynamicFieldEditor = %ExtremesColor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		value_editor.bind(null)
		return
	
	var value_field: ReactiveDynamicField = data.properties.value.get("value") as ReactiveDynamicField
	value_editor.bind(value_field)
	var min_value_field: ReactiveDynamicField = data.properties.value.get("min_value") as ReactiveDynamicField
	min_value_editor.bind(min_value_field)
	var max_value_field: ReactiveDynamicField = data.properties.value.get("max_value") as ReactiveDynamicField
	max_value_editor.bind(max_value_field)
	var show_extremes_field: ReactiveDynamicField = data.properties.value.get("show_extremes") as ReactiveDynamicField
	show_extremes_editor.bind(show_extremes_field)
	var extremes_color_field: ReactiveDynamicField = data.properties.value.get("extremes_color") as ReactiveDynamicField
	extremes_color_editor.bind(extremes_color_field)

func _exit_tree() -> void:
	value_editor.bind(null)
	min_value_editor.bind(null)
	max_value_editor.bind(null)
	show_extremes_editor.bind(null)
	extremes_color_editor.bind(null)
