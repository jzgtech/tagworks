extends Control

signal dismissed(action_name: String)

var _bridge: Object = null

func _ready() -> void:
	if OS.has_feature("ios") and ClassDB.class_exists("NativeHelloDialog"):
		_bridge = ClassDB.instantiate("NativeHelloDialog")
		_bridge.dialog_dismissed.connect(_on_native_dialog_dismissed)

	var btn := Button.new()
	btn.text = "Show Hello World Dialog"
	btn.position = Vector2(60, 120)
	btn.pressed.connect(_on_show_button_pressed)
	add_child(btn)

func _on_show_button_pressed() -> void:
	if _bridge != null:
		_bridge.call("show_hello_dialog", "Hello from UIKit", "Hello World from a native iOS dialog!")
	else:
		var fallback := AcceptDialog.new()
		fallback.title = "Hello (Fallback)"
		fallback.dialog_text = "Hello World! (Native UIKit runs on iOS builds.)"
		fallback.confirmed.connect(func() -> void:
			dismissed.emit("ok")
			_on_native_dialog_dismissed("ok")
		)
		add_child(fallback)
		fallback.popup_centered()

func _on_native_dialog_dismissed(action_name: String) -> void:
	print("Dialog closed with action: ", action_name)
	dismissed.emit(action_name)