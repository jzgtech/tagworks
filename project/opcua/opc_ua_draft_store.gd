class_name OpcUaDraftStore
extends RefCounted

## Emitted whenever a draft is staged, updated, committed, or cleared.
## Useful for updating UI indicators (e.g., dirty borders, "Apply (N)" button labels).
signal drafts_changed

## Key: "server_id|node_id" -> { "server_id": String, "node_id": String, "value": Variant }
var _staged: Dictionary = {}

## Stages a value for a specific server and OPC UA node.
func stage(server_id: String, node_id: String, val: Variant) -> void:
	if server_id.is_empty() or node_id.is_empty():
		return
	var key: String = _make_key(server_id, node_id)
	_staged[key] = {
		"server_id": server_id,
		"node_id": node_id,
		"value": val,
	}
	drafts_changed.emit()

## Returns true if there is currently an uncommitted draft for this node.
func has_draft(server_id: String, node_id: String) -> bool:
	return _staged.has(_make_key(server_id, node_id))

## Returns the staged draft value if present, otherwise returns `fallback`.
func get_draft(server_id: String, node_id: String, fallback: Variant = null) -> Variant:
	var key: String = _make_key(server_id, node_id)
	if _staged.has(key):
		return _staged[key]["value"]
	return fallback

## Returns the total number of staged tags across all servers.
func count() -> int:
	return _staged.size()

## Returns true if there are no staged tags.
func is_empty() -> bool:
	return _staged.is_empty()

## Returns a shallow copy of all staged entries (useful for user-space scripts).
func get_all() -> Dictionary:
	return _staged.duplicate(true)

## Commits staged tags to their respective OPC UA servers and clears them.
## Pass an array of keys ("server_id|node_id") to commit a subset, or leave empty to commit all.
func commit(keys: Array = []) -> void:
	if _staged.is_empty():
		return

	var target_keys: Array = _staged.keys() if keys.is_empty() else keys
	var by_server: Dictionary = {} # server_id -> Array[{ "node_id": OpcUaNodeId, "value": Variant }]
	var committed_keys: Array = []

	for k: Variant in target_keys:
		var key_str: String = str(k)
		if not _staged.has(key_str):
			continue

		var entry: Dictionary = _staged[key_str]
		var srv_id: String = entry["server_id"]

		if not by_server.has(srv_id):
			by_server[srv_id] = []

		by_server[srv_id].append({
			"node_id": OpcUaNodeId.parse(entry["node_id"]),
			"value": entry["value"],
		})
		committed_keys.append(key_str)

	for srv_id: String in by_server.keys():
		var conn: OpcUaServer = OpcUaManager.get_connection(srv_id)
		if conn == null:
			push_warning("OpcUaDraftStore: server '%s' not connected — skipping commit." % srv_id)
			continue

		var writes: Array = by_server[srv_id]
		if conn.has_method("write_tags"):
			# Preferred: single batch WriteRequest per server
			conn.write_tags(writes)
		else:
			# Fallback if your connection wrapper only exposes single-tag writes
			for item: Dictionary in writes:
				conn.write_tag(item["node_id"], item["value"])

	clear(committed_keys)

## Discards staged tags without writing them to the server.
## Pass an array of keys ("server_id|node_id") to clear a subset, or leave empty to clear all.
func clear(keys: Array = []) -> void:
	if _staged.is_empty():
		return

	if keys.is_empty():
		_staged.clear()
		drafts_changed.emit()
		return

	var changed: bool = false
	for k: Variant in keys:
		if _staged.erase(str(k)):
			changed = true

	if changed:
		drafts_changed.emit()

func _make_key(server_id: String, node_id: String) -> String:
	return "%s|%s" % [server_id, node_id]
