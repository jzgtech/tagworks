extends Control

const CANVAS_TAB_INDEX: int = 1

@onready var _project_label: Label        = %ProjectLabel
@onready var _canvas_tab_slot: HBoxContainer = %CanvasTabSlot
@onready var _canvas_selector: OptionButton = %CanvasSelector
@onready var _close_canvas_button: Button = %CloseCanvasButton
@onready var _canvas_container: CanvasContainer = (
	%TabContainer.get_node("CanvasContainer") as CanvasContainer
)
@onready var _menu_bar :  MenuBarMobile   = %MenuBar
@onready var _tab_container: TabContainer = %TabContainer
@onready var _project_tab: NavTabButton = %ProjectTab
@onready var _canvas_tab: NavTabButton = %CanvasTab
@onready var _inspector_tab: NavTabButton = %InspectorTab
@onready var _more_button: NavTabButton = %MoreButton
@onready var _nav_tabs: Array[NavTabButton] = [_project_tab, _canvas_tab, _inspector_tab]
@onready var _palette: WidgetPalette = %WidgetPalette
@onready var _property_panel: PropertyPanel = %PropertyPanel
@onready var _editor_overlay: Control = %EditorOverlay
@onready var _editor_actions: PanelContainer = %EditorActions
@onready var _properties_button: Button = %WidgetPropertiesButton
@onready var _editor_sheet: PanelContainer = %EditorSheet
@onready var _sheet_content: VBoxContainer = %SheetContent
@onready var _sheet_title: Label = %SheetTitle
@onready var _expand_sheet_button: Button = %ExpandSheetButton

@onready var page_container :            VSplitContainer       = %PageContainer
@onready var inspector_container :       VSplitContainer       = %InspectorContainer

var _sheet_panel: Control
var _sheet_expanded: bool = false
var _sheet_panel_vertical_flags: int
var _palette_minimum_size: Vector2
var active_theme : Theme
@onready var dark_theme : Theme = preload("res://resources/dark_theme.tres")
@onready var light_theme : Theme = preload("res://resources/light_theme.tres")

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_canvas_container.tab_bar.hide()
	_canvas_container.open_canvases_changed.connect(_refresh_canvas_selector)
	_canvas_selector.item_selected.connect(_canvas_container.select_open_canvas)
	_close_canvas_button.pressed.connect(_canvas_container.close_current_canvas)
	_refresh_canvas_selector()
	for index: int in _nav_tabs.size():
		_nav_tabs[index].pressed.connect(_select_nav_tab.bind(index))
	_more_button.pressed.connect(_menu_bar.open_menu_above.bind(_more_button))
	_palette_minimum_size = _palette.custom_minimum_size
	%AddWidgetButton.pressed.connect(_open_palette)
	_properties_button.pressed.connect(_open_properties)
	%CloseSheetButton.pressed.connect(_close_sheet)
	_expand_sheet_button.pressed.connect(_toggle_sheet_size)
	_palette.widget_chosen.connect(_on_widget_chosen)
	IntentBus.show_widget_palette_requested.connect(_open_palette)
	IntentBus.show_widget_properties_requested.connect(_open_properties)
	_canvas_container.resized.connect(_update_overlay_geometry)
	_editor_overlay.resized.connect(_update_overlay_geometry)
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	_connect_signals()

func _can_edit_canvas() -> bool:
	return _is_canvas_active() and AppState.edit_mode.value and not AppState.runtime_only.value

func _open_palette() -> void:
	_open_sheet(_palette, "MOBILE_ADD_WIDGET")

func _open_properties() -> void:
	if AppState.selected_widgets.size() == 1:
		_open_sheet(_property_panel, "MOBILE_PROPERTIES")

func _open_sheet(panel: Control, title: String) -> void:
	if not _can_edit_canvas():
		return
	_close_sheet()
	_sheet_panel = panel
	_sheet_panel_vertical_flags = panel.size_flags_vertical
	if panel == _palette:
		_palette.custom_minimum_size = Vector2.ZERO
		_palette.palette_list.deselect_all()
		_palette.select_on_single_tap = true
	panel.reparent(_sheet_content)
	if panel == _property_panel:
		_property_panel.refresh_inspector()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet_title.text = title
	_sheet_expanded = false
	_expand_sheet_button.text = "MOBILE_EXPAND"
	_editor_sheet.show()
	_editor_actions.hide()
	_update_overlay_geometry()

func _close_sheet() -> void:
	if _sheet_panel != null:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and _editor_sheet.is_ancestor_of(focused):
			focused.release_focus()
		_sheet_panel.reparent(inspector_container)
		if _sheet_panel == _property_panel:
			_property_panel.refresh_inspector()
		_sheet_panel.size_flags_vertical = _sheet_panel_vertical_flags
		inspector_container.move_child(_palette, 0)
		_palette.custom_minimum_size = _palette_minimum_size
		_palette.select_on_single_tap = false
		_sheet_panel = null
	_editor_sheet.hide()
	_editor_actions.visible = _can_edit_canvas()

func _on_widget_chosen() -> void:
	if _sheet_panel == _palette:
		_close_sheet()

func _toggle_sheet_size() -> void:
	_sheet_expanded = not _sheet_expanded
	_expand_sheet_button.text = "MOBILE_COLLAPSE" if _sheet_expanded else "MOBILE_EXPAND"
	_update_overlay_geometry()

func _on_gui_focus_changed(control: Control) -> void:
	if _sheet_panel != null and not _sheet_expanded and _editor_sheet.is_ancestor_of(control):
		if control is LineEdit or control is TextEdit:
			_toggle_sheet_size()

func _update_editor_controls() -> void:
	if not _can_edit_canvas() and _sheet_panel != null:
		_close_sheet()
	_editor_actions.visible = _can_edit_canvas() and _sheet_panel == null
	_properties_button.disabled = AppState.selected_widgets.size() != 1
	_update_overlay_geometry.call_deferred()

func _update_overlay_geometry() -> void:
	if not is_inside_tree() or not _is_canvas_active():
		return
	var canvas_rect: Rect2 = _canvas_container.get_global_rect()
	var origin: Vector2 = canvas_rect.position - _editor_overlay.get_global_rect().position
	_editor_actions.size = _editor_actions.get_combined_minimum_size()
	_editor_actions.position = origin + Vector2(
		maxf(0.0, canvas_rect.size.x - _editor_actions.size.x - 8.0), 8.0
	)
	var sheet_height: float = canvas_rect.size.y * (0.95 if _sheet_expanded else 0.5)
	_editor_sheet.position = origin + Vector2(0, canvas_rect.size.y - sheet_height)
	_editor_sheet.size = Vector2(canvas_rect.size.x, sheet_height)

func _select_nav_tab(index: int) -> void:
	if not _tab_container.is_tab_hidden(index):
		_tab_container.current_tab = index
	_sync_nav_tabs()

func _sync_nav_tabs() -> void:
	for index: int in _nav_tabs.size():
		_nav_tabs[index].button_pressed = index == _tab_container.current_tab

func _is_canvas_active() -> bool:
	return (
		_tab_container.current_tab == CANVAS_TAB_INDEX
		and AppState.current_project.is_loaded.value
		and AppState.active_page.value != null
	)

func _update_mobile_header() -> void:
	var canvas_active: bool = _is_canvas_active()
	_project_label.visible = not canvas_active
	_canvas_tab_slot.visible = canvas_active

func _refresh_canvas_selector() -> void:
	_canvas_selector.clear()
	for index: int in _canvas_container.tab_bar.tab_count:
		_canvas_selector.add_item(_canvas_container.tab_bar.get_tab_title(index))
	var selected: int = _canvas_container.tab_bar.current_tab
	if selected >= 0 and selected < _canvas_selector.item_count:
		_canvas_selector.select(selected)

func _connect_signals() -> void:
	# ── System ────────────────────────────────────────────────────────────────
	DisplayServer.set_system_theme_change_callback(_on_os_theme_changed)
	_on_os_theme_changed()

	_tab_container.tab_changed.connect(
		func(_index: int) -> void:
			_sync_nav_tabs()
			_update_editor_controls()
			_update_mobile_header.call_deferred()
	)

	# ── Server registry ────────────────────────────────────────────────────────
	AppState.current_project.opc_ua_servers.connect_self_changed(
		func(_origin: Reactive) -> void:
			_rebuild_server_menu()
	)
	AppState.active_page.connect_self_changed(
		func(_origin: Reactive) -> void:
			if _sheet_panel != null:
				_close_sheet()
			_update_mobile_header()
			_update_editor_controls()
	)
	AppState.selected_widgets.connect_self_changed(
		func(_origin: Reactive) -> void:
			_update_editor_controls()
	)

	# ── AppState (named handlers so we can call them directly) ────────────────

	# UI visibility depends on BOTH runtime_only and is_loaded — a single
	# handler keeps the combined rule consistent regardless of which one
	# changes.
	AppState.runtime_only.connect_self_changed(_sync_state)
	AppState.current_project.is_loaded.connect_self_changed(_sync_state)
	AppState.edit_mode.connect_self_changed(_sync_state)

	# ── Sync current state ─────────────────────────────────────────────────────
	# connect_self_changed only fires on FUTURE changes. If the project was
	# created/opened by the splash screen before this scene existed, we must
	# manually apply the current values now, or the UI stays stale.
	_sync_state()

func _sync_state(_origin: Reactive = null) -> void:
	_project_label.text = AppState.current_project.project_name.value
	var canvas_title: String = "Editor" if AppState.edit_mode.value else "Runtime"
	_tab_container.set_tab_title(CANVAS_TAB_INDEX, canvas_title)
	_canvas_tab.label_text = canvas_title
	_update_ui_visibility()
	_rebuild_server_menu()

func _rebuild_server_menu() -> void:
	MenuActions.rebuild_server_menu(_menu_bar.server_menu)

## Keeps mobile shell visibility and edit styling in sync with application state.
func _update_ui_visibility(_origin: Reactive = null) -> void:
	var runtime_only: bool = AppState.runtime_only.value
	var is_loaded: bool = AppState.current_project.is_loaded.value

	var inspector_hidden: bool = not is_loaded or runtime_only
	var project_hidden: bool = not is_loaded
	if (_tab_container.current_tab == 0 and project_hidden
			or _tab_container.current_tab == 2 and inspector_hidden):
		_tab_container.current_tab = CANVAS_TAB_INDEX
	_tab_container.set_tab_hidden(_tab_container.get_tab_idx_from_control(inspector_container), inspector_hidden)
	_tab_container.set_tab_hidden(_tab_container.get_tab_idx_from_control(page_container), project_hidden)
	_project_tab.visible = not project_hidden
	_inspector_tab.visible = not inspector_hidden
	_sync_nav_tabs()
	_update_mobile_header()
	_update_editor_controls()

# ── System ────────────────────────────────────────────────────────────────────
func _on_os_theme_changed() -> void:
	theme = dark_theme if DisplayServer.is_dark_mode() else light_theme
