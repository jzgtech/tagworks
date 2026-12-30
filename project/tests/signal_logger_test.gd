extends Node

class TestBus extends Node:
	signal pinged(value: int)
	signal once
	signal pair(first: int, second: int)
	signal triple(first: int, second: int, third: int)

class TestReceiver extends Node:
	var values: Array[int] = []
	var once_count: int = 0
	var arguments: Array[int] = []

	func on_pinged(value: int) -> void:
		values.append(value)

	func on_once() -> void:
		once_count += 1

	func on_pair(first: int, second: int) -> void:
		arguments.append_array([first, second])

	func on_triple(first: int, second: int, third: int) -> void:
		arguments.append_array([first, second, third])

var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _run() -> void:
	var bus: TestBus = TestBus.new()
	var removed: TestReceiver = TestReceiver.new()
	var live: TestReceiver = TestReceiver.new()
	bus.pinged.connect(removed.on_pinged)
	bus.pinged.connect(live.on_pinged)
	bus.once.connect(live.on_once, CONNECT_ONE_SHOT)
	bus.pair.connect(live.on_pair)
	bus.triple.connect(live.on_triple)
	SignalLogger._scan_for_late_connections(bus, "TestBus")

	bus.pinged.emit(1)
	_check(removed.values == [1] and live.values == [1],
		"Each live wrapped handler receives the signal")
	bus.once.emit()
	bus.once.emit()
	_check(live.once_count == 1, "Wrapping preserves one-shot connections")
	bus.pair.emit(4, 5)
	bus.triple.emit(6, 7, 8)
	_check(live.arguments == [4, 5, 6, 7, 8], "Wrapping forwards multiple arguments")

	removed.free()
	bus.pinged.emit(2)
	_check(live.values == [1, 2] and bus.pinged.get_connections().size() == 1,
		"Emitting after a receiver is freed removes the stale wrapper and calls live handlers")

	var replacement: TestReceiver = TestReceiver.new()
	bus.pinged.connect(replacement.on_pinged)
	SignalLogger._scan_for_late_connections(bus, "TestBus")
	bus.pinged.emit(3)
	_check(live.values == [1, 2, 3] and replacement.values == [3],
		"A replacement receiver with the same name is also wrapped and called")

	replacement.free()
	SignalLogger._prune_invalid_handlers()
	_check(bus.pinged.get_connections().size() == 1,
		"Polling removes freed receivers without waiting for another emission")
	live.free()
	bus.free()
	SignalLogger._prune_invalid_handlers()

	if _failures == 0:
		print("Signal logger tests passed.")
	get_tree().quit(0 if _failures == 0 else 1)
