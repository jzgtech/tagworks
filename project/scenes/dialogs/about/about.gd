extends Window

const NOTICE_FILES: Dictionary = {
	"Godot OPC UA GDExtension": "res://addons/godot_opcua/LICENSE",
	"Godot OPC UA third-party notices": "res://addons/godot_opcua/THIRD_PARTY_LICENSES.md",
}
const WEBSITE_URL: String = "https://tagworks.jzgtech.com"
const BROWSER_HORIZONTAL_MIN_WIDTH: float = 520.0

@onready var _content: VBoxContainer = %Content
@onready var _app_name: Label = %AppName
@onready var _subtitle: Label = %Subtitle
@onready var _browser: BoxContainer = %Browser
@onready var _website: LinkButton = %Website
@onready var _website_status: Label = %WebsiteStatus
@onready var _search: LineEdit = %Search
@onready var _components: ItemList = %Components
@onready var _notice_title: Label = %NoticeTitle
@onready var _notice_text: RichTextLabel = %NoticeText
@onready var _copy_button: Button = %CopyNotice
@onready var _copy_status: Label = %CopyStatus

var _notices: Dictionary[String, String] = {}
var _selected_component: String = "Godot Engine"

func _ready() -> void:
	theme = preload("res://resources/dark_theme.tres") if DisplayServer.is_dark_mode() else preload("res://resources/light_theme.tres")
	_app_name.text = ProjectSettings.get_setting("application/config/name", "TagWorks")
	var app_version: String = ProjectSettings.get_setting("application/config/version", "")
	_subtitle.text = "Powered by Godot %s" % Engine.get_version_info()["string"]
	if not app_version.strip_edges().is_empty():
		_subtitle.text = "Version %s  |  %s" % [app_version, _subtitle.text]
	_search.text_changed.connect(_filter_components)
	_components.item_selected.connect(_select_component)
	_copy_button.pressed.connect(_copy_notice)
	_website.pressed.connect(_open_website)
	%CloseButton.pressed.connect(func() -> void: close_requested.emit())
	_content.resized.connect(_update_browser_layout)
	_load_notices()
	_filter_components("")
	_update_browser_layout.call_deferred()

func _update_browser_layout() -> void:
	var vertical: bool = _content.size.x < BROWSER_HORIZONTAL_MIN_WIDTH
	_browser.vertical = vertical
	_components.custom_minimum_size = Vector2(0, 90) if vertical else Vector2(180, 0)
	_components.size_flags_vertical = Control.SIZE_FILL if vertical else Control.SIZE_EXPAND_FILL

func _open_website() -> void:
	var result: Error = OS.shell_open(WEBSITE_URL)
	if result != OK:
		_website_status.text = "Unable to open the website: %s" % error_string(result)
		_website_status.show()
		push_warning(_website_status.text)
	else:
		_website_status.hide()

func _load_notices() -> void:
	var license_texts: Dictionary = Engine.get_license_info()
	for component: Dictionary in Engine.get_copyright_info():
		_notices[component["name"]] = _component_notice(component, license_texts)
	_notices["Godot Engine"] = Engine.get_license_text()
	for name: String in NOTICE_FILES:
		var file: FileAccess = FileAccess.open(NOTICE_FILES[name], FileAccess.READ)
		if file == null:
			var message: String = "Unable to load %s: %s" % [name, error_string(FileAccess.get_open_error())]
			push_error(message)
			_notices[name] = message
		else:
			_notices[name] = file.get_as_text()

func _component_notice(component: Dictionary, license_texts: Dictionary) -> String:
	var sections: PackedStringArray = [String(component["name"])]
	var used_licenses: Dictionary[String, bool] = {}
	for part: Dictionary in component["parts"]:
		sections.append("")
		for holder: String in part["copyright"]:
			sections.append("Copyright " + holder)
		var expression: String = part["license"]
		sections.append("License: " + expression)
		for identifier: String in expression.replace("(", " ").replace(")", " ").split(" ", false):
			if identifier.to_lower() in ["and", "or"]:
				continue
			if license_texts.has(identifier):
				used_licenses[identifier] = true
			else:
				var message: String = "License text unavailable for '%s' in '%s'." % [identifier, component["name"]]
				push_error(message)
				sections.append(message)
	for identifier: String in used_licenses:
		sections.append("\n%s\n\n%s" % [identifier, license_texts[identifier]])
	return "\n".join(sections)

func _filter_components(query: String) -> void:
	_components.clear()
	_copy_status.text = ""
	var names: Array[String] = _notices.keys()
	names.sort()
	var selected_index: int = -1
	var filter: String = query.strip_edges().to_lower()
	for name: String in names:
		if not filter.is_empty() and not name.to_lower().contains(filter):
			continue
		var index: int = _components.add_item(name)
		if name == _selected_component:
			selected_index = index
	if _components.item_count == 0:
		_notice_title.text = "No matching components"
		_notice_text.text = "No components match your search."
		_copy_button.disabled = true
		return
	if selected_index < 0:
		selected_index = 0
	_components.select(selected_index)
	_select_component(selected_index)

func _select_component(index: int) -> void:
	_selected_component = _components.get_item_text(index)
	_notice_title.text = _selected_component
	_notice_text.text = _notices[_selected_component]
	_notice_text.scroll_to_line(0)
	_copy_button.disabled = false
	_copy_status.text = ""

func _copy_notice() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_copy_status.text = "Clipboard unavailable on this platform."
		push_warning(_copy_status.text)
		return
	DisplayServer.clipboard_set(_notice_text.get_parsed_text())
	_copy_status.text = "Notice copied."
