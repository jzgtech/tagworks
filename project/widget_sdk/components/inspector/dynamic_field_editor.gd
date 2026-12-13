class_name ConstantFieldEditor
extends HBoxContainer

@export var label_text: String = "Property":
	set(val):
		label_text = val
		if is_node_ready():
			%PropertyLabel.text = val

var _field: ReactiveConstantField = null

@onready var property_label: Label = %PropertyLabel
@onready var constant_editor: Control = %ConstantEditor

func _ready() -> void:
	property_label.text = label_text
	constant_editor.text_changed.connect(_on_constant_changed)

func bind(field: ReactiveConstantField) -> void:
	_unbind()
	_field = field
	if _field == null:
		return

	var current_type: int = _field.source_type.value
	var idx: int = source_selector.get_item_index(current_type)
	source_selector.select(idx)
	_update_visible_editor(current_type)
	_populate_values()

	_field.source_type.connect_self_changed(_on_external_source_changed)

	# Listen for external changes to the OPC binding (e.g., undo/redo or browse dialog)
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	if binding != null:
		binding.server_id.connect_self_changed(_on_external_binding_changed)
		binding.subscription_id.connect_self_changed(_on_external_binding_changed)
		binding.tag_id.connect_self_changed(_on_external_binding_changed)

func _unbind() -> void:
	if _field:
		if _field.source_type.reactive_changed.is_connected(_on_external_source_changed):
			_field.source_type.reactive_changed.disconnect(_on_external_source_changed)
		var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
		if binding != null:
			for prop: Reactive in [binding.server_id, binding.subscription_id, binding.tag_id]:
				if prop.reactive_changed.is_connected(_on_external_binding_changed):
					prop.reactive_changed.disconnect(_on_external_binding_changed)
	_field = null

# Adjust property name if your ReactiveDynamicField names it differently (e.g., _field.opc_tag)
func _get_tag_binding() -> ReactiveOpcUaTagBinding:
	return _field.tag_binding if _field != null else null

func _on_external_source_changed(r: ReactiveInt) -> void:
	var new_type: int = r.value
	source_selector.select(source_selector.get_item_index(new_type))
	_update_visible_editor(new_type)
	_populate_values()

func _populate_values() -> void:
	if not _field:
		return
	constant_editor.text = str(_field.constant_value.value)

func _on_constant_changed(new_text: String) -> void:
	if _field:
		_field.constant_value.value = new_text
