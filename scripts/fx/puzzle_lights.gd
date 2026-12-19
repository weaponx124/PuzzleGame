class_name PuzzleLights
extends Node
## Light leads the eye: every puzzle that's open (its Hint is active) sits in a soft pool of warm
## light, placed over its Hint's `spot`. When it's solved the pool fades away, so what's still lit
## is what's left to do. Every Level adds one.

const ENERGY := 0.35
const COLOR := Color(1.0, 0.9, 0.72)
const FADE_SEC := 1.2

var lights: Dictionary = {}  ## spot Node3D -> OmniLight3D
var _hints: Array[Hint] = []


func _ready() -> void:
	GameState.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _refresh())
	_build.call_deferred()


func _build() -> void:
	var level := get_parent() as Node3D
	for h in get_tree().get_nodes_in_group(&"hints"):
		var hint := h as Hint
		if hint and hint.spot != NodePath() and level.is_ancestor_of(hint):
			_hints.append(hint)
	for hint in _hints:
		var spot := hint.get_node_or_null(hint.spot) as Node3D
		if spot == null or lights.has(spot):
			continue
		var box := _bounds(spot)
		if box.size == Vector3.ZERO:
			continue
		var l := OmniLight3D.new()
		l.name = "PuzzleLight_" + String(spot.name)
		l.light_color = COLOR
		l.light_energy = 0.0
		l.light_specular = 0.2
		l.shadow_enabled = false
		l.omni_range = clampf(box.size.length() * 0.8 + 0.6, 1.2, 2.6)
		l.omni_attenuation = 1.4
		level.add_child(l)
		# Above the puzzle and out into the room, so it washes the puzzle rather than making a
		# hot spot on the wall behind it.
		var c := box.get_center()
		var out := Vector3(level.global_position.x - c.x, 0, level.global_position.z - c.z)
		out = out.normalized() * minf(0.7, out.length()) if out.length() > 0.01 else Vector3.ZERO
		l.global_position = c + out + Vector3(0, box.size.y * 0.5 + 0.35, 0)
		lights[spot] = l
	_refresh(true)


## The world-space box round a spot's meshes (zero if it has none).
func _bounds(spot: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[Node] = spot.find_children("*", "MeshInstance3D", true, false)
	if spot is MeshInstance3D:
		meshes.append(spot)
	for n in meshes:
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Lit while any of the spot's puzzles is open.
func is_lit(spot: Node3D) -> bool:
	for hint in _hints:
		if hint.get_node_or_null(hint.spot) == spot and hint.is_active():
			return true
	return false


func _refresh(instant := false) -> void:
	for spot: Node3D in lights:
		var l: OmniLight3D = lights[spot]
		var want := ENERGY if is_lit(spot) else 0.0
		if is_equal_approx(l.light_energy, want) or not l.is_inside_tree():
			continue
		if instant:
			l.light_energy = want
		else:
			l.create_tween().tween_property(l, "light_energy", want, FADE_SEC)
