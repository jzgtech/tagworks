@tool
extends Button
class_name NavTabButton

@export var label_text: String = "Tab":
	set(value):
		label_text = value
		if is_node_ready():
			$MarginContainer/VBoxContainer/Label.text = value

@export var icon_texture: Texture2D:
	set(value):
		icon_texture = value
		if is_node_ready():
			$MarginContainer/VBoxContainer/IconPill/Icon.texture = value

@onready var _pill: PanelContainer = $MarginContainer/VBoxContainer/IconPill
@onready var _icon: ThemedIcon = $MarginContainer/VBoxContainer/IconPill/Icon
@onready var _label: Label = $MarginContainer/VBoxContainer/Label
var _label_settings: LabelSettings

func _ready() -> void:
	_label.text = label_text
	_label_settings = _label.label_settings.duplicate() as LabelSettings
	_label.label_settings = _label_settings
	_icon.texture = icon_texture
	toggled.connect(_on_toggled)
	_refresh_visuals()

func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_refresh_visuals()

func _on_toggled(_is_active: bool) -> void:
	_refresh_visuals()

func _refresh_visuals() -> void:
	var is_active: bool = button_pressed and toggle_mode

	# ThemedIcon handles its own theme lookup and retinting automatically
	_icon.color_role = ThemedIcon.IconRole.ACCENT if is_active else ThemedIcon.IconRole.MUTED

	if is_active:
		_pill.add_theme_stylebox_override("panel", get_theme_stylebox("active_pill", "NavTabButton"))
		_label_settings.font_color = get_theme_color("active_label", "NavTabButton")
	else:
		_pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_label_settings.font_color = get_theme_color("inactive_label", "NavTabButton")
