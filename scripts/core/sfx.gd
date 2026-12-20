extends Node
## Positional one-shot sounds by name: Sfx.play_at(&"click", node).
## Looks for res://audio/sfx/<name>.ogg or .wav; a missing file is silently skipped, so
## parts can name their sounds before the audio exists. Both split-screen cameras listen.

const DIR := "res://audio/sfx/"

var _cache: Dictionary = {}


func play_at(sound: StringName, at: Node3D, volume_db := 0.0, pitch_jitter := 0.06, pitch := 1.0) -> void:
	if sound == &"" or at == null or not at.is_inside_tree():
		return
	var stream := _stream(sound)
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	p.unit_size = 4.0
	p.max_distance = 15.0
	var host: Node = at.get_tree().get_first_node_in_group(&"level")
	if host == null:
		host = at
	host.add_child(p)
	p.global_position = at.global_position
	p.finished.connect(p.queue_free)
	p.play()


## A sound everyone hears the same, not placed in the room (fanfares, voices on the telephone).
## Returns the player so callers can wait for `finished`; null if the sound doesn't exist.
func play_ui(sound: StringName, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var stream := _stream(sound)
	if stream == null or not is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


func _stream(sound: StringName) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	var s: AudioStream = null
	for ext in ["ogg", "wav"]:
		var path: String = DIR + String(sound) + "." + ext
		if ResourceLoader.exists(path):
			s = load(path)
			break
	_cache[sound] = s
	return s
