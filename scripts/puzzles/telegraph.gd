class_name Telegraph
extends PuzzlePart
## A telegraph receiver. Pull its lever and it taps out `message` in Morse code: the sounder
## clicks (short and long) and the lamp at `lamp_path` flashes with each dot and dash. The Morse
## chart hangs somewhere else, so one watches and calls "short, long..." while the other decodes.
## Solo, it also prints the message on a ticker tape (`tape_item`, a Pickup at `tape_anchor`) to
## carry to the chart. Works while walking; nudge does the same as a click.

signal finished

@export var message := "BELL"
@export var lamp_path: NodePath
@export var heard_flag: StringName
@export var repeats := 2
@export var dot := 0.28  ## Seconds; a dash is three dots, as in real Morse.
@export var tape_item: ItemDef
@export var tape_anchor: NodePath
## Print the tape in co-op too (it always prints solo).
@export var always_print := false
var time_scale := 1.0  ## Tests speed the message up.

const MORSE := {
	"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....",
	"I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--", "N": "-.", "O": "---", "P": ".--.",
	"Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
	"Y": "-.--", "Z": "--..",
}

var playing := false


func _init() -> void:
	require_inspect = false
	prompt = "Pull the receiver lever"


static func encode(text: String) -> String:
	var words: PackedStringArray = []
	for ch in text.to_upper():
		if MORSE.has(ch):
			words.append(MORSE[ch])
	return " ".join(words)


## The tape's printing: dots and dashes as a reader sees them.
static func pretty(text: String) -> String:
	return encode(text).replace(".", "•").replace("-", "—").replace(" ", "   ")


func get_hint(player: Node) -> String:
	if playing:
		return "Tapping..."
	return glyph(player) + prompt


func press(_player: Node) -> void:
	if playing or not can_use():
		return
	_play()


func nudge(player: Node, _steps: int) -> void:
	press(player)


func _play() -> void:
	playing = true
	var lever := get_node_or_null("Lever") as Node3D
	if lever:
		var t := create_tween()
		t.tween_property(lever, "rotation_degrees:x", 35.0, 0.15)
		t.tween_property(lever, "rotation_degrees:x", 0.0, 0.3)
	Sfx.play_at(&"lever", self, -4.0)
	if GameState.solo or always_print:
		_print_tape()
	var code := encode(message)
	for r in repeats:
		await _wait(1.2)
		for ch in code:
			if not is_inside_tree():
				return
			if ch == " ":
				await _wait(dot * 3.0)
				continue
			var long := ch == "-"
			Sfx.play_at(&"telegraph_dash" if long else &"telegraph_dot", self)
			_flash(dot * (3.0 if long else 1.0))
			await _wait(dot * (3.0 if long else 1.0) + dot)
		await _wait(dot * 4.0)
	playing = false
	if heard_flag != &"":
		GameState.set_flag(heard_flag, true)
	finished.emit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / time_scale).timeout


func _flash(seconds: float) -> void:
	var lamp := get_node_or_null(lamp_path) as MeshInstance3D
	if lamp == null:
		return
	var mat := lamp.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	mat.emission_energy_multiplier = 5.0
	var t := create_tween()
	t.tween_interval(seconds / time_scale)
	t.tween_property(mat, "emission_energy_multiplier", 0.1, 0.05)


## One tape at a time: none printed while one lies on the desk or sits in someone's pockets.
func _print_tape() -> void:
	if tape_item == null:
		return
	for n in get_tree().get_nodes_in_group(&"dropped"):
		if n is Pickup and (n as Pickup).item == tape_item:
			return
	var main := get_tree().get_first_node_in_group(&"main")
	if main:
		for p: Player in main.players:
			if p.inventory.has(tape_item.id):
				return
	var at := get_node_or_null(tape_anchor) as Node3D
	var where: Vector3 = at.global_position if at else global_position
	var pk := Pickup.spawn(tape_item, get_tree().get_first_node_in_group(&"level"), where)
	pk.rotation_degrees = Vector3(0, at.global_rotation_degrees.y if at else 0.0, 0)  # lying along the desk
	Sfx.play_at(&"slide", pk, -4.0)
