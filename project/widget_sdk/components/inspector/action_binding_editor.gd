class_name ActionBindingEditor
extends VBoxContainer

@export var label_text: String = "Action":
	set(val):
		label_text = val
		if is_node_ready():
			%ActionLabel.text = val

var _binding: ReactiveActionBinding = null

@onready var action_label: Label = %ActionLabel
@onready var action_selector: OptionButton = %ActionSelector

# WRITE_TAG / STAGE_TAG sub-editor
@onready var write_target_editor: Control = %WriteTargetEditor
@onready var server_picker_button: PickerButton = %ServerPickerButton
@onready var node_id_editor: LineEdit = %NodeIdEditor
@onready var browse_button: Button = %BrowseButton
@onready var value_field_editor: DynamicFieldEditor = %ValueFieldEditor

# RUN_SCRIPT sub-editor
@onready var script_editor_container: Control = %ScriptEditorContainer
@onready var script_editor: CodeEdit = %ScriptEditor

# NAVIGATE_SCENE sub-editor
@onready var scene_editor_container: Control = %SceneEditorContainer
@onready var scene_path_editor: LineEdit = %ScenePathEditor

# EMIT_APP_EVENT sub-editor
@onready var event_editor_container: Control = %EventEditorContainer
@onready var event_name_editor: LineEdit = %EventNameEditor


func _ready() -> void:
	action_label.text = label_text
	_populate_action_options()

	action_selector.item_selected.connect(_on_action_selected)
	server_picker_button.item_selected.connect(_on_server_selected)
	node_id_editor.text_changed.connect(_on_node_id_changed)
	script_editor.text_changed.connect(_on_script_changed)
	scene_path_editor.text_changed.connect(_on_scene_path_changed)
	event_name_editor.text_changed.connect(_on_event_name_changed)


func _populate_action_options() -> void:
	action_selector.clear()
	action_selector.add_item("None", ReactiveActionBinding.ActionType.NONE)
	action_selector.add_item("Write Tag", ReactiveActionBinding.ActionType.WRITE_TAG)
	# Optional transactional action types if added to ReactiveActionBinding.ActionType:
	if "STAGE_TAG" in ReactiveActionBinding.ActionType:
		action_selector.add_item("Stage Tag (Draft)", ReactiveActionBinding.ActionType.STAGE_TAG)
	if "COMMIT_DRAFTS" in ReactiveActionBinding.ActionType:
		action_selector.add_item("Commit Staged Drafts", ReactiveActionBinding.ActionType.COMMIT_DRAFTS)
	if "CLEAR_DRAFTS" in ReactiveActionBinding.ActionType:
		action_selector.add_item("Discard Staged Drafts", ReactiveActionBinding.ActionType.CLEAR_DRAFTS)
	action_selector.add_item("Run Script", ReactiveActionBinding.ActionType.RUN_SCRIPT)
	action_selector.add_item("Navigate Scene", ReactiveActionBinding.ActionType.NAVIGATE_SCENE)
	action_selector.add_item("Emit App Event", ReactiveActionBinding.ActionType.EMIT_APP_EVENT)


func bind(binding: ReactiveActionBinding) -> void:
	_unbind()
	_binding = binding
	if _binding == null:
		return

	var current_type: int = _binding.action_type.value
	var idx: int = action_selector.get_item_index(current_type)
	if idx == -1:
		idx = 0
	action_selector.select(idx)

	# Delegate payload editing directly to an embedded DynamicFieldEditor
	value_field_editor.bind(_binding.value)

	_update_visible_editor(current_type)
	_populate_values()

	_binding.action_type.connect_self_changed(_on_external_action_changed)
	_binding.target_node.server_id.connect_self_changed(_on_external_target_changed)
	_binding.target_node.node_id.connect_self_changed(_on_external_target_changed)
	_binding.script_source.connect_self_changed(_on_external_text_changed)
	_binding.scene_path.connect_self_changed(_on_external_text_changed)
	_binding.event_name.connect_self_changed(_on_external_text_changed)


func _unbind() -> void:
	if _binding != null:
		value_field_editor.bind(null)

		var signals_to_disconnect: Array[Array] = [
			[_binding.action_type, _on_external_action_changed],
			[_binding.target_node.server_id, _on_external_target_changed],
			[_binding.target_node.node_id, _on_external_target_changed],
			[_binding.script_source, _on_external_text_changed],
			[_binding.scene_path, _on_external_text_changed],
			[_binding.event_name, _on_external_text_changed],
		]
		for pair: Array in signals_to_disconnect:
			var prop: Reactive = pair[0]
			var cb: Callable = pair[1]
			if prop.reactive_changed.is_connected(cb):
				prop.reactive_changed.disconnect(cb)

	_binding = null


func _update_visible_editor(action_type: int) -> void:
	var is_write: bool = (action_type == ReactiveActionBinding.ActionType.WRITE_TAG)
	if "STAGE_TAG" in ReactiveActionBinding.ActionType:
		is_write = is_write or (action_type == ReactiveActionBinding.ActionType.STAGE_TAG)

	write_target_editor.visible = is_write
	script_editor_container.visible = (action_type == ReactiveActionBinding.ActionType.RUN_SCRIPT)
	scene_editor_container.visible = (action_type == ReactiveActionBinding.ActionType.NAVIGATE_SCENE)
	event_editor_container.visible = (action_type == ReactiveActionBinding.ActionType.EMIT_APP_EVENT)


func _populate_values() -> void:
	if _binding == null:
		return

	_refresh_server_picker()

	if node_id_editor.text != _binding.target_node.node_id.value:
		node_id_editor.text = _binding.target_node.node_id.value

	if script_editor.text != _binding.script_source.value:
		script_editor.text = _binding.script_source.value

	if scene_path_editor.text != _binding.scene_path.value:
		scene_path_editor.text = _binding.scene_path.value

	if event_name_editor.text != _binding.event_name.value:
		event_name_editor.text = _binding.event_name.value


func _refresh_server_picker() -> void:
	var project: ReactiveProject = AppState.current_project
	var server_ids: Array[String] = project.opc_ua_servers.value.keys() if project != null else []
	server_picker_button.set_items(server_ids)


# --- UI Signal Handlers ---

func _on_action_selected(index: int) -> void:
	var selected_type: int = action_selector.get_item_id(index)
	_update_visible_editor(selected_type)
	if _binding != null:
		_binding.action_type.value = selected_type


func _on_server_selected(server_id: String) -> void:
	if _binding == null or _binding.target_node.server_id.value == server_id:
		return
	_binding.target_node.server_id.value = server_id
	_binding.target_node.node_id.value = ""
	node_id_editor.text = ""


func _on_node_id_changed(new_text: String) -> void:
	if _binding != null and _binding.target_node.node_id.value != new_text:
		_binding.target_node.node_id.value = new_text


func _on_script_changed() -> void:
	if _binding != null and _binding.script_source.value != script_editor.text:
		_binding.script_source.value = script_editor.text


func _on_scene_path_changed(new_text: String) -> void:
	if _binding != null and _binding.scene_path.value != new_text:
		_binding.scene_path.value = new_text


func _on_event_name_changed(new_text: String) -> void:
	if _binding != null and _binding.event_name.value != new_text:
		_binding.event_name.value = new_text


# --- External Reactive Listeners ---

func _on_external_action_changed(r: ReactiveInt) -> void:
	var new_type: int = r.value
	var idx: int = action_selector.get_item_index(new_type)
	if idx != -1:
		action_selector.select(idx)
	_update_visible_editor(new_type)
	_populate_values()


func _on_external_target_changed(_r: Variant) -> void:
	_refresh_server_picker()
	if _binding != null and node_id_editor.text != _binding.target_node.node_id.value:
		node_id_editor.text = _binding.target_node.node_id.value


func _on_external_text_changed(_r: Variant) -> void:
	_populate_values()
