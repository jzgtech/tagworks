class_name DynamicFieldEditor
extends VBoxContainer

@export var label_text: String = "Property":
	set(val):
		label_text = val
		if is_node_ready():
			%PropertyLabel.text = val

var _field: ReactiveDynamicField = null

@onready var property_label: Label = %PropertyLabel
@onready var source_selector: OptionButton = %SourceSelector
@onready var constant_editor: Control = %ConstantEditor
@onready var opc_tag_editor: Control = %OpcTagEditor
@onready var opc_array_editor: Control = %OpcArrayEditor
@onready var script_editor: Control = %ScriptEditor

func _ready() -> void:
	property_label.text = label_text
	_populate_source_options()
	source_selector.item_selected.connect(_on_source_selected)
	
	# Connect sub-editor change signals here
	constant_editor.text_changed.connect(_on_constant_changed)

func _populate_source_options() -> void:
	source_selector.clear()
	source_selector.add_item("Constant", ReactiveDynamicField.SourceType.CONSTANT)
	source_selector.add_item("OPC Tag", ReactiveDynamicField.SourceType.OPC_TAG)
	source_selector.add_item("OPC Tag Array", ReactiveDynamicField.SourceType.OPC_TAG_ARRAY)
	source_selector.add_item("Script", ReactiveDynamicField.SourceType.SCRIPT)

func bind(field: ReactiveDynamicField) -> void:
	_unbind()
	_field = field
	if _field == null:
		return

	# Sync dropdown and active editor view
	var current_type: int = _field.source_type.value
	var idx: int = source_selector.get_item_index(current_type)
	source_selector.select(idx)
	_update_visible_editor(current_type)
	_populate_values()

	# Listen for external source_type changes (e.g., undo/redo)
	_field.source_type.connect_self_changed(_on_external_source_changed)

func _unbind() -> void:
	if _field:
		_field.source_type.disconnect_self_changed(_on_external_source_changed)
	_field = null

func _on_source_selected(index: int) -> void:
	var selected_type: int = source_selector.get_item_id(index)
	_update_visible_editor(selected_type)
	if _field:
		_field.source_type.value = selected_type

func _on_external_source_changed(r: ReactiveVariant) -> void:
	var new_type: int = r.value
	source_selector.select(source_selector.get_item_index(new_type))
	_update_visible_editor(new_type)
	_populate_values()

func _update_visible_editor(source_type: int) -> void:
	constant_editor.visible = (source_type == ReactiveDynamicField.SourceType.CONSTANT)
	opc_tag_editor.visible = (source_type == ReactiveDynamicField.SourceType.OPC_TAG)
	opc_array_editor.visible = (source_type == ReactiveDynamicField.SourceType.OPC_TAG_ARRAY)
	script_editor.visible = (source_type == ReactiveDynamicField.SourceType.SCRIPT)

func _populate_values() -> void:
	if not _field:
		return
	constant_editor.text = str(_field.constant_value.value)
	# Populate tag path, array index, and script text similarly

func _on_constant_changed(new_text: String) -> void:
	if _field:
		_field.constant_value.value = new_text
