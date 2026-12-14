extends VBoxContainer

var data: ReactiveWidget = null

@onready var text_editor: DynamicFieldEditor = %TextDynamicFieldEditor
@onready var horizontal_alignment_editor: DynamicFieldEditor = %HorizontalAlignmentDynamicFieldEditor
@onready var vertical_alignment_editor: DynamicFieldEditor = %VerticalAlignmentDynamicFieldEditor

func bind(reactive_widget: ReactiveWidget) -> void:
	data = reactive_widget
	
	if data == null:
		text_editor.bind(null)
		return
	
	var label_field: ReactiveDynamicField = data.properties.value.get("text") as ReactiveDynamicField
	text_editor.bind(label_field)
	var horizontal_alignment_field: ReactiveDynamicField = data.properties.value.get("horizontal_alignment") as ReactiveDynamicField
	horizontal_alignment_editor.bind(horizontal_alignment_field)
	var vertical_alignment_field: ReactiveDynamicField = data.properties.value.get("vertical_alignment") as ReactiveDynamicField
	vertical_alignment_editor.bind(vertical_alignment_field)

func _exit_tree() -> void:
	text_editor.bind(null)
