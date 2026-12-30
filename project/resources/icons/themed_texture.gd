@tool
extends Resource
class_name ThemedTexture

@export var texture: Texture2D
@export var role: ThemedIcon.IconRole = ThemedIcon.IconRole.PRIMARY

func get_color(control: Control) -> Color:
	var color_name: String = ThemedIcon.IconRole.keys()[role].to_lower()
	return control.get_theme_color(color_name, "ThemedIcon")
