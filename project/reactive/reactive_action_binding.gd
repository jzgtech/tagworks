class_name ReactiveActionBinding
extends Reactive

enum ActionType { 
	NONE, 
	WRITE_TAG, 
	STAGE_TAG,      # Stores (server_id, node_id, value) in OpcUaDraftStore
	COMMIT_DRAFTS,  # Batch-writes staged tags and clears the store
	CLEAR_DRAFTS,   # Discards staged tags
	RUN_SCRIPT, 
	NAVIGATE_SCENE, 
	EMIT_APP_EVENT 
}

var action_type   : ReactiveInt
var target_node   : ReactiveOpcUaWriteTarget
var value         : ReactiveDynamicField
var script_source : ReactiveString
var scene_path    : ReactiveString
var event_name    : ReactiveString

func _init(data: Dictionary = {}, initial_owner: Reactive = null, label: String = "ReactiveActionBinding") -> void:
	super._init(initial_owner, label)

	action_type   = ReactiveInt.new(ActionType.NONE, self, "action_type")
	target_node   = ReactiveOpcUaWriteTarget.new({}, self, "target_node")
	value         = ReactiveDynamicField.new(null, self, "value")
	script_source = ReactiveString.new("", self, "script_source")
	scene_path    = ReactiveString.new("", self, "scene_path")
	event_name    = ReactiveString.new("", self, "event_name")

	if not data.is_empty():
		deserialize(data)

func _describe_value() -> String:
	return ""

func execute(context: Dictionary = {}) -> void:
	match action_type.value:
		ActionType.WRITE_TAG:
			_write_tag(_resolve_payload(context))
		ActionType.STAGE_TAG:
			_stage_tag(_resolve_payload(context))
		ActionType.COMMIT_DRAFTS:
			_commit_drafts()
		ActionType.CLEAR_DRAFTS:
			_clear_drafts()
		ActionType.RUN_SCRIPT:
			_run_script(context)
		ActionType.NAVIGATE_SCENE:
			AppState.request_scene_change(scene_path.value)
		ActionType.EMIT_APP_EVENT:
			if not event_name.value.is_empty():
				AppState.emit_app_event(event_name.value, context)

# Resolves the value to write/stage:
# Uses `value.resolved.value` if configured, or falls back to `context["widget_value"]`
# when triggered by input widgets (e.g., LineEdit, SpinBox, Slider).
func _resolve_payload(context: Dictionary) -> Variant:
	if value.source_type.value == ReactiveDynamicField.SourceType.CONSTANT and value.constant_value.value == null and context.has("widget_value"):
		return context["widget_value"]
	return value.resolved.value

func _validate_target(action_label: String) -> ReactiveOpcUaServer:
	if target_node.server_id.value.is_empty() or target_node.node_id.value.is_empty():
		push_warning("ReactiveActionBinding: %s has no server/node configured — skipping." % action_label)
		return null
	var server: ReactiveOpcUaServer = AppState.current_project.opc_ua_servers.get_entry(target_node.server_id.value)
	if server == null:
		push_warning("ReactiveActionBinding: server '%s' not found — skipping %s." % [target_node.server_id.value, action_label])
		return null
	return server

func _write_tag(v: Variant) -> void:
	var server: ReactiveOpcUaServer = _validate_target("WRITE_TAG")
	if server == null:
		return
	# Direct write — bypasses subscriptions/groups entirely.
	OpcUaManager.get_connection(server.id.value).write_tag(OpcUaNodeId.parse(target_node.node_id.value), v)

func _stage_tag(v: Variant) -> void:
	var server: ReactiveOpcUaServer = _validate_target("STAGE_TAG")
	if server == null:
		return
	AppState.draft_store.stage(server.id.value, target_node.node_id.value, v)

func _commit_drafts() -> void:
	AppState.draft_store.commit()

func _clear_drafts() -> void:
	AppState.draft_store.clear()

func _run_script(context: Dictionary) -> void:
	var script_ctx: Dictionary = context.duplicate()
	script_ctx["drafts"] = AppState.draft_store

	var script: GDScript = GDScript.new()
	script.source_code = "extends RefCounted\nfunc execute(ctx: Dictionary) -> void:\n%s" % _indent(script_source.value)
	if script.reload() == OK:
		var instance: RefCounted = RefCounted.new()
		instance.set_script(script)
		instance.execute(script_ctx)

func _indent(code: String) -> String:
	var out: Array = []
	for l: String in code.split("\n"):
		out.append("\t" + l)
	return "\n".join(out)

# ── Serialization ─────────────────────────────────────────────────────────────

func deserialize(data: Variant) -> void:
	assert(data is Dictionary, "ReactiveActionBinding.deserialize expects a Dictionary")
	var d: Dictionary = data as Dictionary

	action_type.value   = d.get("action_type", ActionType.NONE)
	script_source.value = d.get("script_source", "")
	scene_path.value    = d.get("scene_path", "")
	event_name.value    = d.get("event_name", "")

	target_node.deserialize(d.get("target_node", {}))
	value.deserialize(d.get("value", {}))

	_log("DESERIALIZED", _get_type_name())
	manually_emit()

func serialize() -> Variant:
	return {
		"action_type":   action_type.value,
		"script_source": script_source.value,
		"scene_path":    scene_path.value,
		"event_name":    event_name.value,
		"target_node":   target_node.serialize(),
		"value":         value.serialize(),
	}
