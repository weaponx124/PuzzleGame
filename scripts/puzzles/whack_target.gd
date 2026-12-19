class_name WhackTarget
extends PuzzlePart
## One thing that pops up in a WhackGame (its nearest WhackGame ancestor): a shoot, a mole...
## Hit it (click or nudge, also while walking) while it's up. Its visuals are its `Visual` child,
## grown from nothing when it pops; give it a layer-2 hitbox.

var up := false
var _tween: Tween


func _init() -> void:
	require_inspect = false


func _ready() -> void:
	_set_shown(0.0)


func is_pickable() -> bool:
	return enabled and up


func get_hint(player: Node) -> String:
	return glyph(player) + "Swat it!"


func pop(seconds: float) -> void:
	up = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_shown, 0.0, 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(maxf(0.05, seconds - 0.3))
	_tween.tween_callback(drop)


func drop() -> void:
	if not up:
		return
	up = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_shown, 1.0, 0.0, 0.15)


func press(_player: Node) -> void:
	if not up or not can_use():
		return
	var g := _game()
	drop()
	if g:
		g.hit(self)


func nudge(player: Node, _steps: int) -> void:
	press(player)


func _set_shown(f: float) -> void:
	var v := get_node_or_null("Visual") as Node3D
	if v:
		v.scale = Vector3.ONE * maxf(f, 0.001)
		v.visible = f > 0.01
	for b in find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).collision_layer = 2 if f > 0.5 else 0


func _game() -> WhackGame:
	var p := get_parent()
	while p and not p is WhackGame:
		p = p.get_parent()
	return p as WhackGame
