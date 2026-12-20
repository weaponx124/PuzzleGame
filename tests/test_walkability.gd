extends TestCase
## Every room can be walked: flood-fill the floor with the player's capsule from the first spawn
## and check that each thing you use on foot has a spot you can stand at within reach, both as
## the room starts and with every door and panel open. Props must never wall a corner off.
## Reach is measured as a straight line (through glass), so a locked glass room still counts.
## List floor spots (pressure plates) per room: they must be stood on, not just reached.
## The fill follows ramps and raised decks (a step up of at most CLIMB per cell). Things behind a
## door that starts locked (GATED) only have to be in reach once everything is open.

const ROOMS := {
	"res://scenes/levels/test_room.tscn": [],
	"res://scenes/levels/study.tscn": [],
	"res://scenes/levels/gadget_room.tscn": [],
	"res://scenes/levels/music_room.tscn": [],
	"res://scenes/levels/greenhouse.tscn": ["StoneSouth", "StoneNorth"],
}
const GATED := {
	"res://scenes/levels/greenhouse.tscn": ["PipePanel", "ValveStem", "GildedScarab", "PottingBench", "PlantingPlan"],
	"res://scenes/levels/music_room.tscn": ["CabinetKey", "Needles", "BirdPrint"],
}
## Rooms that start split in two (a locked door between the halves): each spawn floods its own half.
const SPLIT := ["res://scenes/levels/gadget_room.tscn"]
const STEP := 0.1
const SPAN := 26.0
const CLIMB := 0.25
const RADIUS := 0.3
const LIFT := 0.12  # small lips (rugs, sills of doorways) are stepped over

var _free := {}
var _reach := {}  ## cell -> floor height there


func _flood(start: Vector3) -> void:
	_free.clear()
	_reach.clear()
	var space := level().get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = 1.75 - LIFT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var origin := Vector2i(roundi(start.x / STEP), roundi(start.z / STEP))
	var todo: Array[Vector2i] = [origin]
	_reach[origin] = start.y
	var lim := roundi(SPAN / STEP)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var y: float = _reach[c]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if _reach.has(n) or absi(n.x - origin.x) > lim or absi(n.y - origin.y) > lim:
				continue
			# The floor under the next cell, looked for just above and below where we stand.
			ray.from = Vector3(n.x * STEP, y + CLIMB + 0.05, n.y * STEP)
			ray.to = Vector3(n.x * STEP, y - CLIMB - 0.05, n.y * STEP)
			var hit := space.intersect_ray(ray)
			var ny := y if hit.is_empty() else float(hit.position.y)
			if hit.is_empty() and y > 0.05:
				continue  # off the edge of a deck
			var key := Vector3i(n.x, n.y, roundi(ny * 20.0))
			if not _free.has(key):
				q.transform = Transform3D(Basis(), Vector3(n.x * STEP, ny + LIFT + shape.height / 2.0, n.y * STEP))
				_free[key] = space.intersect_shape(q, 1).is_empty()
			if _free[key]:
				_reach[n] = ny
				todo.append(n)


func _can_reach(target: Vector3, reach: float) -> bool:
	for c: Vector2i in _reach:
		var eye := Vector3(c.x * STEP, float(_reach[c]) + 1.6, c.y * STEP)
		if eye.distance_to(target) <= reach:
			return true
	return false


func _stand_on(target: Vector3) -> bool:
	return _reach.has(Vector2i(roundi(target.x / STEP), roundi(target.z / STEP)))


## Things used on foot: not the parts inside a close-up.
func _walk_targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in level().find_children("*", "Interactable", true, false):
		var inside := false
		var p := n.get_parent()
		while p and p != level():
			if p is Inspectable or p is Player:
				inside = true
			# A socket that sets off its own mover (briars cut away) is used before it moves.
			if p is FlagMover and n is ItemSocket and (p as FlagMover).flag == (n as ItemSocket).filled_flag:
				inside = true
			# Likewise a whack game (briars thrashing) on the thing it clears away.
			if p is FlagMover and (n is WhackStart or n is WhackTarget):
				inside = true
			p = p.get_parent()
		if inside or (n is PuzzlePart and (n as PuzzlePart).require_inspect):
			continue
		out.append(n as Node3D)
	return out


func _open_everything() -> void:
	for n in level().find_children("*", "FlagMover", true, false):
		var m := n as FlagMover
		if not m.done:
			m._finish(false)
	await physics_frames(3)


func _check_room(path: String, at_start: Array) -> void:
	main().change_level(path)
	await frames(3)
	await physics_frames(3)
	var spawn: Vector3 = level().get_node("Spawns/Spawn1").global_position
	var reach: float = player(0).reach + 0.25
	# Move the players out of the way: they're bodies too.
	player(0).global_position = Vector3(0, -50, 0)
	player(1).global_position = Vector3(2, -50, 0)
	await physics_frames(2)
	var spawn2: Vector3 = level().get_node("Spawns/Spawn2").global_position
	if path in SPLIT:
		_flood(spawn2)
		var other := _reach.duplicate()
		_flood(spawn)
		check(not _stand_on(spawn2), "%s: the two halves start apart" % path.get_file())
		_reach.merge(other)
	else:
		_flood(spawn)
	check(_stand_on(spawn2), "%s: spawn 2 reachable" % path.get_file())
	for name: String in at_start:
		check(_stand_on(level().get_node(name).global_position), "%s: you can stand on %s" % [path.get_file(), name])
	var blocked: Array[String] = []
	var gated: Array = GATED.get(path, [])
	for t in _walk_targets():
		var at := String(level().get_path_to(t))
		if gated.any(func(g: String) -> bool: return at == g or at.begins_with(g + "/")):
			continue
		if not _can_reach(t.global_position, reach):
			blocked.append(at)
	check(blocked.is_empty(), "%s: out of reach at the start: %s" % [path.get_file(), blocked])
	await _open_everything()
	_flood(spawn)
	var missing: Array[String] = []
	for t in _walk_targets():
		if not _can_reach(t.global_position, reach):
			missing.append(String(level().get_path_to(t)))
	check(missing.is_empty(), "%s: out of reach with everything open: %s" % [path.get_file(), missing])


func test_rooms_are_walkable() -> void:
	for path: String in ROOMS:
		await _check_room(path, ROOMS[path])
