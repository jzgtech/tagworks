extends Node

var _failures: int = 0
var _close_requested: bool = false

func _ready() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	var scene: PackedScene = load("res://scenes/dialogs/about/about.tscn")
	var dialog: Window = scene.instantiate()
	get_tree().root.add_child(dialog)
	var search: LineEdit = dialog.get_node("%Search")
	var components: ItemList = dialog.get_node("%Components")
	var title: Label = dialog.get_node("%NoticeTitle")
	var notice: RichTextLabel = dialog.get_node("%NoticeText")
	var copy: Button = dialog.get_node("%CopyNotice")
	var app_name: Label = dialog.get_node("%AppName")
	var subtitle: Label = dialog.get_node("%Subtitle")
	var tabs: TabContainer = dialog.get_node("%Tabs")
	var website: LinkButton = dialog.get_node("%Website")
	var content: VBoxContainer = dialog.get_node("%Content")
	var browser: BoxContainer = dialog.get_node("%Browser")

	_check(app_name.text == ProjectSettings.get_setting("application/config/name")
		and subtitle.text.contains(String(ProjectSettings.get_setting("application/config/version")))
		and subtitle.text.contains(String(Engine.get_version_info()["string"])),
		"About shows the application name and version and the running Godot version")
	_check(tabs.get_tab_count() == 3 and tabs.get_tab_title(0) == "About"
		and tabs.get_tab_title(1) == "Credits" and tabs.get_tab_title(2) == "Licenses",
		"About provides overview, credits and license tabs")
	_check(website.text == "tagworks.jzgtech.com"
		and website.pressed.is_connected(Callable(dialog, "_open_website")),
		"The website link is connected")
	content.size.x = 320
	content.resized.emit()
	_check(browser.vertical and components.custom_minimum_size.x == 0,
		"The license browser stacks at mobile widths")
	content.size.x = 640
	content.resized.emit()
	_check(not browser.vertical and components.custom_minimum_size.x == 180,
		"The license browser displays columns at wider widths")

	var presets: ConfigFile = ConfigFile.new()
	var presets_error: Error = presets.load("res://export_presets.cfg")
	_check(presets_error == OK, "Export presets can be read")
	if presets_error == OK:
		var preset_count: int = 0
		for section: String in presets.get_sections():
			if not section.begins_with("preset.") or section.ends_with(".options"):
				continue
			preset_count += 1
			var includes: PackedStringArray = String(presets.get_value(section, "include_filter", "")).split(",")
			_check("addons/godot_opcua/LICENSE" in includes
				and "addons/godot_opcua/THIRD_PARTY_LICENSES.md" in includes,
				"%s includes the OPC UA license files" % section)
		_check(preset_count > 0, "At least one export preset was checked")
	_check(title.text == "Godot Engine" and notice.text == Engine.get_license_text(),
		"Godot's full license is selected by default")
	_check(notice.selection_enabled and not notice.bbcode_enabled,
		"License text is selectable and not interpreted as markup")

	var license_texts: Dictionary = Engine.get_license_info()
	var checked_component: bool = false
	for component: Dictionary in Engine.get_copyright_info():
		if component["name"] == "Godot Engine" or component["parts"].is_empty():
			continue
		search.text = String(component["name"])
		search.text_changed.emit(search.text)
		for index: int in range(components.item_count):
			if components.get_item_text(index) == component["name"]:
				components.item_selected.emit(index)
				break
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				_check(notice.text.contains(holder), "Engine component copyright is preserved")
			for identifier: String in String(part["license"]).replace("(", " ").replace(")", " ").split(" ", false):
				if identifier.to_lower() not in ["and", "or"] and license_texts.has(identifier):
					_check(notice.text.contains(license_texts[identifier]),
						"Engine component license text is included")
		checked_component = true
		break
	_check(checked_component, "An engine component notice was tested")

	search.text = "  GODOT OPC UA GDEXTENSION  "
	search.text_changed.emit(search.text)
	_check(components.item_count == 1 and title.text == "Godot OPC UA GDExtension",
		"Search ignores case and surrounding whitespace")
	_check(notice.text == FileAccess.get_file_as_string("res://addons/godot_opcua/LICENSE"),
		"The extension's full license is displayed")

	search.text = "third-party notices"
	search.text_changed.emit(search.text)
	_check(components.item_count == 1 and notice.text == FileAccess.get_file_as_string(
		"res://addons/godot_opcua/THIRD_PARTY_LICENSES.md"), "Third-party notices are displayed")

	search.text = "no-such-component"
	search.text_changed.emit(search.text)
	_check(components.item_count == 0 and copy.disabled and title.text == "No matching components",
		"Search with no matches shows an empty state and disables copying")
	search.text = ""
	search.text_changed.emit(search.text)
	_check(not copy.disabled, "Clearing the search restores the notice browser")

	dialog.close_requested.connect(func() -> void: _close_requested = true)
	var close: Button = dialog.get_node("%CloseButton")
	close.pressed.emit()
	_check(_close_requested, "The close button requests that the window be closed")
	dialog.queue_free()
	if _failures == 0:
		print("About dialog tests passed.")
	get_tree().quit(0 if _failures == 0 else 1)
