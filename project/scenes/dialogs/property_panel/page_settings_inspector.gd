extends VBoxContainer

var page: ReactivePage = null
var _size_changed_callback: Callable

@onready var name_line_edit:  LineEdit = %NameLineEdit
@onready var width_spin_box:  SpinBox  = %WidthSpinBox
@onready var height_spin_box: SpinBox  = %HeightSpinBox
@onready var default_check_button: CheckButton  = %DefaultCheckButton

func bind(reactive_page: ReactivePage) -> void:
	page = reactive_page
	if page == null:
		return

	width_spin_box.set_value_no_signal(page.canvas.size.value.x)
	height_spin_box.set_value_no_signal(page.canvas.size.value.y)
	_size_changed_callback = page.canvas.size.connect_self_changed(_on_canvas_size_changed)
	
	name_line_edit.text_submitted.connect(func(new_name: String) -> void:
		page.page_name.value = new_name
	)
	
	width_spin_box.value_changed.connect(func(new_width: float) -> void:
		page.canvas.size.value.x = int(new_width)
	)
	
	height_spin_box.value_changed.connect(func(new_height: float) -> void:
		page.canvas.size.value.y = int(new_height)
	)
	
	default_check_button.toggled.connect(func(is_default: bool) -> void:
		page.is_default.value = is_default
	)

func _on_canvas_size_changed(_origin: Reactive) -> void:
	width_spin_box.set_value_no_signal(page.canvas.size.value.x)
	height_spin_box.set_value_no_signal(page.canvas.size.value.y)

func _exit_tree() -> void:
	if page != null and _size_changed_callback.is_valid():
		if page.canvas.size.reactive_changed.is_connected(_size_changed_callback):
			page.canvas.size.reactive_changed.disconnect(_size_changed_callback)
