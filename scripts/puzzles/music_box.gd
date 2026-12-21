class_name MusicBox
extends PuzzlePart
## The crank of a music box. Click or nudge it to play `tune`: each note rings (sound
## `sound_prefix` + key index) and lights the matching jewel in a row built at `jewels_path`.
## Plays nothing until `cylinder_flag` is set; `requires_flag` is the crank itself (e.g. the
## flag of the ItemSocket its winding key goes in; a `Crank` child spins as it plays).
## After the first full play it sets
## `heard_flag` and writes the tune, jewel by jewel, into the shared journal.

signal played

@export var tune: PackedInt32Array = []
@export var cylinder_flag: StringName
@export var heard_flag: StringName
@export var note_gap := 0.6
@export var sound_prefix := "note_"
@export var jewel_spacing := 0.032
@export var missing_crank_hint := "The winding key is missing"
@export var journal_title := "The music box tune"
## Degrees the `Crank` child turns per play. Positive turns it the "wrong" way round: the music
## wing's box has a retrograde movement and plays its tune last note first.
@export var crank_turn := -720.0
## Where to build the row of jewels (an empty Node3D on the box's front).
@export var jewels_path: NodePath = ^"../Jewels"

var playing := false
var jewels: Array[MeshInstance3D] = []
var _tween: Tween


func _init() -> void:
	prompt = "Wind"


func _ready() -> void:
	var root := get_node_or_null(jewels_path) as Node3D
	if root == null:
		return
	for i in NoteKeys.GEMS.size():
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.009
		s.height = 0.012
		var mat := StandardMaterial3D.new()
		mat.albedo_color = NoteKeys.GEMS[i][1]
		mat.roughness = 0.1
		mat.metallic = 0.2
		mat.emission_enabled = true
		mat.emission = NoteKeys.GEMS[i][1]
		mat.emission_energy_multiplier = 0.0
		s.material = mat
		m.mesh = s
		m.position = Vector3((i - (NoteKeys.GEMS.size() - 1) * 0.5) * jewel_spacing, 0, 0)
		root.add_child(m)
		jewels.append(m)


## Until its winding key is in, the cursor goes to the key's socket instead.
func is_pickable() -> bool:
	return enabled and is_unlocked()


func get_hint(player: Node) -> String:
	if not is_unlocked():
		return missing_crank_hint
	return "" if playing else glyph(player) + "Wind the music box"


func nudge(player: Node, _steps: int) -> void:
	press(player)


func press(player: Node) -> void:
	if playing:
		return
	if not can_use():
		Sfx.play_at(&"locked", self)
		if player:
			player.notify(missing_crank_hint + ".")
		return
	if cylinder_flag != &"" and not GameState.get_flag(cylinder_flag):
		Sfx.play_at(&"tick", self)
		if player:
			player.notify("The key turns and the works whirr, but there's nothing inside to play.")
		return
	play()


func play() -> void:
	playing = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var crank := get_node_or_null("Crank") as Node3D
	if crank:
		_tween.tween_property(crank, "rotation_degrees:x", crank.rotation_degrees.x + crank_turn, 0.6)
	for n in tune:
		_tween.tween_callback(_ring.bind(n))
		_tween.tween_interval(note_gap)
	_tween.tween_callback(_finish)


func _ring(n: int) -> void:
	Sfx.play_at(StringName(sound_prefix + str(n)), self, 0.0, 0.0)
	if n < 0 or n >= jewels.size():
		return
	var mat := (jewels[n].mesh as SphereMesh).material as StandardMaterial3D
	var t := create_tween()
	t.tween_property(mat, "emission_energy_multiplier", 4.0, 0.05)
	t.tween_property(mat, "emission_energy_multiplier", 0.0, note_gap * 0.9)


func _finish() -> void:
	playing = false
	var names: PackedStringArray = []
	for n in tune:
		names.append(NoteKeys.GEMS[n][0])
	GameState.add_journal("tune:" + String(get_path()), journal_title,
		"It plays %d notes, lighting one jewel for each: %s." % [tune.size(), ", ".join(names)])
	if heard_flag != &"":
		GameState.set_flag(heard_flag, true)
	played.emit()
