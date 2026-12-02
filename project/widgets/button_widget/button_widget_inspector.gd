extends VBoxContainer

var data: ReactiveWidget = null
var _label_field: ReactiveDynamicField = null

@onready var label_lineedit: LineEdit = %LineEdit

func _ready() -> void:
	# Connect UI signals once in _ready() instead of inside bind()
	label_lineedit.text_changed.connect(_on_label_text_changed)

func bind(reactive_widget: ReactiveWidget) -> void:
	# 1. Disconnect from any previously bound field
	_unbind()
	
	data = reactive_widget
	if data == null:
		return
	
	# 2. Fetch the new widget's property safely
	_label_field = data.properties.value.get("label") as ReactiveDynamicField
	if _label_field == null:
		return
		
	# 3. Populate the LineEdit with the current value
	label_lineedit.text = str(_label_field.constant_value.value)
	
	# 4. Listen for external changes (e.g., undo/redo or reset)
	_label_field.constant_value.connect_self_changed(_on_external_label_changed)

func _unbind() -> void:
	if _label_field and _label_field.constant_value.reactive_changed.is_connected(_on_external_label_changed):
		_label_field.constant_value.reactive_changed.disconnect(_on_external_label_changed)
	_label_field = null
	data = null

func _exit_tree() -> void:
	_unbind()

func _on_label_text_changed(new_text: String) -> void:
	if _label_field:
		_label_field.constant_value.value = new_text

func _on_external_label_changed(r: ReactiveVariant) -> void:
	var new_val: String = str(r.value)
	# Guard prevents resetting cursor position while the user is typing
	if label_lineedit.text != new_val:
		label_lineedit.text = new_val
