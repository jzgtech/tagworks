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

@onready var page_container :            VSplitContainer       = %PageContainer
@onready var inspector_container :       VSplitContainer       = %InspectorContainer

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
	_connect_signals()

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
			_update_mobile_header.call_deferred()
	)

	# ── Server registry ────────────────────────────────────────────────────────
	AppState.current_project.opc_ua_servers.connect_self_changed(
		func(_origin: Reactive) -> void:
			_rebuild_server_menu()
	)
	AppState.active_page.connect_self_changed(
		func(_origin: Reactive) -> void:
			_update_mobile_header()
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

# ── System ────────────────────────────────────────────────────────────────────
func _on_os_theme_changed() -> void:
	theme = dark_theme if DisplayServer.is_dark_mode() else light_theme
