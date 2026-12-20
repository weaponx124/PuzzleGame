class_name Pickup
extends PuzzlePart
## An item lying in the world. Interact to put it in your inventory.
## Builds its visual (from item.model) and a hitbox automatically if the scene has none.

signal taken(player: Node)

@export var item: ItemDef
@export var pick_radius := 0.07
## Hide the item while it's locked away (behind a door, in a drawer, under petals), so it
## can never show through the lid; it appears reveal_delay s after its flag is set, as the
## lid opens. Turn off for things meant to be seen before they can be taken (in the pond).
@export var hide_while_locked := true
@export var reveal_delay := 0.6


func _init() -> void:
	require_inspect = false
	prompt = "Take"


func _ready() -> void:
	if item and item.model and get_node_or_null("Visual") == null:
		var v := item.model.instantiate()
		v.name = "Visual"
		add_child(v)
	if get_node_or_null("Hitbox") == null:
		var body := StaticBody3D.new()
		body.name = "Hitbox"
		body.collision_layer = 2
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = pick_radius
		cs.shape = sphere
		body.add_child(cs)
		add_child(body)
	if item and item.loot_value > 0 and get_node_or_null("Glint") == null:
		var g := Glint.new()
		g.name = "Glint"
		g.position = Vector3(0.02, 0.05, 0.01)
		add_child(g)
	if hide_while_locked and requires_flag != &"" and not is_unlocked():
		_show(false)
		GameState.flag_changed.connect(_on_flag)


func _on_flag(flag: StringName, value: Variant) -> void:
	if flag != requires_flag or not bool(value):
		return
	GameState.flag_changed.disconnect(_on_flag)
	if reveal_delay > 0.0 and is_inside_tree():
		await get_tree().create_timer(reveal_delay).timeout
	_show(true)


func _show(on: bool) -> void:
	for c in get_children():
		if c is Node3D and not c is CollisionObject3D:
			(c as Node3D).visible = on


func is_pickable() -> bool:
	return enabled and is_unlocked()


func get_hint(player: Node) -> String:
	return glyph(player) + "Take " + (item.display_name if item else "?")


func press(player: Node) -> void:
	if can_use() and item:
		player.take(self)


## Put an item on the ground (or any surface) as a Pickup lying flat.
static func spawn(what: ItemDef, parent: Node, at: Vector3) -> Pickup:
	var p := Pickup.new()
	p.item = what
	p.name = "Dropped_%s" % what.id
	p.add_to_group(&"dropped")  # saved by SaveSystem; authored pickups are tracked by path
	parent.add_child(p, true)
	p.global_position = at + Vector3.UP * 0.015
	p.rotation_degrees = Vector3(-90, randf_range(-180, 180), 0)
	return p
