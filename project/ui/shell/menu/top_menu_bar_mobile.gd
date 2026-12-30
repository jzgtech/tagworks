class_name MenuBarMobile
extends HBoxContainer

signal popup_closed

@onready var _editing_indicator: PanelContainer = %EditingIndicator
@onready var _edit_mode_button: Button = %EditModeButton
@onready var _menu_button: MenuButton = %MenuButton

var _file_menu: PopupMenu
var _edit_menu: PopupMenu
var _server_menu: PopupMenu
var server_menu: PopupMenu:
    get: return _server_menu

func _ready() -> void:
    var root_menu: PopupMenu = _menu_button.get_popup()
    root_menu.popup_hide.connect(func() -> void: popup_closed.emit())

    _file_menu = _build_submenu(root_menu, "FileMenu")
    MenuActions.populate_popup(_file_menu, MenuActions.FILE_ITEMS)
    _file_menu.id_pressed.connect(MenuActions.handle_file_action)

    _edit_menu = _build_submenu(root_menu, "EditMenu")
    MenuActions.populate_popup(_edit_menu, MenuActions.EDIT_ITEMS)
    _edit_menu.id_pressed.connect(MenuActions.handle_edit_action)

    _server_menu = _build_submenu(root_menu, "ServerMenu")
    MenuActions.populate_popup(_server_menu, MenuActions.SERVER_ITEMS)
    _server_menu.id_pressed.connect(MenuActions.handle_server_action)

    root_menu.add_submenu_item("File", "FileMenu")
    root_menu.add_submenu_item("Edit", "EditMenu")
    root_menu.add_submenu_item("Server", "ServerMenu")

    if OS.get_name() != "macOS":
        var help_menu: PopupMenu = _build_submenu(root_menu, "HelpMenu")
        MenuActions.populate_popup(help_menu, MenuActions.HELP_ITEMS)
        help_menu.id_pressed.connect(MenuActions.handle_help_action)
        root_menu.add_submenu_item("Help", "HelpMenu")

    _menu_button.about_to_popup.connect(_position_root_menu)

    _edit_mode_button.pressed.connect(
        func() -> void:
            AppState.edit_mode.value = false
    )

    AppState.edit_mode.connect_self_changed(
        func(_edit_mode: ReactiveBool) -> void:
            _update_edit_mode()
    )
    _update_edit_mode()

func _update_edit_mode() -> void:
    _editing_indicator.visible = AppState.edit_mode.value
    _edit_mode_button.visible = AppState.edit_mode.value
    MenuActions.rebuild_edit_menu(_edit_menu)

func _build_submenu(parent: PopupMenu, node_name: String) -> PopupMenu:
    var submenu: PopupMenu = PopupMenu.new()
    submenu.name = node_name
    parent.add_child(submenu)
    return submenu

func menu_button_rect() -> Rect2:
    return _menu_button.get_global_rect()

func is_popup_open() -> bool:
    return _menu_button.get_popup().visible

func open_menu_above(anchor: Control) -> void:
    _position_menu(anchor, true)
    _menu_button.get_popup().popup()

func _position_root_menu() -> void:
    _position_menu(_menu_button, false)

func _position_menu(anchor: Control, above: bool) -> void:
    var popup: PopupMenu = _menu_button.get_popup()
    popup.reset_size()
    var popup_size: Vector2 = popup.size
    var btn_rect: Rect2 = anchor.get_global_rect()

    var target_pos: Vector2 = Vector2(
        btn_rect.position.x + btn_rect.size.x - popup_size.x,
        btn_rect.position.y - popup_size.y if above else btn_rect.position.y + btn_rect.size.y
    )

    var viewport_rect: Rect2 = get_viewport().get_visible_rect()
    target_pos.x = clamp(target_pos.x, viewport_rect.position.x + 8.0,
        viewport_rect.position.x + viewport_rect.size.x - popup_size.x - 8.0)
    target_pos.y = clamp(target_pos.y, viewport_rect.position.y + 8.0,
        viewport_rect.position.y + viewport_rect.size.y - popup_size.y - 8.0)

    popup.position = target_pos
