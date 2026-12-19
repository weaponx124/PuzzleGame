class_name Dial
extends PuzzlePart
## Numbered rotary dial. Drag left/right (mouse or stick), scroll, or use the
## shoulder buttons / d-pad to step it. Notch at the top points at the current value.

signal value_changed(value: int)

@export_range(2, 36) var positions := 10:
	set(v):
		positions = v
		if is_node_ready():
			_build_ring()
@export var value := 0:
	set(v):
		value = posmod(v, positions)
		_angle = value * _step()
		_apply_angle()
## Text for each position instead of numbers (letters, symbols). Sets `positions`.
@export var symbols: PackedStringArray = []
## Labels turn with the knob (a cipher ring) instead of being printed on the plate.
@export var labels_on_knob := false
@export var label_radius := 0.05
@export var label_size := 48
@export var label_color := Color(0.95, 0.85, 0.6)
@export var label_font: Font  ## Leave empty for the default UI font.

const DRAG_RADIANS_PER_PIXEL := 0.012

@onready var knob: Node3D = $Knob

var _angle := 0.0  # clockwise, as seen from the front
var _tween: Tween


var _labels: Array[Label3D] = []


func _ready() -> void:
	if not symbols.is_empty():
		positions = symbols.size()
	add_to_group(&"persist")
	_build_ring()
	_apply_angle()


func save_state() -> Dictionary:
	return {"value": value}


func load_state(d: Dictionary) -> void:
	value = int(d.get("value", value))


func is_draggable() -> bool:
	return can_use()


func get_hint(player: Node) -> String:
	return "Drag or scroll to turn" if uses_mouse(player) else "Hold (A) + stick, or LB/RB to turn"


func begin_drag(_player: Node) -> void:
	if _tween:
		_tween.kill()


func drag(_player: Node, delta: Vector2) -> void:
	if not can_use():
		return
	_angle += delta.x * DRAG_RADIANS_PER_PIXEL
	_apply_angle()
	_set_value_from_angle()


func end_drag(_player: Node) -> void:
	_snap()


func nudge(_player: Node, steps: int) -> void:
	if not can_use():
		return
	_angle = roundf(_angle / _step()) * _step() + steps * _step()
	_set_value_from_angle()
	_snap()


func _step() -> float:
	return TAU / positions


func _set_value_from_angle() -> void:
	var v := posmod(int(roundf(_angle / _step())), positions)
	if v != value:
		var free_angle := _angle
		value = v  # the setter snaps the angle; keep the free drag angle
		_angle = free_angle
		_apply_angle()
		Sfx.play_at(&"tick", self, -4.0)
		value_changed.emit(value)


func _snap() -> void:
	var target := roundf(_angle / _step()) * _step()
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		_angle = target
		_apply_angle()
		return
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(a: float) -> void:
		_angle = a
		_apply_angle(), _angle, target, 0.18)


func _apply_angle() -> void:
	if knob:
		knob.rotation.z = -_angle
	_light_current()


## The number the notch points at is lit up (brighter and larger), so you can read the setting
## at a glance from any angle.
func _light_current() -> void:
	if _labels.is_empty():
		return
	var cur := posmod(roundi(_angle / _step()), positions)
	for i in _labels.size():
		var l: Label3D = _labels[i]
		var on := i == cur
		l.modulate = Color(1.0, 1.0, 0.92) if on else label_color.darkened(0.15)
		l.outline_size = 10 if on else 3
		l.outline_modulate = Color(0.55, 0.35, 0.08) if on else l.modulate
		l.scale = Vector3.ONE * (1.3 if on else 1.0)


func _build_ring() -> void:
	var ring: Node3D = get_node_or_null("Ring")
	if labels_on_knob:
		ring = get_node_or_null("Knob/Labels")
	if ring == null:
		return
	for c in ring.get_children():
		c.queue_free()
	_labels.clear()
	for i in positions:
		# On the plate, numbers run clockwise so the notch points at the value. On a
		# turning ring, the label for value v must sit where the ring brings it to the top.
		var a := i * _step() * (-1.0 if labels_on_knob else 1.0)
		var l := Label3D.new()
		l.text = symbols[i] if i < symbols.size() else str(i)
		l.font_size = label_size
		l.pixel_size = 0.0004
		l.outline_size = 0
		l.modulate = label_color
		if label_font:
			l.font = label_font
		l.position = Vector3(sin(a) * label_radius, cos(a) * label_radius, 0.0)
		if labels_on_knob:
			l.rotation.z = -a
		ring.add_child(l)
		_labels.append(l)
	_light_current()
