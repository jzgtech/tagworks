extends Tree

const BUTTON_ID_ADD:    int = 5
const BUTTON_ID_DELETE: int = 10
const BUTTON_ID_EDIT:   int = 15

@export var icon_add: ThemedTexture
@export var icon_delete: ThemedTexture
@export var icon_edit: ThemedTexture

var hovered_item: TreeItem = null
var selected_item: TreeItem = null
var placeholder: PlaceholderTexture2D = PlaceholderTexture2D.new()

func _ready() -> void:
	placeholder.size = Vector2(16, 16)
	
	set_process_input(true)
	button_clicked.connect(_on_button_clicked)
	item_selected.connect(_on_item_selected)
	mouse_exited.connect(_on_mouse_exited)
	
	AppState.edit_mode.connect_self_changed(_on_edit_mode_changed)

func _gui_input(event: InputEvent) -> void:
	if AppState.runtime_only.value:
		return
	if event is InputEventMouseMotion and BreakpointManager.is_desktop():
		var mouse_pos: Vector2 = get_local_mouse_position()
		var current_item: TreeItem = get_item_at_position(mouse_pos)
		
		# Only trigger if the item actually changes
		if current_item != hovered_item:
			if hovered_item:
				_on_item_exited(hovered_item)
			
			hovered_item = current_item
			
			if hovered_item:
				_on_item_entered(hovered_item)

func _on_item_selected() -> void:
	if AppState.runtime_only.value:
		return
	
	var current_selected: TreeItem = get_selected()
	
	# Clear buttons from the previously selected item
	if selected_item and is_instance_valid(selected_item) and selected_item != current_selected:
		_clear_item_buttons(selected_item)
	
	selected_item = current_selected
	
	# Add buttons to the newly selected item on non-desktop breakpoints
	if not BreakpointManager.is_desktop() and selected_item and is_instance_valid(selected_item):
		_add_item_buttons(selected_item)

func _on_item_entered(item: TreeItem) -> void:
	if item and is_instance_valid(item):
		_add_item_buttons(item)

func _on_item_exited(item: TreeItem) -> void:
	if item and is_instance_valid(item):
		_clear_item_buttons(item)

func _add_item_buttons(item: TreeItem) -> void:
	_clear_item_buttons(item)
	if AppState.edit_mode.value:
		if icon_add:
			item.add_button(0, icon_add.texture, BUTTON_ID_ADD, false, "Add Child Page")
			item.set_button_color(0, item.get_button_by_id(0, BUTTON_ID_ADD), icon_add.get_color(self))
		if icon_delete:
			item.add_button(0, icon_delete.texture, BUTTON_ID_DELETE, false, "Delete Page")
			item.set_button_color(0, item.get_button_by_id(0, BUTTON_ID_DELETE), icon_delete.get_color(self))
		if icon_edit:
			item.add_button(0, icon_edit.texture, BUTTON_ID_EDIT, false, "Edit Page")
			item.set_button_color(0, item.get_button_by_id(0, BUTTON_ID_EDIT), icon_edit.get_color(self))

func _on_edit_mode_changed(_edit_mode: ReactiveBool) -> void:
	# Refresh buttons immediately on whichever item is currently active
	var active_item: TreeItem = hovered_item if BreakpointManager.is_desktop() else selected_item
	if active_item and is_instance_valid(active_item):
		_add_item_buttons(active_item)

func _clear_item_buttons(item: TreeItem) -> void:
	if item and is_instance_valid(item):
		# Wipes every button in column 0 safely and instantly
		item.clear_buttons() 

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_clear_all_hover_states()

func _on_mouse_exited() -> void:
	_clear_all_hover_states()

func _clear_all_hover_states() -> void:
	if hovered_item and is_instance_valid(hovered_item):
		_clear_item_buttons(hovered_item)
	hovered_item = null

func _on_button_clicked(item: TreeItem, _column: int, id: int, mouse_button_idx: int) -> void:
	var page: ReactivePage = item.get_metadata(0) as ReactivePage
	if mouse_button_idx == MOUSE_BUTTON_LEFT:
		if id == BUTTON_ID_ADD:
			var project: ReactiveProject = AppState.current_project

			# Resolve a unique name
			var resolved: String = "New Page"
			var offset: int = 1
			while project.find_page_name(resolved) != null:
				resolved = "New Page" + " " + str(offset)
				offset  += 1

			if page != null and not page.page_id.value.is_empty():
				var new_page: ReactivePage = ReactivePage.create(resolved, page.children)
				page.add_child_page(new_page)
			else:
				var new_page: ReactivePage = ReactivePage.create(resolved, AppState.current_project.pages)
				project.add_page(new_page)
		elif id == BUTTON_ID_DELETE:
			AppState.current_project.remove_page(page.page_id.value)
		elif id == BUTTON_ID_EDIT:
			IntentBus.edit_page_requested.emit(page)
