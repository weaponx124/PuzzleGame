class_name EngineStart
extends PuzzlePart
## The handle that sets a `BellEngine` (its parent) running. It does nothing until the engine is
## ready (its handle fitted, marbles loaded). Works while walking; nudge does the same as a click.


func _init() -> void:
	require_inspect = false
	prompt = "Crank the engine"


func engine() -> BellEngine:
	return get_parent() as BellEngine


func get_hint(player: Node) -> String:
	var e := engine()
	if e == null or e.is_solved():
		return ""
	if not e.is_ready():
		return "Something's missing: the engine won't start"
	if e.running:
		return "Running..."
	return glyph(player) + prompt


func press(player: Node) -> void:
	var e := engine()
	if e == null or e.is_solved() or e.running:
		return
	if not e.is_ready():
		Sfx.play_at(&"locked", self)
		if player:
			player.notify("The engine needs its starting handle and its marbles.")
		return
	var h := get_node_or_null("Handle") as Node3D
	if h:
		create_tween().tween_property(h, "rotation:z", h.rotation.z - TAU, 0.6)
	e.start()


func nudge(player: Node, _steps: int) -> void:
	press(player)
