class_name GearPeg
extends PuzzlePart
## One peg on a `GearBoard`. A fixed peg (`fixed_radius` > 0) carries its own gear; an empty peg
## takes any gear item (id starting "gear_") from the hand, and gives it back when pressed with
## empty hands, so you can try sizes. Nudge does the same as a click, for the controller.

@export var index := 0
@export var fixed_radius := 0.0

var placed: ItemDef
var _gear: Node3D


func _ready() -> void:
	add_to_group(&"persist")
	if fixed_radius > 0.0:
		_gear = _make_gear(fixed_radius)


func save_state() -> Dictionary:
	return {"placed": placed.resource_path if placed else ""}


func load_state(d: Dictionary) -> void:
	var path: String = d.get("placed", "")
	if path != "" and placed == null and fixed_radius <= 0.0:
		_put(load(path) as ItemDef)


func radius() -> float:
	if fixed_radius > 0.0:
		return fixed_radius
	return gear_radius(placed) if placed else 0.0


## Gear items carry their size in the id: gear_small / gear_medium / gear_large.
static func gear_radius(it: ItemDef) -> float:
	match String(it.id).trim_prefix("gear_").get_slice("_", 0):
		"small":
			return 0.04
		"medium":
			return 0.06
		"large":
			return 0.08
	return 0.0


func gear_node() -> Node3D:
	return _gear


func spin_to(angle: float) -> void:
	if _gear:
		var t := create_tween()
		t.tween_property(_gear, "rotation:z", angle, 0.25)


func is_pickable() -> bool:
	return enabled and fixed_radius <= 0.0


func get_hint(player: Node) -> String:
	if fixed_radius > 0.0:
		return ""
	var held: ItemDef = player.inventory.held_item()
	if placed and held == null:
		return glyph(player) + "Take the gear off"
	if held and String(held.id).begins_with("gear_"):
		return glyph(player) + ("Swap for the " if placed else "Put on the ") + held.display_name.to_lower()
	return "An empty peg" if not placed else "A gear on its peg"


func press(player: Node) -> void:
	if fixed_radius > 0.0 or not can_use():
		return
	var held: ItemDef = player.inventory.held_item()
	if held and String(held.id).begins_with("gear_"):
		player.inventory.remove(held)
		if placed:
			player.inventory.add(placed)
			_take_off()
		_put(held)
		Sfx.play_at(&"socket", self)
	elif held == null and placed:
		player.inventory.add(placed)
		_take_off()
		Sfx.play_at(&"pickup", self)
	elif held:
		Sfx.play_at(&"deny", self)
		player.notify("Only a gear goes on the peg.")
	else:
		player.notify("A gear would go on this peg.")


func nudge(player: Node, _steps: int) -> void:
	press(player)


## Put a gear on without going through a player (tests, loading).
func place(it: ItemDef) -> void:
	if placed:
		_take_off()
	_put(it)


func _put(it: ItemDef) -> void:
	placed = it
	_gear = _make_gear(gear_radius(it))


func _take_off() -> void:
	placed = null
	if _gear:
		_gear.queue_free()
		_gear = null


func _make_gear(r: float) -> Node3D:
	var g := GearVisual.new()
	g.name = "Gear"
	g.radius = r
	g.position = Vector3(0, 0, 0.012)
	add_child(g)
	return g
