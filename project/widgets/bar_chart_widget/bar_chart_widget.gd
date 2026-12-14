static func setup(reactive_widget: ReactiveWidget) -> void:
	var props: ReactiveDictionary = reactive_widget.properties
	var STATIC: ReactiveDynamicField.SourceFlag = ReactiveDynamicField.SourceFlag.STATIC_ONLY

	if not props.has_entry("value"):
		props.value["value"] = ReactiveDynamicField.new(0.0, props, "value")
	if not props.has_entry("min_value"):
		props.value["min_value"] = ReactiveDynamicField.new(0.0, props, "min_value", STATIC)
	if not props.has_entry("max_value"):
		props.value["max_value"] = ReactiveDynamicField.new(10.0, props, "max_value", STATIC)
	if not props.has_entry("bar_color"):
		props.value["bar_color"] = ReactiveDynamicField.new(Color.CORNFLOWER_BLUE, props, "bar_color", STATIC)
	if not props.has_entry("warning_threshold"):
		props.value["warning_threshold"] = ReactiveDynamicField.new(7.0, props, "warning_threshold", STATIC)
	if not props.has_entry("warning_color"):
		props.value["warning_color"] = ReactiveDynamicField.new(Color.ORANGE, props, "warning_color", STATIC)
	if not props.has_entry("no_data_color"):
		props.value["no_data_color"] = ReactiveDynamicField.new(Color(0.5, 0.5, 0.5, 0.35), props, "no_data_color", STATIC)
	if not props.has_entry("show_extremes"):
		props.value["show_extremes"] = ReactiveDynamicField.new(true, props, "show_extremes", STATIC)
	if not props.has_entry("extremes_color"):
		props.value["extremes_color"] = ReactiveDynamicField.new(Color.WHITE, props, "extremes_color", STATIC)
