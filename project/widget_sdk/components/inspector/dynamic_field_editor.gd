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
@onready var enum_editor: OptionButton = %EnumEditor
@onready var bool_editor: CheckBox = %BoolEditor
@onready var color_editor: ColorPickerButton = %ColorEditor
@onready var opc_tag_editor: Control = %OpcTagEditor
@onready var server_picker_button: PickerButton = %ServerPickerButton
@onready var subscription_picker_button: PickerButton = %SubscriptionPickerButton
@onready var tag_picker_button: PickerButton = %TagPickerButton
@onready var browse_button: Button = %BrowseButton
@onready var opc_array_editor: Control = %OpcArrayEditor
@onready var script_editor: Control = %ScriptEditor

func _ready() -> void:
	property_label.text = label_text
	source_selector.item_selected.connect(_on_source_selected)
	constant_editor.text_changed.connect(_on_constant_changed)
	enum_editor.item_selected.connect(_on_enum_selected)
	bool_editor.toggled.connect(_on_bool_toggled)
	color_editor.color_changed.connect(_on_color_changed)

	server_picker_button.item_selected.connect(_on_server_selected)
	subscription_picker_button.item_selected.connect(_on_subscription_selected)
	tag_picker_button.item_selected.connect(_on_tag_selected)

func _is_bool_field() -> bool:
	return _field != null and typeof(_field.constant_value.value) == TYPE_BOOL

func bind(field: ReactiveDynamicField) -> void:
	_unbind()
	_field = field
	if _field == null:
		return

	# 1. Populate source dropdown based on this specific field's allowed_sources bitmask
	_populate_source_options(_field.allowed_sources.value)
	
	# 2. Populate custom enum options if this field defines them
	_populate_enum_options(_field.enum_options.value)

	var current_type: int = _field.source_type.value
	var idx: int = source_selector.get_item_index(current_type)
	
	# Fallback to the first allowed source if current_type isn't permitted
	if idx == -1 and source_selector.item_count > 0:
		idx = 0
		current_type = source_selector.get_item_id(0)
		_field.source_type.value = current_type

	source_selector.select(idx)
	# Hide the source selector completely if only one source (e.g., STATIC_ONLY) is allowed
	source_selector.visible = source_selector.item_count > 1

	_update_visible_editor(current_type)
	_populate_values()

	_field.source_type.connect_self_changed(_on_external_source_changed)

	var binding: ReactiveOpcUaTagBinding = _get_tag_binding()
	if binding != null:
		binding.server_id.connect_self_changed(_on_external_binding_changed)
		binding.subscription_id.connect_self_changed(_on_external_binding_changed)
		binding.tag_id.connect_self_changed(_on_external_binding_changed)

func _populate_source_options(allowed_mask: int) -> void:
	source_selector.clear()

	if allowed_mask & ReactiveDynamicField.SourceFlag.CONSTANT:
		source_selector.add_item("Constant", ReactiveDynamicField.SourceType.CONSTANT)
	if allowed_mask & ReactiveDynamicField.SourceFlag.TAG:
		source_selector.add_item("Tag", ReactiveDynamicField.SourceType.TAG)
	if allowed_mask & ReactiveDynamicField.SourceFlag.TAG_ARRAY:
		source_selector.add_item("Tag Array", ReactiveDynamicField.SourceType.TAG_ARRAY)
	if allowed_mask & ReactiveDynamicField.SourceFlag.EXPRESSION:
		source_selector.add_item("Expression", ReactiveDynamicField.SourceType.EXPRESSION)
	if allowed_mask & ReactiveDynamicField.SourceFlag.SCRIPT:
		source_selector.add_item("Script", ReactiveDynamicField.SourceType.SCRIPT)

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

func _populate_enum_options(options: Dictionary) -> void:
	enum_editor.clear()
	for label: String in options.keys():
		var enum_val: int = int(options[label])
		enum_editor.add_item(label, enum_val)

func _update_visible_editor(source_type: int) -> void:
	var is_constant: bool = (source_type == ReactiveDynamicField.SourceType.CONSTANT)
	
	# Hide all constant sub-editors first
	constant_editor.visible = false
	enum_editor.visible = false
	bool_editor.visible = false
	color_editor.visible = false

	if is_constant and _field != null:
		var val_type: int = typeof(_field.constant_value.value)
		if not _field.enum_options.value.is_empty():
			enum_editor.visible = true
		elif val_type == TYPE_BOOL:
			bool_editor.visible = true
		elif val_type == TYPE_COLOR:
			color_editor.visible = true
		else:
			constant_editor.visible = true

	opc_tag_editor.visible = (source_type == ReactiveDynamicField.SourceType.TAG)
	opc_array_editor.visible = (source_type == ReactiveDynamicField.SourceType.TAG_ARRAY)
	script_editor.visible = (source_type == ReactiveDynamicField.SourceType.SCRIPT or source_type == ReactiveDynamicField.SourceType.EXPRESSION)

func _populate_values() -> void:
	if not _field:
		return

	var val: Variant = _field.constant_value.value
	var val_type: int = typeof(val)

	if not _field.enum_options.value.is_empty():
		var enum_idx: int = enum_editor.get_item_index(int(val))
		if enum_idx != -1:
			enum_editor.select(enum_idx)
	elif val_type == TYPE_BOOL:
		bool_editor.button_pressed = bool(val)
	elif val_type == TYPE_COLOR:
		color_editor.color = Color(val)
	else:
		constant_editor.text = str(val)

	_refresh_all_pickers()

func _on_enum_selected(index: int) -> void:
	if _field:
		_field.constant_value.value = enum_editor.get_item_id(index)

func _on_constant_changed(new_text: String) -> void:
	if _field:
		_field.constant_value.value = new_text

func _on_bool_toggled(toggled_on: bool) -> void:
	if _field:
		_field.constant_value.value = toggled_on

func _on_color_changed(new_color: Color) -> void:
	if _field:
		_field.constant_value.value = new_color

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
