class_name ItemSocket
extends PuzzlePart
## A place an item goes: gear onto an axle, key into a lock, slide into a lantern.
## Use it while holding the right item. Shows the item's model at the "Anchor" child.

signal filled(item: ItemDef)

@export var accepts: StringName
@export var filled_flag: StringName
@export var empty_hint := "Something fits here"
@export var sfx_place: StringName = &"socket"

var placed: ItemDef

@onready var anchor: Node3D = get_node_or_null("Anchor") if has_node("Anchor") else self


func _ready() -> void:
	add_to_group(&"persist")


func save_state() -> Dictionary:
	return {"placed": placed.resource_path if placed else ""}


func load_state(d: Dictionary) -> void:
	var path: String = d.get("placed", "")
	if path != "" and placed == null:
		var it: ItemDef = load(path)
		placed = it
		if it.model:
			anchor.add_child(it.model.instantiate())
		_retire_hitbox()


## A filled socket stops catching the focus ray, so whatever it's part of
## (e.g. a telescope) can be used.
func _retire_hitbox() -> void:
	var hb := get_node_or_null("Hitbox") as CollisionObject3D
	if hb:
		hb.collision_layer = 0


func is_pickable() -> bool:
	return enabled and placed == null


func get_hint(player: Node) -> String:
	if placed:
		return ""
	var held: ItemDef = player.inventory.held_item()
	if held:
		return glyph(player) + "Use " + held.display_name
	return empty_hint


func press(player: Node) -> void:
	if placed or not can_use():
		return
	var held: ItemDef = player.inventory.held_item()
	if held == null:
		player.notify(empty_hint + ".")
		return
	if held.id != accepts:
		Sfx.play_at(&"deny", self)
		player.notify("The %s doesn't fit here." % held.display_name.to_lower())
		return
	player.inventory.remove(held)
	place(held)


func place(what: ItemDef) -> void:
	placed = what
	if what.model:
		anchor.add_child(what.model.instantiate())
	_retire_hitbox()
	Sfx.play_at(sfx_place, self)
	if filled_flag != &"":
		GameState.set_flag(filled_flag, true)
	filled.emit(what)
