static func setup(reactive_widget: ReactiveWidget) -> void:
	if not reactive_widget.properties.has_entry("value"):
		reactive_widget.properties.value["value"] = ReactiveDynamicField.new(
			0.0, reactive_widget.properties, "value"
		)
	if not reactive_widget.properties.has_entry("min_value"):
		reactive_widget.properties.value["min_value"] = ReactiveConstantField.new(0.0, reactive_widget.properties, "min_value")
	if not reactive_widget.properties.has_entry("max_value"):
		reactive_widget.properties.value["max_value"] = ReactiveConstantField.new(10.0, reactive_widget.properties, "max_value")
	if not reactive_widget.properties.has_entry("bar_color"):
		reactive_widget.properties.value["bar_color"] = ReactiveConstantField.new(Color.CORNFLOWER_BLUE, reactive_widget.properties, "bar_color")
	if not reactive_widget.properties.has_entry("warning_threshold"):
		reactive_widget.properties.value["warning_threshold"] = ReactiveConstantField.new(7.0, reactive_widget.properties, "warning_threshold")
	if not reactive_widget.properties.has_entry("warning_color"):
		reactive_widget.properties.value["warning_color"] = ReactiveConstantField.new(Color.ORANGE, reactive_widget.properties, "warning_color")
	if not reactive_widget.properties.has_entry("no_data_color"):
		reactive_widget.properties.value["no_data_color"] = ReactiveConstantField.new(Color(0.5, 0.5, 0.5, 0.35), reactive_widget.properties, "no_data_color")
	if not reactive_widget.properties.has_entry("show_extremes"):
		reactive_widget.properties.value["show_extremes"] = ReactiveConstantField.new(true, reactive_widget.properties, "show_extremes")
	if not reactive_widget.properties.has_entry("extremes_color"):
		reactive_widget.properties.value["extremes_color"] = ReactiveConstantField.new(Color.WHITE, reactive_widget.properties, "extremes_color")
