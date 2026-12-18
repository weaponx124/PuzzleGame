class_name SaveSystem
extends RefCounted
## One save slot, as JSON: which room you're in, GameState (flags, journal, hints, loot),
## every "persist" part's state, dropped items, and each player's position and pockets.
## Scripted runs (tests/captures) use a separate file so they never touch a real save.

const VERSION := 1


static func path() -> String:
	return "user://save_test.json" if DevTools.is_scripted() else "user://save.json"


static func exists() -> bool:
	return FileAccess.file_exists(path())


static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path()))


static func read() -> Dictionary:
	if not exists():
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if data is Dictionary and int(data.get("version", 0)) == VERSION:
		return data
	return {}


## Snapshot the running session.
static func capture(level: Node, players: Array) -> Dictionary:
	var parts := {}
	for n in level.get_tree().get_nodes_in_group(&"persist"):
		if level.is_ancestor_of(n):
			parts[String(level.get_path_to(n))] = n.save_state()
	var dropped := []
	for n in level.get_tree().get_nodes_in_group(&"dropped"):
		var pk := n as Pickup
		if pk and level.is_ancestor_of(pk) and not pk.is_queued_for_deletion() and pk.item:
			dropped.append({"item": pk.item.resource_path, "pos": _v(pk.global_position)})
	var ps := []
	for p: Player in players:
		var items := []
		for it in p.inventory.items:
			items.append(it.resource_path)
		ps.append({"pos": _v(p.global_position), "yaw": p.yaw, "items": items, "held": p.inventory.held})
	var data := snapshot_state()
	data.merge({
		"version": VERSION,
		"level": level.scene_file_path,
		"parts": parts,
		"dropped": dropped,
		"players": ps,
	})
	return data


## GameState alone (flags, journal, loot, hints, taken pickups), as JSON-safe data.
## Main keeps one per room, taken on entering it, so a room can be replayed from its start.
static func snapshot_state() -> Dictionary:
	var flags := {}
	for k in GameState.flags:
		flags[String(k)] = GameState.flags[k]
	var hints := {}
	for k in GameState.hints_revealed:
		hints[String(k)] = GameState.hints_revealed[k]
	return JSON.parse_string(JSON.stringify({
		"flags": flags,
		"journal": GameState.journal,
		"loot": GameState.loot,
		"take": GameState.take,
		"hints": hints,
		"hints_used": GameState.hints_used,
		"taken": GameState.taken_pickups,
	}))


static func write(data: Dictionary) -> void:
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


## Load GameState from a save (call before the level's parts run _ready).
static func restore_game_state(data: Dictionary) -> void:
	GameState.reset()
	var flags: Dictionary = data.get("flags", {})
	for k in flags:
		GameState.flags[StringName(k)] = flags[k]
	for e: Dictionary in data.get("journal", []):
		GameState.journal.append({"id": String(e.id), "title": String(e.title), "text": String(e.text)})
	for l in data.get("loot", []):
		GameState.loot.append(String(l))
	GameState.take = int(data.get("take", 0))
	var hints: Dictionary = data.get("hints", {})
	for k in hints:
		GameState.hints_revealed[StringName(k)] = int(hints[k])
	GameState.hints_used = int(data.get("hints_used", 0))
	GameState.taken_pickups = (data.get("taken", {}) as Dictionary).duplicate(true)


## Remove taken pickups and drop restored ones (call before the level enters the tree).
static func prepare_level(level: Node) -> void:
	for np in GameState.taken_pickups.get(level.scene_file_path, []):
		var n := level.get_node_or_null(NodePath(np))
		if n:
			n.get_parent().remove_child(n)
			n.free()


## Restore part states and dropped items once the level is in the tree.
static func restore_level(level: Node, data: Dictionary) -> void:
	if data.get("level", "") != level.scene_file_path:
		return
	var parts: Dictionary = data.get("parts", {})
	for np in parts:
		var n := level.get_node_or_null(NodePath(np))
		if n and n.has_method(&"load_state"):
			n.load_state(parts[np])
	for d: Dictionary in data.get("dropped", []):
		var it := load(String(d.item)) as ItemDef
		if it:
			var p := Pickup.spawn(it, level, _unv(d.pos) - Vector3.UP * 0.015)
			p.rotation_degrees.y = 0.0


## Put players back where they were. A two-player save loaded solo pools both pockets.
static func restore_players(players: Array, data: Dictionary) -> void:
	var saved: Array = data.get("players", [])
	if saved.is_empty() or data.get("level", "") == "":
		return
	for i in players.size():
		var p: Player = players[i]
		if i < saved.size():
			var s: Dictionary = saved[i]
			p.set_spawn(Transform3D(Basis(Vector3.UP, float(s.yaw)), _unv(s.pos)))
			_give(p, s.items)
			p.inventory.held = clampi(int(s.held), -1, p.inventory.items.size() - 1)
	for i in range(players.size(), saved.size()):
		_give(players[0], saved[i].items)


static func _give(p: Player, items: Array) -> void:
	for path in items:
		var it := load(String(path)) as ItemDef
		if it:
			p.inventory.add(it)


static func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _unv(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
