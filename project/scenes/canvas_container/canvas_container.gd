class_name CanvasContainer
extends VBoxContainer

signal open_canvases_changed

const CANVAS_SCENE: PackedScene = preload(
	"res://scenes/canvas/canvas.tscn"
)

const META_PAGE_ID: String = "page_id"
const DEFAULT_CANVAS_SIZE: Vector2i = Vector2i(600, 600)

# Nodes we now manage explicitly
@onready var tab_bar: TabBar = %TabBar
@onready var page_container: Control = %PanelContainer # Where pages are added

var current_tab: int = -1:
	set(value):
		current_tab = value
		_update_visible_page()

var _rebuild_pending: bool = false

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	AppState.active_page.connect_self_changed(_on_active_page_changed)
	AppState.current_project.pages.connect_any_changed_origin(_on_pages_changed)

	# Configure the standalone TabBar settings directly
	tab_bar.tab_close_display_policy = TabBar.CLOSE_BUTTON_SHOW_ACTIVE_ONLY
	tab_bar.close_with_middle_mouse  = true
	
	# Connect to the independent TabBar signals
	tab_bar.tab_changed.connect(_on_tab_changed)
	tab_bar.tab_close_pressed.connect(_on_tab_close_pressed)

	tab_bar.size_flags_horizontal = Control.SIZE_FILL
	tab_bar.size_flags_vertical = Control.SIZE_FILL

	_rebuild_tabs()

# ── Signal Handlers ───────────────────────────────────────────────────────────

func _on_tab_close_pressed(tab_index: int) -> void:
	if tab_index < 0 or tab_index >= page_container.get_child_count():
		return

	var tab_node: Node = page_container.get_child(tab_index)
	if tab_node.is_queued_for_deletion():
		return

	var closed_page_id: String = tab_node.get_meta(META_PAGE_ID, "")
	var selected_index: int = tab_bar.current_tab
	var signals_blocked: bool = tab_bar.is_blocking_signals()
	tab_bar.set_block_signals(true)
	page_container.remove_child(tab_node)
	tab_bar.remove_tab(tab_index)
	var next_index: int = -1
	if tab_bar.tab_count > 0:
		if selected_index == tab_index:
			next_index = mini(tab_index, tab_bar.tab_count - 1)
		else:
			next_index = selected_index - int(tab_index < selected_index)
		tab_bar.current_tab = next_index
	tab_bar.set_block_signals(signals_blocked)
	tab_node.queue_free()

	if AppState.focused_page.value != null and AppState.focused_page.value.page_id.value == closed_page_id:
		AppState.focused_page.value = null
	if next_index >= 0:
		_on_tab_changed(next_index)
	else:
		current_tab = -1
		AppState.active_page.value = null
		open_canvases_changed.emit()

func select_open_canvas(index: int) -> void:
	if index < 0 or index >= tab_bar.tab_count:
		push_warning("CanvasContainer: Invalid canvas index %d." % index)
		return
	tab_bar.current_tab = index

func close_current_canvas() -> void:
	_on_tab_close_pressed(tab_bar.current_tab)

func _on_pages_changed(origin: Reactive) -> void:
	if origin != AppState.current_project.pages and not (
		origin is ReactiveArray and origin.owner is ReactivePage and origin.owner.children == origin
	):
		return
	if not _rebuild_pending:
		_rebuild_pending = true
		_rebuild_tabs.call_deferred()

func _on_active_page_changed(active_page: ReactiveVariant) -> void:
	if active_page.value == null:
		return

	var page_id: String = active_page.value.page_id.value if active_page.value.page_id else ""
	if page_id.is_empty():
		return

	var tab_index: int = _find_tab_index_by_page_id(page_id)
	if tab_index != -1:
		tab_bar.current_tab = tab_index
		current_tab = tab_index
	else:
		_create_tab_for_page(active_page.value as ReactivePage)

func _on_tab_changed(tab: int) -> void:
	current_tab = tab
	var page_id: String = _get_current_page_id()
	if page_id.is_empty():
		return
	var page: ReactivePage = AppState.current_project.find_page_id(page_id)
	if page != null:
		AppState.active_page.value = page
	open_canvases_changed.emit()

# ── Tab Management ────────────────────────────────────────────────────────────

func _rebuild_tabs() -> void:
	_rebuild_pending = false
	for i: int in range(page_container.get_child_count() - 1, -1, -1):
		var tab: Node = page_container.get_child(i)
		if tab.has_meta(META_PAGE_ID):
			var page_id: String = tab.get_meta(META_PAGE_ID)
			if AppState.current_project.find_page_id(page_id) == null:
				_on_tab_close_pressed(i)

func _create_tab_for_page(page: ReactivePage) -> void:
	var canvas_size: Vector2i = page.canvas.size.value
	var needs_mobile_size: bool = (canvas_size.x <= 0 or canvas_size.y <= 0) and BreakpointManager.is_mobile()
	if (canvas_size.x <= 0 or canvas_size.y <= 0) and not needs_mobile_size:
		canvas_size = DEFAULT_CANVAS_SIZE
		page.canvas.size.value = canvas_size

	var scroll: ScrollContainer        = ScrollContainer.new()
	scroll.name                        = "Scroll_%s" % page.page_id.value
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.set_meta(META_PAGE_ID, page.page_id.value)

	var canvas: WidgetCanvas            = CANVAS_SCENE.instantiate()
	canvas.name                         = "Canvas_%s" % page.page_id.value
	canvas.custom_minimum_size          = Vector2.ZERO if needs_mobile_size else Vector2(canvas_size)
	canvas.size_flags_horizontal        = Control.SIZE_SHRINK_CENTER
	canvas.size_flags_vertical          = Control.SIZE_SHRINK_CENTER
	canvas.data                         = page.canvas
	var size_changed_callback: Callable = page.canvas.size.connect_self_changed(
		func(_origin: Reactive) -> void:
			canvas.custom_minimum_size = Vector2(page.canvas.size.value)
	)
	canvas.tree_exiting.connect(
		func() -> void:
			if page.canvas.size.reactive_changed.is_connected(size_changed_callback):
				page.canvas.size.reactive_changed.disconnect(size_changed_callback)
	)

	var center_container: CenterContainer = CenterContainer.new()
	center_container.name = "Center_%s" % page.page_id.value
	center_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_container.mouse_filter = Control.MOUSE_FILTER_PASS
	center_container.add_child(canvas)

	scroll.add_child(center_container)
	page_container.add_child(scroll) # Add to our new container node

	# Add the layout tag entry into our visual TabBar header
	tab_bar.add_tab(page.page_name.value)
	var tab_index: int = tab_bar.get_tab_count() - 1

	var was_dirty: bool = page.canvas.is_dirty.value
	canvas.load_page(page)
	page.canvas.is_dirty.value = was_dirty
	var update_title: Callable = func(_origin: Reactive) -> void: _update_canvas_title(page)
	var name_callback: Callable = page.page_name.connect_self_changed(update_title)
	var dirty_callback: Callable = page.canvas.is_dirty.connect_self_changed(update_title)
	scroll.tree_exiting.connect(
		func() -> void:
			if page.page_name.reactive_changed.is_connected(name_callback):
				page.page_name.reactive_changed.disconnect(name_callback)
			if page.canvas.is_dirty.reactive_changed.is_connected(dirty_callback):
				page.canvas.is_dirty.reactive_changed.disconnect(dirty_callback)
	)

	tab_bar.current_tab = tab_index
	current_tab = tab_index
	show()
	_update_canvas_title(page)

	if needs_mobile_size:
		var update_size: Callable = _initialize_mobile_canvas_size.bind(scroll, page)
		scroll.visibility_changed.connect(update_size)
		scroll.resized.connect(update_size)
		_initialize_mobile_canvas_size(scroll, page)

func _initialize_mobile_canvas_size(scroll: ScrollContainer, page: ReactivePage) -> void:
	if not scroll.is_visible_in_tree():
		return

	# Wait until container layout has settled.
	await get_tree().process_frame
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
		return

	var update_size: Callable = _initialize_mobile_canvas_size.bind(scroll, page)
	if page.canvas.size.value.x > 0 and page.canvas.size.value.y > 0:
		if scroll.visibility_changed.is_connected(update_size):
			scroll.visibility_changed.disconnect(update_size)
		if scroll.resized.is_connected(update_size):
			scroll.resized.disconnect(update_size)
		return

	var panel: StyleBox = scroll.get_theme_stylebox("panel")
	var available_size: Vector2 = scroll.size - panel.get_minimum_size()
	if available_size.x < 1.0 or available_size.y < 1.0:
		return

	var was_dirty: bool = page.canvas.is_dirty.value
	page.canvas.size.value = Vector2i(available_size.floor())
	page.canvas.is_dirty.value = was_dirty
	if scroll.visibility_changed.is_connected(update_size):
		scroll.visibility_changed.disconnect(update_size)
	if scroll.resized.is_connected(update_size):
		scroll.resized.disconnect(update_size)

func _update_visible_page() -> void:
	for i: int in range(page_container.get_child_count()):
		var child: Control = page_container.get_child(i) as Control
		if child:
			child.visible = (i == current_tab)

# ── Internal Helpers ──────────────────────────────────────────────────────────

func _get_current_page_id() -> String:
	if tab_bar.get_tab_count() == 0 or current_tab >= page_container.get_child_count():
		return ""
	var container: Node = page_container.get_child(current_tab)
	if container.has_meta(META_PAGE_ID):
		return container.get_meta(META_PAGE_ID)
	return ""

func _find_tab_index_by_page_id(page_id: String) -> int:
	for i: int in range(page_container.get_child_count()):
		var tab: Node = page_container.get_child(i)
		if tab.is_queued_for_deletion():
			continue
		if tab.has_meta(META_PAGE_ID) and tab.get_meta(META_PAGE_ID) == page_id:
			return i
	return -1

# ── Dirty Indicator ───────────────────────────────────────────────────────────

func _update_canvas_title(page: ReactivePage) -> void:
	var tab_index: int = _find_tab_index_by_page_id(page.page_id.value)
	if tab_index < 0 or tab_index >= tab_bar.tab_count:
		return

	tab_bar.set_tab_title(tab_index, page.page_name.value + (" *" if page.canvas.is_dirty.value else ""))
	open_canvases_changed.emit()
