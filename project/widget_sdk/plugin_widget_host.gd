class_name PluginWidgetHost
extends BaseWidget

@export var plugin_id: String = ""  # baked at registration time

var _content: Control = null

func get_widget_class() -> String:
	return plugin_id

func init(widget_data: ReactiveWidget) -> void:
	var descriptor: WidgetExtensionDescriptor = AppState.loaded_widget_extensions.get_entry(plugin_id)
	if descriptor != null:
		is_container = descriptor.is_container
		widget_label = descriptor.display_name

	super.init(widget_data)
	_bind_baked_content()
	AppState.edit_mode.connect_self_changed(_on_edit_mode_changed)
	_update_content_input_mode(AppState.edit_mode.value)

func _bind_baked_content() -> void:
	if %ContentSlot.get_child_count() == 0:
		LogManager.error("PluginWidgetHost: no baked content found in ContentSlot for '%s'." % plugin_id)
		return

	_content = %ContentSlot.get_child(0) as Control
	if _content == null:
		LogManager.error("PluginWidgetHost: baked content is not a Control for '%s'." % plugin_id)
		return

	# --- DEBUG VERIFICATION ---
	if OS.is_debug_build():
		print("--- Bound Baked Content for '%s' ---" % plugin_id)
		print("Content node: %s (Class: %s, Script: %s)" % [
			_content.name,
			_content.get_class(),
			_content.get_script().resource_path if _content.get_script() else "None"
		])
		print_tree_pretty()
	# --------------------------

	if _content.has_method("on_widget_ready"):
		_content.call("on_widget_ready", data)
	if _content.has_method("on_edit_mode_changed"):
		AppState.edit_mode.connect_self_changed(
			func(edit_mode: ReactiveBool) -> void: _content.call("on_edit_mode_changed", edit_mode.value)
		)

func build_properties(builder: WidgetPropertyBuilder) -> void:
	if _content != null and _content.has_method("build_properties"):
		_content.call("build_properties", builder)

func get_drop_target() -> Control:
	if is_container and _content != null and _content.has_method("get_content_drop_target"):
		return _content.call("get_content_drop_target")
	return super.get_drop_target()

func _on_edit_mode_changed(edit_mode: ReactiveBool) -> void:
	_update_content_input_mode(edit_mode.value)

func _update_content_input_mode(edit_mode: bool) -> void:
	if _content != null:
		_content.mouse_filter = Control.MOUSE_FILTER_IGNORE if edit_mode else Control.MOUSE_FILTER_STOP
