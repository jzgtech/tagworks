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
@onready var server_picker_button: PickerButton = %ServerPickerButton
@onready var subscription_picker_button: PickerButton = %SubscriptionPickerButton
@onready var tag_picker_button: PickerButton = %TagPickerButton
@onready var browse_button: Button = %BrowseButton
@onready var opc_array_editor: Control = %OpcArrayEditor
@onready var script_editor: Control = %ScriptEditor

func _ready() -> void:
	property_label.text = label_text
	_populate_source_options()
	source_selector.item_selected.connect(_on_source_selected)
	constant_editor.text_changed.connect(_on_constant_changed)

	server_picker_button.item_selected.connect(_on_server_selected)
	subscription_picker_button.item_selected.connect(_on_subscription_selected)
	tag_picker_button.item_selected.connect(_on_tag_selected)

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

func _on_source_selected(index: int) -> void:
	var selected_type: int = source_selector.get_item_id(index)
	_update_visible_editor(selected_type)
	if _field:
		_field.source_type.value = selected_type

func _on_external_source_changed(r: ReactiveInt) -> void:
	var new_type: int = r.value
	source_selector.select(source_selector.get_item_index(new_type))
	_update_visible_editor(new_type)
	_populate_values()

func _on_external_binding_changed(_r: Variant) -> void:
	_refresh_all_pickers()

func _update_visible_editor(source_type: int) -> void:
	constant_editor.visible = (source_type == ReactiveDynamicField.SourceType.CONSTANT)
	opc_tag_editor.visible = (source_type == ReactiveDynamicField.SourceType.OPC_TAG)
	opc_array_editor.visible = (source_type == ReactiveDynamicField.SourceType.OPC_TAG_ARRAY)
	script_editor.visible = (source_type == ReactiveDynamicField.SourceType.SCRIPT)

func _populate_values() -> void:
	if not _field:
		return
	constant_editor.text = str(_field.constant_value.value)
	_refresh_all_pickers()

func _on_constant_changed(new_text: String) -> void:
	if _field:
		_field.constant_value.value = new_text

# --- Cascading Picker Handlers ---

func _on_server_selected(server_id: String) -> void:
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	if binding == null or binding.server_id.value == server_id:
		return
	binding.server_id.value = server_id
	binding.subscription_id.value = ""
	binding.tag_id.value = ""
	_refresh_group_picker()
	_refresh_tag_picker()

func _on_subscription_selected(group_id: String) -> void:
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	if binding == null or binding.subscription_id.value == group_id:
		return
	binding.subscription_id.value = group_id
	binding.tag_id.value = ""
	_refresh_tag_picker()

func _on_tag_selected(tag_id: String) -> void:
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	if binding == null:
		return
	binding.tag_id.value = tag_id

# --- Cascading Refresh Helpers ---

func _refresh_all_pickers() -> void:
	_refresh_server_picker()
	_refresh_group_picker()
	_refresh_tag_picker()

func _refresh_server_picker() -> void:
	#var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	var project: ReactiveProject = AppState.current_project
	var server_ids: Array[String] = project.opc_ua_servers.value.keys() if project != null else []
	#var selected: String = binding.server_id.value if binding != null else ""
	server_picker_button.set_items(server_ids)

func _refresh_group_picker() -> void:
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	var project: ReactiveProject = AppState.current_project
	var subscription_ids: Array[String] = []

	if project != null and binding != null and not binding.server_id.value.is_empty():
		var server: ReactiveOpcUaServer = project.opc_ua_servers.get_entry(binding.server_id.value)
		if server != null:
			subscription_ids = server.subscriptions.value.keys()

	#var selected: String = binding.subscription_id.value if binding != null else ""
	subscription_picker_button.set_items(subscription_ids)

func _refresh_tag_picker() -> void:
	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	var project: ReactiveProject = AppState.current_project
	var tag_ids: Array[String] = []

	if project != null and binding != null and not binding.server_id.value.is_empty() and not binding.subscription_id.value.is_empty():
		var server: ReactiveOpcUaServer = project.opc_ua_servers.get_entry(binding.server_id.value)
		if server != null:
			var subscription: ReactiveOpcUaSubscription = server.subscriptions.get_entry(binding.subscription_id.value)
			if subscription != null:
				tag_ids = subscription.tags.value.keys()

	#var selected: String = binding.tag_id.value if binding != null else ""
	tag_picker_button.set_items(tag_ids)
