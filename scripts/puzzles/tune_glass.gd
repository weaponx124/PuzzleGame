class_name TuneGlass
extends PuzzlePart
## A musical glass. Click taps it (it rings); scroll / LB-RB or drag up and down pours water in or
## out. The more water, the lower the note: `water` 0..`max_water`, and it rings
## `sound_prefix` + (max_water - water), so a full glass sings note 0 (the lowest). A GlassSet above
## it checks every glass that has a `target_water` (>= 0) against it. Needs a "Water" child mesh
## whose height is 1 m at scale 1, standing on its base at `water_base`.

signal poured(water: int)
signal resonating

@export var max_water := 5
@export var water := 0:
	set(v):
		water = clampi(v, 0, max_water)
		_apply()
@export var target_water := -1  ## -1: a glass that doesn't count.
@export var sound_prefix := "glass_"
@export var water_base := 0.01
@export var water_height := 0.13  ## Height of the water when full.

## Set by its GlassSet once solved: it still rings but can't be poured any more.
var settled := false
@onready var water_mesh: Node3D = get_node_or_null("Water")
var _drag := 0.0
var _tween: Tween

const PIXELS_PER_STEP := 26.0


func _init() -> void:
	prompt = "Tap the glass"


func _ready() -> void:
	add_to_group(&"persist")
	_apply()


func note() -> int:
	return max_water - water


func is_right() -> bool:
	return target_water < 0 or water == target_water


func counts() -> bool:
	return target_water >= 0


func is_draggable() -> bool:
	return can_use() and not settled


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return "Locked"
	if uses_mouse(player):
		return "Click to tap · scroll or drag up/down to pour"
	return "(A) to tap · LB/RB to pour"


func press(_player: Node) -> void:
	ring()


func begin_drag(_player: Node) -> void:
	_drag = 0.0


func drag(_player: Node, delta: Vector2) -> void:
	_drag -= delta.y
	while absf(_drag) >= PIXELS_PER_STEP:
		var s := int(signf(_drag))
		_drag -= s * PIXELS_PER_STEP
		pour(s)


func nudge(_player: Node, s: int) -> void:
	pour(s)


## Water in (s > 0) or out (s < 0), then the glass rings its new note.
func pour(s: int) -> void:
	if not can_use():
		Sfx.play_at(&"locked", self)
		return
	if settled:
		ring()
		return
	var before := water
	water = water + s
	if water == before:
		ring()
		return
	Sfx.play_at(&"pour", self, -4.0, 0.1)
	poured.emit(water)
	if is_inside_tree():
		get_tree().create_timer(0.25).timeout.connect(ring)


func ring() -> void:
	Sfx.play_at(StringName(sound_prefix + str(note())), self)
	if water_mesh and is_inside_tree() and water > 0:
		# A brief shimmer on the water's surface. Always measured from the resting size, so quick
		# taps can't compound it.
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_shimmer, 0.0, 1.0, 0.35)


## Hum along with an instrument sounding this glass's note (see GlassSet.organ): a soft ring and
## a longer shimmer, a moment after the note.
func resonate() -> void:
	if not is_inside_tree():
		return
	resonating.emit()
	await get_tree().create_timer(0.2).timeout
	Sfx.play_at(StringName(sound_prefix + str(note())), self, -12.0)
	if water_mesh and water > 0:
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_shimmer, 0.0, 1.0, 1.2)


func _shimmer(t: float) -> void:
	if water_mesh == null:
		return
	var k := 1.0 + 0.04 * sin(t * PI * 3.0) * (1.0 - t)
	water_mesh.scale = Vector3(k, _height(), k)


func _height() -> float:
	return maxf(0.004, water_height * water / float(max_water))


func _apply() -> void:
	if water_mesh == null:
		return
	if _tween:
		_tween.kill()
	var h := _height()
	water_mesh.visible = water > 0
	water_mesh.scale = Vector3(1, h, 1)
	water_mesh.position.y = water_base + h / 2.0


func save_state() -> Dictionary:
	return {"water": water}


func load_state(d: Dictionary) -> void:
	water = int(d.get("water", water))
