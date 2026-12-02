static func bind(reactive_widget: ReactiveWidget) -> void:
	var temp: ReactiveDynamicField = ReactiveDynamicField.new(null, reactive_widget.properties, "label")
	temp.source_type.value = ReactiveDynamicField.SourceType.CONSTANT
	reactive_widget.properties.set_entry("label", temp)
