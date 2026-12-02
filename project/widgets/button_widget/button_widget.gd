static func setup(reactive_widget: ReactiveWidget) -> void:
	if not reactive_widget.properties.value.has("label"):
		var label_field: ReactiveDynamicField = ReactiveDynamicField.new(null, reactive_widget.properties, "label")
		label_field.source_type.value = ReactiveDynamicField.SourceType.CONSTANT
		label_field.constant_value.value = "Button"
		reactive_widget.properties.set_entry("label", label_field)

	if not reactive_widget.properties.value.has("on_click"):
		var action: ReactiveActionBinding = ReactiveActionBinding.new()
		reactive_widget.properties.set_entry("on_click", action)
