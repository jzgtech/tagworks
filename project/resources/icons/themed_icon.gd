@tool
extends TextureRect
class_name ThemedIcon

enum IconRole {
	PRIMARY,   # Standard foreground icon (white in dark mode, dark charcoal in light)
	MUTED,     # Inactive tabs, secondary controls
	ACCENT,    # Active tabs, highlights (warm amber)
	ON_ACCENT, # Icons sitting inside solid amber pills (like "✓ Done")
	DANGER     # Delete / fault / warning actions
}

@export var color_role: IconRole = IconRole.PRIMARY:
	set(value):
		color_role = value
		_update_tint()

func _ready() -> void:
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_update_tint()

func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_update_tint()

func _update_tint() -> void:
	if not is_inside_tree():
		return
	var color_name: String = IconRole.keys()[color_role].to_lower()
	modulate = get_theme_color(color_name, "ThemedIcon")
