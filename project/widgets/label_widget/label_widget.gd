static func setup(reactive_widget: ReactiveWidget) -> void:
	if not reactive_widget.properties.value.has("text"):
		var label_field: ReactiveDynamicField = ReactiveDynamicField.new(null, reactive_widget.properties, "text")
		label_field.source_type.value = ReactiveDynamicField.SourceType.CONSTANT
		label_field.constant_value.value = "Label"
		reactive_widget.properties.set_entry("text", label_field)

	if not reactive_widget.properties.value.has("horizontal_alignment"):
		var horizontal_alignment_field: ReactiveDynamicField = ReactiveDynamicField.new(null, reactive_widget.properties, "horizontal_alignment")
		horizontal_alignment_field.allowed_sources.value = ReactiveDynamicField.SourceFlag.STATIC_ONLY
		horizontal_alignment_field.source_type.value = ReactiveDynamicField.SourceType.CONSTANT
		horizontal_alignment_field.enum_options.value = {
			"Left": HORIZONTAL_ALIGNMENT_LEFT,
			"Center": HORIZONTAL_ALIGNMENT_CENTER,
			"Right": HORIZONTAL_ALIGNMENT_RIGHT
		}
		horizontal_alignment_field.constant_value.value = HORIZONTAL_ALIGNMENT_LEFT
		reactive_widget.properties.set_entry("horizontal_alignment", horizontal_alignment_field)

	if not reactive_widget.properties.value.has("vertical_alignment"):
		var vertical_alignment_field: ReactiveDynamicField = ReactiveDynamicField.new(null, reactive_widget.properties, "vertical_alignment")
		vertical_alignment_field.allowed_sources.value = ReactiveDynamicField.SourceFlag.STATIC_ONLY
		vertical_alignment_field.source_type.value = ReactiveDynamicField.SourceType.CONSTANT
		vertical_alignment_field.enum_options.value = {
			"Top": VERTICAL_ALIGNMENT_TOP,
			"Center": VERTICAL_ALIGNMENT_CENTER,
			"Bottom": VERTICAL_ALIGNMENT_BOTTOM
		}
		vertical_alignment_field.constant_value.value = VERTICAL_ALIGNMENT_TOP
		reactive_widget.properties.set_entry("vertical_alignment", vertical_alignment_field)
