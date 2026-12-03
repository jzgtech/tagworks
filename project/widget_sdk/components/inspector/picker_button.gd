extends Button

signal item_selected(item: String)

@onready var popup: PopupPanel = $PopupPanel
@onready var search_bar: LineEdit = $PopupPanel/MarginContainer/VBoxContainer/SearchBar
@onready var item_list: ItemList = $PopupPanel/MarginContainer/VBoxContainer/ItemList

var all_items: Array[String] = []

func _ready() -> void:
	text = "Select item..."
	pressed.connect(_on_button_pressed)
	search_bar.text_changed.connect(_on_search_text_changed)
	item_list.item_selected.connect(_on_item_selected)

# Call this from your OPC UA client script once browsing finishes
func set_tags(items: Array[String]) -> void:
	all_items = items
	_populate_list("")

func _on_button_pressed() -> void:
	search_bar.clear()
	_populate_list("")
	
	# Match the popup's internal UI scale to the main window's scale
	var main_window: Window = get_window()
	popup.content_scale_factor = main_window.content_scale_factor
	
	# Calculate the true screen rect of the button
	var screen_rect: Rect2 = get_screen_transform() * Rect2(Vector2.ZERO, size)
	
	# Scale the popup height so it matches your UI proportions
	var scale_factor: float = main_window.content_scale_factor
	var popup_width: int = max(int(screen_rect.size.x), int(300 * scale_factor))
	var popup_height: int = int(280 * scale_factor)
	
	var target_pos: Vector2i = Vector2i(
		int(screen_rect.position.x),
		int(screen_rect.end.y + (4 * scale_factor))
	)
	
	# Keep popup from going off the bottom of the screen
	var window_rect: Rect2 = main_window.get_visible_rect()
	if target_pos.y + popup_height > window_rect.end.y:
		target_pos.y = int(screen_rect.position.y - popup_height - (4 * scale_factor))
	
	popup.popup(Rect2i(target_pos, Vector2i(popup_width, popup_height)))
	search_bar.grab_focus()

func _on_search_text_changed(new_text: String) -> void:
	_populate_list(new_text)

func _populate_list(filter: String) -> void:
	item_list.clear()
	var query: String = filter.strip_edges().to_lower()
	
	for item: String in all_items:
		if query.is_empty() or item.to_lower().contains(query):
			item_list.add_item(item)

func _on_item_selected(index: int) -> void:
	var item: String = item_list.get_item_text(index)
	text = item
	item_selected.emit(item)
	popup.hide()
