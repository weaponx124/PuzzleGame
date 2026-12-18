class_name CombinationLockbox
extends Inspectable
## A box with N dials. Set them to `code` and the lid swings open.

signal solved

@export var code: PackedInt32Array = [3, 1, 4]
## GameState flag set when solved.
@export var solved_flag: StringName = &"lockbox_open"

var is_solved := false
var dials: Array[Dial] = []

@onready var lid: Node3D = $LidPivot
@onready var reward: PuzzlePart = get_node_or_null("Reward")


func _ready() -> void:
	for d in find_children("*", "Dial", true, false):
		dials.append(d)
	dials.sort_custom(func(a: Dial, b: Dial) -> bool: return String(a.name) < String(b.name))
	for d in dials:
		d.value_changed.connect(_on_dial_changed.unbind(1))
	if reward:
		reward.visible = false
		reward.enabled = false
	if GameState.get_flag(solved_flag):  # loaded from a save
		is_solved = true
		for d in dials:
			d.enabled = false
		lid.rotation_degrees.x = -105.0
		if reward:
			reward.visible = true
			reward.enabled = true


func _on_dial_changed() -> void:
	if is_solved or dials.size() != code.size():
		return
	for i in dials.size():
		if dials[i].value != code[i]:
			return
	_solve()


func _solve() -> void:
	is_solved = true
	for d in dials:
		d.enabled = false
	if is_instance_valid(reward):
		reward.visible = true
		reward.enabled = true
	Sfx.play_at(&"unlock", self)
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_property(lid, "rotation_degrees:x", -105.0, 1.1)
	GameState.set_flag(solved_flag, true)
	solved.emit()
