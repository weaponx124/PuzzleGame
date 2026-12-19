class_name SequenceGame
extends Node3D
## "Simon": a signal lamp flashes a colour sequence and you repeat it on the buttons
## (`SequenceButton` children). Each round shows a longer start of `sequence` (lengths in
## `rounds`); a wrong press buzzes and the round plays again. All rounds: `solved_flag`.
## The lamp (`lamp_path`, children Lens0..N with their own emissive materials) can hang where the
## button player can't see it, so the partner calls the colours; solo, the buttons light too.

signal round_cleared(round: int)
signal solved

@export var solved_flag: StringName
@export var sequence: PackedInt32Array = [0, 2, 1, 3, 2]
@export var rounds: PackedInt32Array = [3, 4, 5]
@export var lamp_path: NodePath
@export var sound_prefix := "note_"
@export var flash_time := 0.55
@export var gap := 0.25
## Light the buttons as well as the lamp (always in solo).
@export var show_on_buttons := false
var time_scale := 1.0  ## Tests speed the show up.

var round_index := 0
var pos := 0
var playing := false
var started := false
var buttons: Array[SequenceButton] = []


func _ready() -> void:
	for n in find_children("*", "SequenceButton", true, false):
		buttons.append(n as SequenceButton)
	buttons.sort_custom(func(a: SequenceButton, b: SequenceButton) -> bool: return a.index < b.index)
	if is_solved():
		for b in buttons:
			b.enabled = false


func is_solved() -> bool:
	return solved_flag != &"" and bool(GameState.get_flag(solved_flag))


func round_length() -> int:
	return rounds[mini(round_index, rounds.size() - 1)]


## A button was pressed. The first press starts the show.
func pressed(index: int) -> void:
	if is_solved() or playing:
		return
	if not started:
		started = true
		play_round()
		return
	_light(index, true)
	if index != sequence[pos]:
		Sfx.play_at(&"buzz", self)
		pos = 0
		await get_tree().create_timer(1.0 / time_scale).timeout
		play_round()
		return
	pos += 1
	if pos < round_length():
		return
	round_cleared.emit(round_index)
	round_index += 1
	pos = 0
	if round_index >= rounds.size():
		Sfx.play_at(&"unlock", self)
		for b in buttons:
			b.enabled = false
		GameState.set_flag(solved_flag, true)
		solved.emit()
		return
	Sfx.play_at(&"ping", self)
	await get_tree().create_timer(0.9 / time_scale).timeout
	play_round()


func play_round() -> void:
	playing = true
	pos = 0
	await get_tree().create_timer(0.4 / time_scale).timeout
	for i in round_length():
		if not is_inside_tree():
			return
		var c := sequence[i]
		_light(c, show_on_buttons or GameState.solo)
		await get_tree().create_timer((flash_time + gap) / time_scale).timeout
	playing = false


## Flash colour `c` on the lamp (and its button too if `on_button`).
func _light(c: int, on_button: bool) -> void:
	var lamp := get_node_or_null(lamp_path)
	var where: Node3D = self
	if lamp:
		var lens := lamp.get_node_or_null("Lens%d" % c) as MeshInstance3D
		if lens:
			_glow(lens)
			where = lens
	if on_button and c < buttons.size():
		var m := buttons[c].get_node_or_null("Cap") as MeshInstance3D
		if m:
			_glow(m)
	Sfx.play_at(StringName(sound_prefix + str(c)), where, -2.0)


func _glow(m: MeshInstance3D) -> void:
	var mat := m.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	mat.emission_energy_multiplier = 4.0
	var t := create_tween()
	t.tween_interval(flash_time / time_scale)
	t.tween_property(mat, "emission_energy_multiplier", 0.15, 0.12)
