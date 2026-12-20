class_name ClockHands
extends PuzzlePart
## The hands of a clock face that can be set, built in code. Turn the minute hand (drag sideways,
## or nudge five minutes at a time) and the hour hand follows, as on a real clock. Set it to
## `target` (minutes after twelve, 0-719) and `solved_flag` is set. Faces +Z.
## With `confirm` (the default), turning the hands past the right time does nothing by itself:
## press the brass crown on top to set the time, and wrong settings count against a GuessGuard,
## so the clock can't be solved by spinning the hands round the dial.

signal solved

@export var dial_material: Material
@export var radius := 0.13
@export var target := 650
@export var start := 0
@export var step_minutes := 5
@export var solved_flag: StringName
@export var hand_material: Material
@export var confirm := true
@export var wrong_text := "The clock ticks once and stops."

var minutes := 0
var is_solved := false
var _minute_hand: Node3D
var _hour_hand: Node3D
var _drag := 0.0
var crown: Crown
var guard: GuessGuard


class Crown extends PuzzlePart:
	var clock: ClockHands

	func is_pickable() -> bool:
		return enabled and not clock.is_solved

	func get_hint(player: Node) -> String:
		return glyph(player) + "Press the crown to set the time"

	func press(player: Node) -> void:
		if is_pickable():
			clock.try_set(player)

	func nudge(player: Node, _s: int) -> void:
		press(player)

const PIXELS_PER_STEP := 14.0


func _init() -> void:
	prompt = "Set the clock"


func _ready() -> void:
	add_to_group(&"persist")
	_build()
	minutes = posmod(start, 720)
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		is_solved = true
		minutes = target
	_apply()


func save_state() -> Dictionary:
	return {"minutes": minutes}


func load_state(d: Dictionary) -> void:
	if not is_solved:
		minutes = posmod(int(d.get("minutes", minutes)), 720)
		_apply()


func is_pickable() -> bool:
	return enabled and not is_solved


func is_draggable() -> bool:
	return is_pickable()


func get_hint(player: Node) -> String:
	return "Drag or scroll to turn the hands" if uses_mouse(player) else "Hold (A) + stick, or LB/RB to turn the hands"


func time_text() -> String:
	var h := minutes / 60
	return "%d:%02d" % [12 if h == 0 else h, minutes % 60]


func press(_player: Node) -> void:
	set_minutes(minutes + step_minutes)


func begin_drag(_player: Node) -> void:
	_drag = 0.0


func drag(_player: Node, delta: Vector2) -> void:
	_drag += delta.x
	while absf(_drag) >= PIXELS_PER_STEP:
		var s := signf(_drag)
		_drag -= s * PIXELS_PER_STEP
		set_minutes(minutes + int(s) * step_minutes)


func nudge(_player: Node, s: int) -> void:
	set_minutes(minutes + s * step_minutes)


func set_minutes(m: int) -> void:
	if not is_pickable():
		return
	minutes = posmod(m, 720)
	_apply()
	Sfx.play_at(&"tick", self, -6.0)
	if not confirm and minutes == target:
		_solve()


## Press the crown: set the clock to the time on its hands.
func try_set(player: Node) -> void:
	if is_solved:
		return
	if guard == null:
		guard = GuessGuard.for_node(self)
	if not guard.allow(player, self):
		return
	if minutes == target:
		guard.right()
		_solve()
		return
	if guard.wrong(player, self):
		return
	Sfx.play_at(&"locked", self, -4.0)
	if player:
		player.notify(wrong_text)


func _solve() -> void:
	is_solved = true
	Sfx.play_at(&"clock_chime", self)
	if solved_flag != &"":
		GameState.set_flag(solved_flag, true)
	solved.emit()


func _apply() -> void:
	if _minute_hand:
		_minute_hand.rotation.z = -TAU * (minutes % 60) / 60.0
		_hour_hand.rotation.z = -TAU * minutes / 720.0


func _build() -> void:
	var face := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(radius * 2, radius * 2)
	disc.material = dial_material
	face.mesh = disc
	face.rotation_degrees.x = 90
	add_child(face)
	var bezel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - 0.004
	t.outer_radius = radius + 0.014
	t.rings = 48
	t.ring_segments = 10
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.8, 0.6, 0.3)
	brass.metallic = 1.0
	brass.roughness = 0.3
	t.material = brass
	bezel.mesh = t
	bezel.rotation_degrees.x = 90
	add_child(bezel)
	_hour_hand = _hand(radius * 0.5, 0.012, 0.006)
	_minute_hand = _hand(radius * 0.78, 0.007, 0.01)
	var cap := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.01
	c.bottom_radius = 0.01
	c.height = 0.006
	c.material = brass
	cap.mesh = c
	cap.rotation_degrees.x = 90
	cap.position.z = 0.014
	add_child(cap)
	var hb := StaticBody3D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 2
	hb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.03
	cs.shape = cyl
	cs.rotation_degrees.x = 90
	cs.position.z = 0.01
	hb.add_child(cs)
	add_child(hb)
	if confirm:
		_build_crown(brass)


func _build_crown(brass: Material) -> void:
	crown = Crown.new()
	crown.name = "Crown"
	crown.clock = self
	crown.require_inspect = require_inspect
	crown.position = Vector3(0, radius + 0.03, 0.005)
	add_child(crown)
	var stem := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.006
	c.bottom_radius = 0.006
	c.height = 0.02
	c.material = brass
	stem.mesh = c
	stem.position.y = -0.012
	crown.add_child(stem)
	var knob := MeshInstance3D.new()
	var k := CylinderMesh.new()
	k.top_radius = 0.016
	k.bottom_radius = 0.016
	k.height = 0.014
	k.material = brass
	knob.mesh = k
	crown.add_child(knob)
	var hb := StaticBody3D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 2
	hb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.06, 0.05, 0.05)
	cs.shape = box
	hb.add_child(cs)
	crown.add_child(hb)


func _hand(length: float, width: float, z: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.z = z
	add_child(pivot)
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(width, length, 0.003)
	b.material = hand_material
	mi.mesh = b
	mi.position.y = length * 0.4
	pivot.add_child(mi)
	return pivot
