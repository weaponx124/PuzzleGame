class_name BellGate
extends PuzzlePart
## A two-way flap in a `BellEngine`: marbles that reach it roll left or right. Click flips it,
## nudge sets it (- left, + right), dragging sideways sets it too. Works while walking, so two
## players can stand at different gates. The flap (child "Flap") tilts to show the way.

signal flipped(right: bool)

@export var right := false:
	set(v):
		right = v
		_apply(true)
@export var tilt_degrees := 28.0
var _drag := 0.0


func _init() -> void:
	require_inspect = false


func _ready() -> void:
	_apply(false)


func get_hint(player: Node) -> String:
	return glyph(player) + ("Flip the gate left" if right else "Flip the gate right")


func press(_player: Node) -> void:
	if can_use():
		_set_side(not right)


func nudge(_player: Node, steps: int) -> void:
	if can_use() and steps != 0:
		_set_side(steps > 0)


func is_draggable() -> bool:
	return can_use()


func begin_drag(_player: Node) -> void:
	_drag = 0.0


func drag(_player: Node, delta: Vector2) -> void:
	_drag += delta.x


func end_drag(player: Node) -> void:
	if absf(_drag) < 6.0:
		press(player)
	elif can_use():
		_set_side(_drag > 0.0)


func _set_side(r: bool) -> void:
	if r == right:
		return
	right = r
	Sfx.play_at(&"latch", self, -4.0)
	flipped.emit(right)


func _apply(animate: bool) -> void:
	var flap := get_node_or_null("Flap") as Node3D
	if flap == null:
		return
	var to := -tilt_degrees if right else tilt_degrees
	if animate and is_inside_tree():
		create_tween().tween_property(flap, "rotation_degrees:z", to, 0.12)
	else:
		flap.rotation_degrees.z = to
