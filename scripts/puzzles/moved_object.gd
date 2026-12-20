class_name MovedObject
extends PuzzlePart
## Something in the room you can check against an old photograph (a `MovedSet` above it). If it
## really has moved since (`moved`), using it puts it back where the photograph shows it
## (`home_position` / `home_rotation`, in its parent's space) and counts it found; if not, you're
## told it looks just as it did. Every one says the same thing on hover, so the prompt gives
## nothing away. Works while walking; nudge does the same as a click.

@export var moved := false
@export var home_position := Vector3.ZERO
@export var home_rotation := Vector3.ZERO

var found := false


func _init() -> void:
	require_inspect = false
	prompt = "Compare with the photograph"


func _ready() -> void:
	add_to_group(&"persist")


func save_state() -> Dictionary:
	return {"found": found}


func load_state(d: Dictionary) -> void:
	if bool(d.get("found", false)) and not found:
		found = true
		position = home_position
		rotation_degrees = home_rotation


func is_pickable() -> bool:
	return enabled and not found


func get_hint(player: Node) -> String:
	return "" if found else glyph(player) + prompt


func press(player: Node) -> void:
	if found or not can_use():
		return
	var set_ := get_parent() as MovedSet
	var guard: GuessGuard = set_.get_guard() if set_ else null
	if guard and not guard.allow(player, self):
		return
	if not moved:
		if guard and guard.wrong(player, self):
			return
		Sfx.play_at(&"deny", self, -8.0)
		if player:
			player.notify("That looks just as it does in the photograph.")
		return
	found = true
	if guard:
		guard.right()
	Sfx.play_at(&"spot_found", self)
	if player:
		player.notify("That's moved! Back where it belongs.")
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "position", home_position, 0.8)
	t.tween_property(self, "rotation_degrees", home_rotation, 0.8)
	if set_:
		set_.check()


func nudge(player: Node, _steps: int) -> void:
	press(player)
