class_name PropertyPanel
extends PanelContainer

const PAGE_INSPECTOR_SCENE: PackedScene = preload("res://scenes/dialogs/property_panel/page_settings_inspector.tscn")

var _current_widget: ReactiveWidget = null
var _current_page: ReactivePage = null
var _current_widget_node: BaseWidget = null

@onready var _content_slot: Control = %ContentSlot

signal property_changed(p: String, v: Variant)

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	AppState.selected_widgets.connect_self_changed(_on_selected_widgets_changed)
	IntentBus.edit_page_requested.connect(_on_edit_page_requested)

# ── AppState & Public Handlers ────────────────────────────────────────────────

func _on_selected_widgets_changed(selected_widgets: ReactiveArray) -> void:
	if selected_widgets.size() != 1:
		# Only clear if we aren't currently inspecting a page
		if _current_page == null:
			clear()
		return

	var widget: ReactiveWidget = selected_widgets.get_at(0) as ReactiveWidget
	if widget == null:
		clear()
		return

	load_widget(widget)

func _on_edit_page_requested(page: ReactivePage) -> void:
	load_page(page)

func load_widget(widget: ReactiveWidget) -> void:
	clear()
	_current_widget = widget

	_current_widget_node = get_widget_node(_current_widget)
	if _current_widget_node == null:
		push_warning("No live node found for widget_id: %s" % _current_widget.widget_id)
		return

	property_changed.connect(_current_widget_node._on_property_changed)
	_mount_widget_inspector(_current_widget_node)

func get_widget_node(w: ReactiveWidget) -> BaseWidget:
	return _find_widget(get_tree().root, w)

func _find_widget(node: Node, widget_id: ReactiveWidget) -> BaseWidget:
	if node is BaseWidget and node.data == widget_id:
		return node
	for child: Node in node.get_children():
		var found: BaseWidget = _find_widget(child, widget_id)
		if found != null:
			return found
	return null

func load_page(page: ReactivePage) -> void:
	if page == null:
		clear()
		return

	clear()
	_current_page = page

	# Ensure widget selection doesn't fight with page inspection
	AppState.selected_widgets.clear()

	_mount_page_inspector(page)

func refresh_inspector() -> void:
	if _current_widget != null:
		load_widget(_current_widget)
	elif _current_page != null:
		load_page(_current_page)

# ── Clear / Mount ─────────────────────────────────────────────────────────────

func clear() -> void:
	if _current_widget_node != null and property_changed.is_connected(_current_widget_node._on_property_changed):
		property_changed.disconnect(_current_widget_node._on_property_changed)

	_current_widget = null
	_current_page = null
	_current_widget_node = null

	for child: Node in _content_slot.get_children():
		child.queue_free()

func _mount_widget_inspector(base_widget: BaseWidget) -> void:
	var wed: WidgetExtensionDescriptor = AppState.loaded_widget_extensions.get_entry(
		base_widget.data.widget_type.value
	) as WidgetExtensionDescriptor
	var inspector_scene: PackedScene = wed.inspector_scene

	if inspector_scene != null:
		var inspector_instance: Node = inspector_scene.instantiate()
		_content_slot.add_child(inspector_instance)
		if inspector_instance.has_method("bind"):
			inspector_instance.bind(base_widget.data)
	else:
		base_widget.build_properties(WidgetPropertyBuilder.new(self))

func _mount_page_inspector(page: ReactivePage) -> void:
	if PAGE_INSPECTOR_SCENE == null:
		push_warning("PropertyPanel: PAGE_INSPECTOR_SCENE is not assigned.")
		return

	var page_inspector: Node = PAGE_INSPECTOR_SCENE.instantiate()
	_content_slot.add_child(page_inspector)

	if page_inspector.has_method("bind"):
		page_inspector.bind(page)
