class_name Telephone
extends Node3D
## A candlestick telephone that talks. It can ring (`ring_flag`, or as the room starts) and plays
## an incoming call when the handset is lifted; its rotary dial (`DialHole` parts) rings out to
## numbers in `numbers`. A call is a list of lines: "Name: words" is spoken (babble voice plus a
## subtitle for both players), "~sound*N" plays a sound N times (a cuckoo, a dog...), "..." is a
## pause. When a call ends its transcript goes in the journal and `<call>_heard` is set.
## Put it under an Inspectable; give it a `Handset` PuzzlePart child (TelephoneHandset).

signal call_started(call: String)
signal call_ended(call: String)
signal digit_dialed(digit: int)

## Rings as soon as this flag is on (empty: rings as the room starts). Lifting the handset
## answers with the `incoming` call.
@export var ring_flag: StringName
@export var ring_on_start := false
@export var incoming := ""
## Dialled number (as a string) -> call name.
@export var numbers: Dictionary = {}
## Call name -> its lines.
@export var calls: Dictionary = {}
## Speaker name -> voice pitch.
@export var voices: Dictionary = {}
@export var number_length := 4
## The call for any other number.
@export var wrong_number := ""
## Seconds per babble syllable; tests turn `time_scale` up.
@export var syllable := 0.085
var time_scale := 1.0

var ringing := false
var busy := false
var dialed := ""
var current := ""
var _ring_timer := 0.0
var _bursts := 0
var _told := false
var _stand_prompt := ""

## A ring is one burst of the bell, then quiet; after `bursts_per_spell` it rests a while.
const RING_EVERY := 4.5
const BURSTS_PER_SPELL := 4
const REST := 25.0
const RING_DB := -5.0


func _ready() -> void:
	add_to_group(&"persist")
	GameState.flag_changed.connect(_on_flag)
	if ring_flag != &"" and GameState.get_flag(ring_flag) and not _heard(incoming):
		start_ringing()
	elif ring_on_start and not _heard(incoming):
		start_ringing.call_deferred()


func _heard(call: String) -> bool:
	return call == "" or bool(GameState.get_flag(StringName(call + "_heard")))


func _on_flag(f: StringName, v: Variant) -> void:
	if f == ring_flag and v and not _heard(incoming):
		start_ringing()


func start_ringing() -> void:
	if ringing or busy:
		return
	ringing = true
	_ring_timer = 0.0
	_bursts = 0
	_set_stand_prompt(true)


func _process(delta: float) -> void:
	if not ringing:
		return
	# Walking up and picking the telephone up answers it: no need to find the earpiece.
	var stand := get_parent() as Inspectable
	if stand and stand.occupant != null:
		lift()
		return
	_ring_timer -= delta
	if _ring_timer <= 0.0:
		_bursts += 1
		_ring_timer = RING_EVERY
		if _bursts % BURSTS_PER_SPELL == 0:
			_ring_timer = REST
		Sfx.play_at(&"phone_ring", self, RING_DB, 0.0)
		if not _told:
			_told = true
			_tell_everyone("The telephone on the desk is ringing. Answer it!")
		var t := create_tween()
		for i in 8:
			t.tween_property(self, "rotation_degrees:z", 3.0 if i % 2 == 0 else -3.0, 0.05)
		t.tween_property(self, "rotation_degrees:z", 0.0, 0.05)


## The handset was lifted (TelephoneHandset.press).
func lift() -> void:
	if busy:
		return
	Sfx.play_at(&"phone_pickup", self)
	if ringing:
		ringing = false
		_set_stand_prompt(false)
		play_call(incoming)
	else:
		dialed = ""


func _set_stand_prompt(ring: bool) -> void:
	var stand := get_parent() as Inspectable
	if stand == null:
		return
	if _stand_prompt == "":
		_stand_prompt = stand.prompt
	stand.prompt = "Answer the telephone" if ring else _stand_prompt


func _tell_everyone(text: String) -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for pl: Player in main.players:
			pl.notify(text)


## A finger hole was dialled.
func dial(digit: int) -> void:
	if busy or ringing:
		return
	dialed += str(digit)
	digit_dialed.emit(digit)
	Sfx.play_at(&"dial_return", self, -2.0, 0.02)
	if dialed.length() >= number_length:
		var num := dialed
		dialed = ""
		var call: String = numbers.get(num, wrong_number)
		_connect(call)


func _connect(call: String) -> void:
	busy = true
	await get_tree().create_timer(0.6 / time_scale).timeout
	for i in 2:
		Sfx.play_at(&"phone_ring", self, -14.0, 0.0)
		await get_tree().create_timer(1.0 / time_scale).timeout
	busy = false
	play_call(call)


func play_call(call: String) -> void:
	if call == "" or not calls.has(call):
		return
	busy = true
	current = call
	call_started.emit(call)
	var transcript := PackedStringArray()
	for line: String in calls[call]:
		if not is_inside_tree():
			return
		if line.begins_with("~"):
			var parts := line.substr(1).split("*")
			var n := int(parts[1]) if parts.size() > 1 else 1
			for i in n:
				Sfx.play_ui(StringName(parts[0]), -2.0)
				await get_tree().create_timer(0.9 / time_scale).timeout
			transcript.append("(%s ×%d)" % [parts[0], n] if n > 1 else "(%s)" % parts[0])
		elif line == "...":
			await get_tree().create_timer(0.8 / time_scale).timeout
		else:
			transcript.append(line)
			await _say(line)
	Sfx.play_at(&"phone_hangup", self)
	GameState.add_journal("call_" + call, "Telephone: " + call.capitalize(), "\n".join(transcript))
	GameState.set_flag(StringName(call + "_heard"), true)
	busy = false
	current = ""
	call_ended.emit(call)


func _say(line: String) -> void:
	var speaker := line.get_slice(":", 0) if ":" in line else ""
	var pitch: float = voices.get(speaker, 1.0)
	_subtitle(line, 0.6 + line.length() * syllable * 0.5 / time_scale)
	# A murmur, not a word per syllable: one soft sound every couple of letters, with a pause
	# at each space now and then so it falls into words.
	var n := maxi(2, line.length() / 4)
	for i in n:
		if not is_inside_tree():
			return
		if randf() > 0.2:
			Sfx.play_ui(StringName("babble_%d" % (randi() % 8)), -14.0, pitch * randf_range(0.95, 1.05))
		await get_tree().create_timer(syllable * 2.0 / time_scale).timeout
	await get_tree().create_timer(0.45 / time_scale).timeout


func _subtitle(text: String, seconds: float) -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for pl: Player in main.players:
			if pl.view:
				pl.view.hud.subtitle(text, seconds)


func save_state() -> Dictionary:
	return {}


func load_state(_d: Dictionary) -> void:
	pass
