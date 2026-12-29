class_name ReactiveCanvas
extends Reactive

var size     : ReactiveVector2i
var widgets  : ReactiveArray      # serialised widget layout
var is_dirty : ReactiveBool       # unsaved changes

func _init(data: Dictionary = {}, initial_owner: Reactive = null, label: String = "ReactiveCanvas") -> void:
	super._init(initial_owner, label)

	size = ReactiveVector2i.new(Vector2i.ZERO, self, "size")
	widgets  = ReactiveArray.new([], self, "widgets")
	is_dirty = ReactiveBool.new(false, self, "is_dirty")

	size.connect_self_changed(
		func(_self: Reactive) -> void:
			is_dirty.value = true
	)
	widgets.connect_any_changed_self(
		func(_self: Reactive) -> void:
			is_dirty.value = true
	)

	if not data.is_empty():
		from_data(data)

func _describe_value() -> String:
	return ""

func from_data(data: Dictionary) -> void:
	if data.has("size"):
		var size_data: Variant = data["size"]
		if size_data is Dictionary:
			size.deserialize(size_data)
		else:
			push_warning("ReactiveCanvas: Ignoring invalid canvas size.")

	widgets.clear()
	for widget_data: Dictionary in data.get("widgets", []):
		var widget: ReactiveWidget = ReactiveWidget.from_dict(widget_data)
		widgets.append(widget)


func to_data() -> Dictionary:
	var result: Array = []
	for item: Variant in widgets.values():
		if item is ReactiveWidget:
			result.append(item.to_data())
		else:
			push_warning("ReactiveCanvas: item in widgets is not a BaseWidget — skipping.")
	return {
		"size": size.serialize(),
		"widgets": result,
	}
