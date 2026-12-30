extends Node

var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	BreakpointManager.current_breakpoint = BreakpointManager.Breakpoint.Mobile

	var host: Control = Control.new()
	host.size = Vector2(320, 400)
	host.hide()
	add_child(host)

	var container: CanvasContainer = load("res://scenes/canvas_container/canvas_container.tscn").instantiate()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(container)
	_check(container.tab_bar.visible, "The shared canvas container retains its desktop tabs")

	var page: ReactivePage = ReactivePage.create("Mobile")
	container._create_tab_for_page(page)
	var scroll: ScrollContainer = container.page_container.get_child(0)
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.set_content_margin_all(6)
	scroll.add_theme_stylebox_override("panel", panel)
	await get_tree().process_frame
	_check(page.canvas.size.value == Vector2i.ZERO, "A hidden canvas waits for its actual viewport")

	host.show()
	for i: int in 4:
		await get_tree().process_frame

	var available: Vector2i = Vector2i((scroll.size - panel.get_minimum_size()).floor())
	_check(page.canvas.size.value == available, "Mobile canvas fits the scroll viewport including panel margins")
	_check(not scroll.get_h_scroll_bar().visible and not scroll.get_v_scroll_bar().visible,
		"A new mobile canvas does not require scrollbars")

	var saved_page: ReactivePage = ReactivePage.create("Saved")
	saved_page.canvas.size.value = Vector2i(800, 800)
	container._create_tab_for_page(saved_page)
	for i: int in 4:
		await get_tree().process_frame
	var saved_scroll: ScrollContainer = container.page_container.get_child(1)
	_check(saved_page.canvas.size.value == Vector2i(800, 800), "Saved canvas sizes remain unchanged")
	_check(saved_scroll.get_h_scroll_bar().visible and saved_scroll.get_v_scroll_bar().visible,
		"An oversized canvas remains scrollable")

	SignalLogger._poll_late_connections()
	host.queue_free()
	await get_tree().process_frame

	var mobile: Control = load("res://scenes/main/main_mobile.tscn").instantiate()
	mobile.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mobile.size = Vector2(320, 640)
	add_child(mobile)
	var main_tabs: TabContainer = mobile.get_node("%TabContainer")
	var project_tab: NavTabButton = mobile.get_node("%ProjectTab")
	var canvas_tab: NavTabButton = mobile.get_node("%CanvasTab")
	var inspector_tab: NavTabButton = mobile.get_node("%InspectorTab")
	var more_button: NavTabButton = mobile.get_node("%MoreButton")
	var menu_button: MenuButton = mobile.get_node("%MenuBar/MenuButton")
	_check(not project_tab.visible and not inspector_tab.visible and canvas_tab.button_pressed
		and main_tabs.current_tab == 1, "Only the canvas tab is available without a project")
	var indicator: PanelContainer = mobile.get_node("%MenuBar/EditingIndicator")
	var done: Button = mobile.get_node("%MenuBar/EditModeButton")
	_check(not indicator.visible and not done.visible, "Edit controls are hidden in view mode")
	AppState.new_project()
	_check(indicator.visible and done.visible, "Edit controls reflect the initial project edit state")
	_check(project_tab.visible and inspector_tab.visible and canvas_tab.label_text == "Editor",
		"Project and inspector navigation appears when a project is loaded")
	project_tab.button_pressed = true
	project_tab.pressed.emit()
	_check(main_tabs.current_tab == 0 and project_tab.button_pressed and not canvas_tab.button_pressed,
		"Project navigation selects its tab and clears the previous selection")
	var project_label: Label = project_tab.get_node("MarginContainer/VBoxContainer/Label")
	var canvas_label: Label = canvas_tab.get_node("MarginContainer/VBoxContainer/Label")
	_check(project_label.label_settings.font_color == project_tab.get_theme_color("active_label", "NavTabButton")
		and canvas_label.label_settings.font_color == canvas_tab.get_theme_color("inactive_label", "NavTabButton"),
		"Navigation label colors follow the selection independently")
	project_tab.button_pressed = false
	project_tab.pressed.emit()
	_check(main_tabs.current_tab == 0 and project_tab.button_pressed,
		"Pressing the selected tab keeps it selected")
	inspector_tab.button_pressed = true
	inspector_tab.pressed.emit()
	_check(main_tabs.current_tab == 2 and inspector_tab.button_pressed and not project_tab.button_pressed,
		"Inspector navigation selects its tab")
	main_tabs.current_tab = 0
	_check(project_tab.button_pressed and not inspector_tab.button_pressed,
		"Programmatic tab changes update the navigation selection")
	more_button.pressed.emit()
	var mobile_menu: MenuBarMobile = mobile.get_node("%MenuBar")
	_check(mobile_menu.is_popup_open() and main_tabs.current_tab == 0 and project_tab.button_pressed,
		"More opens the menu without changing the selected tab")
	menu_button.get_popup().hide()
	var mobile_page: ReactivePage = ReactivePage.create("Mobile project")
	AppState.current_project.add_page(mobile_page)
	AppState.active_page.value = mobile_page
	for i: int in 6:
		await get_tree().process_frame

	var page_tree: Tree = mobile.get_node("%PageContainer/PagesPanel").get_node("%PageTree")
	var page_item: TreeItem = page_tree.get_root().get_first_child()
	var add_icon: ThemedTexture = page_tree.get("icon_add")
	var delete_icon: ThemedTexture = page_tree.get("icon_delete")
	var edit_icon: ThemedTexture = page_tree.get("icon_edit")
	var test_add: ThemedTexture = add_icon.duplicate() as ThemedTexture
	var test_delete: ThemedTexture = delete_icon.duplicate() as ThemedTexture
	var test_edit: ThemedTexture = edit_icon.duplicate() as ThemedTexture
	test_add.role = ThemedIcon.IconRole.PRIMARY
	test_delete.role = ThemedIcon.IconRole.DANGER
	test_edit.role = ThemedIcon.IconRole.ACCENT
	page_tree.set("icon_add", test_add)
	page_tree.set("icon_delete", test_delete)
	page_tree.set("icon_edit", test_edit)
	AppState.edit_mode.value = true
	page_item.select(0)
	page_tree.call("_on_item_selected")
	_check(page_item.get_button_count(0) == 3
		and page_item.get_button_id(0, 0) == 5
		and page_item.get_button_id(0, 1) == 10
		and page_item.get_button_id(0, 2) == 15
		and page_item.get_button_color(0, 0) == test_add.get_color(page_tree)
		and page_item.get_button_color(0, 1) == test_delete.get_color(page_tree)
		and page_item.get_button_color(0, 2) == test_edit.get_color(page_tree),
		"Selected page buttons use their own themed colors")
	page_tree.set("icon_add", null)
	page_tree.call("_on_item_selected")
	_check(page_item.get_button_count(0) == 2
		and page_item.get_button_by_id(0, 5) == -1
		and page_item.get_button_id(0, 0) == 10
		and page_item.get_button_id(0, 1) == 15
		and page_item.get_button_color(0, 0) == test_delete.get_color(page_tree)
		and page_item.get_button_color(0, 1) == test_edit.get_color(page_tree),
		"Page button colors remain correct when an earlier icon is absent")
	page_tree.set("icon_add", add_icon)
	page_tree.set("icon_delete", delete_icon)
	page_tree.set("icon_edit", edit_icon)
	AppState.edit_mode.value = false

	canvas_tab.button_pressed = true
	canvas_tab.pressed.emit()
	_check(main_tabs.current_tab == 1 and canvas_tab.button_pressed and not project_tab.button_pressed,
		"Canvas navigation selects its tab")
	for i: int in 6:
		await get_tree().process_frame
	var mobile_container: CanvasContainer = main_tabs.get_node("CanvasContainer")
	var selector: OptionButton = mobile.get_node("%CanvasSelector")
	var close_canvas: Button = mobile.get_node("%CloseCanvasButton")
	var mobile_scroll: ScrollContainer = mobile_container.page_container.get_child(0)
	var mobile_panel: StyleBox = mobile_scroll.get_theme_stylebox("panel")
	var mobile_available: Vector2i = Vector2i((mobile_scroll.size - mobile_panel.get_minimum_size()).floor())
	_check(not mobile_container.tab_bar.visible and selector.is_visible_in_tree()
		and selector.item_count == 1 and selector.get_item_text(0) == "Mobile project",
		"The mobile header shows a canvas selector instead of tabs")
	_check(mobile_page.canvas.size.value == mobile_available, "Preset %s must match mobile editor viewport %s" % [
		mobile_page.canvas.size.value, mobile_available
	])
	_check(not mobile_scroll.get_h_scroll_bar().visible and not mobile_scroll.get_v_scroll_bar().visible,
		"The mobile editor preset does not cause scrollbars")

	AppState.edit_mode.value = true
	var actions: Control = mobile.get_node("%EditorActions")
	var sheet: Control = mobile.get_node("%EditorSheet")
	var sheet_content: Control = mobile.get_node("%SheetContent")
	var palette: WidgetPalette = mobile.get_node("%WidgetPalette")
	var properties: PropertyPanel = mobile.get_node("%PropertyPanel")
	var properties_button: Button = mobile.get_node("%WidgetPropertiesButton")
	_check(actions.visible and properties_button.disabled,
		"Editor actions are visible in edit mode and properties require a selection")
	var add_button: Button = mobile.get_node("%AddWidgetButton")
	add_button.pressed.emit()
	_check(sheet.visible and palette.get_parent() == sheet_content and main_tabs.current_tab == 1,
		"Add opens the existing palette over the canvas")
	var expand_button: Button = mobile.get_node("%ExpandSheetButton")
	var half_height: float = sheet.size.y
	expand_button.pressed.emit()
	_check(sheet.size.y > half_height, "The editor sheet can be expanded")
	var label_index: int = -1
	for index: int in palette._filtered_descriptors.size():
		if palette._filtered_descriptors[index].id == "com.jzgtech.label":
			label_index = index
			break
	_check(label_index >= 0, "The built-in label is available in the palette")
	if label_index >= 0:
		palette.palette_list.item_selected.emit(label_index)
		_check(not sheet.visible and palette.get_parent() == mobile.get_node("%InspectorContainer")
			and mobile_page.canvas.widgets.size() == 1,
			"Choosing a widget adds it to the active canvas and closes the palette")
		for i: int in 2:
			await get_tree().process_frame
		var selected_widget: ReactiveWidget = mobile_page.canvas.widgets.get_at(0) as ReactiveWidget
		AppState.selected_widgets.value = [selected_widget]
		_check(not properties_button.disabled, "Selecting a widget enables properties")
		properties_button.pressed.emit()
		_check(sheet.visible and properties.get_parent() == sheet_content
			and AppState.selected_widgets.get_at(0) == selected_widget,
			"Properties open over the canvas without clearing the selection")
		for i: int in 2:
			await get_tree().process_frame
		var inspector_slot: Control = properties.get_node("%ContentSlot")
		var inspector: Node = inspector_slot.get_child(0)
		var text_editor: DynamicFieldEditor = inspector.get_node("%TextDynamicFieldEditor")
		text_editor._on_constant_changed("Edited in sheet")
		var text_field: ReactiveDynamicField = selected_widget.properties.value["text"] as ReactiveDynamicField
		_check(text_field.constant_value.value == "Edited in sheet",
			"The reparented inspector remains bound to the selected widget")
		var close_sheet: Button = mobile.get_node("%CloseSheetButton")
		close_sheet.pressed.emit()
		_check(not sheet.visible and properties.get_parent() == mobile.get_node("%InspectorContainer")
			and AppState.selected_widgets.get_at(0) == selected_widget,
			"Closing properties restores the inspector and preserves the selection")
	add_button.pressed.emit()
	main_tabs.current_tab = 0
	_check(not sheet.visible and palette.get_parent() == mobile.get_node("%InspectorContainer"),
		"Leaving the editor closes the sheet and restores the palette")
	main_tabs.current_tab = 1
	IntentBus.show_widget_palette_requested.emit()
	_check(sheet.visible, "The canvas add-widget action opens the mobile palette")
	AppState.edit_mode.value = false
	_check(not sheet.visible and not actions.visible
		and palette.get_parent() == mobile.get_node("%InspectorContainer"),
		"Leaving edit mode closes the sheet and hides editor actions")

	var long_page: ReactivePage = ReactivePage.create("A very long canvas page name")
	AppState.current_project.add_page(long_page)
	AppState.active_page.value = long_page
	for i: int in 4:
		await get_tree().process_frame
	_check(selector.item_count == 2 and selector.selected == 1
		and selector.get_item_text(1) == long_page.page_name.value,
		"Opening a canvas adds it to the selector and selects it")
	selector.select(0)
	selector.item_selected.emit(0)
	_check(AppState.active_page.value == mobile_page and mobile_container.current_tab == 0,
		"Selecting an open canvas displays it")
	long_page.page_name.value = "Renamed canvas with a very long name that needs clipping"
	long_page.canvas.is_dirty.value = true
	_check(selector.get_item_text(1) == long_page.page_name.value + " *",
		"The selector reflects canvas renames and unsaved changes")
	selector.select(1)
	selector.item_selected.emit(1)
	_check(AppState.active_page.value == long_page and mobile_container.current_tab == 1,
		"Selecting another canvas displays it")
	AppState.edit_mode.value = true
	for i: int in 2:
		await get_tree().process_frame
	_check(indicator.visible and done.visible, "Edit controls appear when edit mode is enabled")
	var original_locale: String = TranslationServer.get_locale()
	for locale: String in ["en", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for i: int in 2:
			await get_tree().process_frame
		_check(TranslationServer.translate("MOBILE_EDITING") != "MOBILE_EDITING"
			and TranslationServer.translate("MOBILE_EDITING_DONE") != "MOBILE_EDITING_DONE"
			and TranslationServer.translate("MOBILE_SELECT_CANVAS") != "MOBILE_SELECT_CANVAS"
			and TranslationServer.translate("MOBILE_CLOSE_CANVAS") != "MOBILE_CLOSE_CANVAS",
			"Edit controls are translated in %s" % locale)
		_check(indicator.get_global_rect().end.x <= done.get_global_rect().position.x
			and done.get_global_rect().end.x <= menu_button.get_global_rect().position.x,
			"Edit controls and menu do not overlap in %s" % locale)
		_check(menu_button.get_global_rect().end.x <= mobile.get_global_rect().end.x,
			"Edit controls and menu fit the mobile toolbar in %s" % locale)
		_check(mobile.size.x <= 320.0, "Mobile layout fits a 320-pixel screen in %s (width %s)" % [locale, mobile.size.x])
		_check(selector.is_visible_in_tree() and selector.size.x > 0
			and selector.get_global_rect().end.x <= close_canvas.get_global_rect().position.x
			and close_canvas.get_global_rect().end.x <= indicator.get_global_rect().position.x,
			"Canvas selector and close action do not overlap the edit controls in %s" % locale)
	TranslationServer.set_locale(original_locale)
	done.pressed.emit()
	_check(not AppState.edit_mode.value and not indicator.visible and not done.visible,
		"Done exits edit mode and hides the edit controls")
	_check(canvas_tab.label_text == "Runtime", "Canvas navigation reflects view mode")
	var edit_menu: PopupMenu = menu_button.get_popup().get_node("EditMenu")
	var edit_index: int = edit_menu.get_item_index(MenuActions.EditAction.EDIT_MODE)
	_check(edit_menu.get_item_text(edit_index) == "Enter Edit Mode", "The menu reflects view mode after Done")
	MenuActions.handle_edit_action(MenuActions.EditAction.EDIT_MODE)
	_check(AppState.edit_mode.value and indicator.visible and done.visible,
		"The menu can enter edit mode again")
	_check(edit_menu.get_item_text(edit_index) == "Exit Edit Mode", "The menu reflects edit mode")

	AppState.current_project.project_name.value = "A very long project name that should not push the toolbar offscreen"
	AppState.edit_mode.value = false
	AppState.edit_mode.value = true
	main_tabs.current_tab = 0
	for i: int in 4:
		await get_tree().process_frame
	_check(not selector.is_visible_in_tree() and mobile.get_node("%ProjectLabel").visible,
		"The project name replaces the canvas selector outside the editor")
	_check(indicator.visible and done.visible, "Edit controls remain available on the project tab")
	_check(mobile.size.x <= 320.0 and menu_button.get_global_rect().end.x <= mobile.get_global_rect().end.x,
		"A long project title does not push the toolbar offscreen")

	main_tabs.current_tab = 1
	AppState.runtime_only.value = true
	_check(main_tabs.is_tab_hidden(main_tabs.get_tab_idx_from_control(mobile.get_node("%InspectorContainer")))
		and not inspector_tab.visible and main_tabs.current_tab == 1,
		"Runtime-only mode hides inspector navigation without switching away from the canvas")
	AppState.runtime_only.value = false
	inspector_tab.button_pressed = true
	inspector_tab.pressed.emit()
	AppState.runtime_only.value = true
	_check(main_tabs.current_tab == 1 and canvas_tab.button_pressed and not inspector_tab.visible,
		"Hiding the selected inspector switches navigation to the canvas")
	AppState.runtime_only.value = false
	for i: int in 2:
		await get_tree().process_frame
	close_canvas.pressed.emit()
	for i: int in 2:
		await get_tree().process_frame
	_check(selector.item_count == 1 and selector.selected == 0 and AppState.active_page.value == mobile_page,
		"Closing the selected canvas activates the remaining canvas")
	close_canvas.pressed.emit()
	for i: int in 2:
		await get_tree().process_frame
	_check(selector.item_count == 0 and AppState.active_page.value == null
		and mobile.get_node("%ProjectLabel").visible,
		"Closing the last canvas restores the project name")

	var parent_page: ReactivePage = ReactivePage.create("Parent")
	var child_page: ReactivePage = ReactivePage.create("Child")
	var third_page: ReactivePage = ReactivePage.create("Third")
	AppState.current_project.add_page(parent_page)
	parent_page.add_child_page(child_page)
	AppState.current_project.add_page(third_page)
	child_page.canvas.is_dirty.value = true
	AppState.active_page.value = parent_page
	AppState.active_page.value = child_page
	AppState.active_page.value = third_page
	_check(selector.item_count == 3 and selector.get_item_text(1) == "Child *",
		"Previously dirty canvases show their unsaved marker when opened")
	mobile_container._on_tab_close_pressed(0)
	_check(selector.item_count == 2 and selector.selected == 1 and AppState.active_page.value == third_page,
		"Closing an earlier inactive tab preserves the active canvas")
	child_page.page_name.value = "Renamed child"
	_check(selector.get_item_text(0) == "Renamed child *",
		"Canvas title updates follow their shifted index")
	AppState.current_project.move_page(child_page.page_id.value, null, -100)
	for i: int in 2:
		await get_tree().process_frame
	_check(selector.item_count == 2, "Moving a page keeps its canvas open")
	AppState.current_project.remove_page(child_page.page_id.value)
	for i: int in 2:
		await get_tree().process_frame
	_check(selector.item_count == 1 and AppState.active_page.value == third_page,
		"Deleting an inactive page closes its canvas")
	var nested_page: ReactivePage = ReactivePage.create("Nested")
	parent_page.add_child_page(nested_page)
	AppState.active_page.value = nested_page
	_check(selector.item_count == 2 and selector.selected == 1, "A nested page can be opened")
	AppState.current_project.remove_page(nested_page.page_id.value)
	for i: int in 2:
		await get_tree().process_frame
	_check(selector.item_count == 1 and AppState.active_page.value == third_page,
		"Deleting an active nested page selects the remaining canvas")

	mobile.queue_free()
	await get_tree().process_frame
	if _failures == 0:
		print("Mobile canvas size tests passed.")
	get_tree().quit(0 if _failures == 0 else 1)
