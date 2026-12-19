class_name Screw
extends PuzzlePart
## One screw of a ScrewPanel (its nearest ScrewPanel ancestor). Hold the `tool` and click it
## (or nudge) and it spins out and drops away. Works while walking. Give it a layer-2 hitbox.

@export var tool: StringName = &"screwdriver"
@export var spin_axis := Vector3(0, 0, 1)
@export var out_by := Vector3(0, 0, 0.03)

var removed := false


func _init() -> void:
	require_inspect = false


func is_pickable() -> bool:
	return enabled and not removed


func get_hint(player: Node) -> String:
	var held: ItemDef = player.inventory.held_item()
	if held and held.id == tool:
		return glyph(player) + "Unscrew"
	return "A screw. Too tight for fingers"


func press(player: Node) -> void:
	if removed:
		return
	var held: ItemDef = player.inventory.held_item()
	if held == null or held.id != tool:
		Sfx.play_at(&"deny", self)
		player.notify("It won't budge with your fingers. You need a screwdriver.")
		return
	removed = true
	Sfx.play_at(&"screw_turn", self)
	var t := create_tween()
	t.tween_property(self, "rotation", rotation + spin_axis.normalized() * TAU * 2.0, 0.6)
	t.parallel().tween_property(self, "position", position + out_by, 0.6)
	t.tween_callback(func() -> void: Sfx.play_at(&"screw_out", self))
	t.tween_property(self, "position", position + out_by + Vector3(0, -0.6, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(vanish)
	var panel := _panel()
	if panel:
		panel.screw_out(self)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func vanish() -> void:
	removed = true
	visible = false
	for b in find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).collision_layer = 0


func _panel() -> ScrewPanel:
	var p := get_parent()
	while p and not p is ScrewPanel:
		p = p.get_parent()
	return p as ScrewPanel
