class_name Keypad
extends Node3D
## A 12-key keypad (1-9, clear, 0, enter) with a little display, built in code.
## Put it inside an Inspectable. Enter the right `code` to set `solved_flag`.

signal solved

@export var code := "1234"
@export var solved_flag: StringName = &"keypad_open"
@export var key_spacing := 0.034

var entry := ""
var is_solved := false
var display: Label3D

const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "✕", "0", "✓"]


func _ready() -> void:
	add_to_group(&"persist")
	display = Label3D.new()
	display.name = "Display"
	display.font_size = 64
	display.pixel_size = 0.00035
	display.outline_size = 0
	display.position = Vector3(0, key_spacing * 2.2, 0.004)
	add_child(display)
	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(key_spacing * 3, 0.03, 0.004)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.03, 0.05, 0.03)
	sm.material = smat
	screen.mesh = sm
	screen.position = display.position - Vector3(0, 0, 0.003)
	add_child(screen)
	for i in KEYS.size():
		var k := KeypadKey.new()
		k.symbol = KEYS[i]
		k.keypad = self
		k.name = "Key_" + {"✕": "clear", "✓": "enter"}.get(KEYS[i], KEYS[i])
		k.position = Vector3((i % 3 - 1) * key_spacing, (1 - i / 3) * key_spacing - key_spacing * 0.5, 0)
		add_child(k)
	if GameState.get_flag(solved_flag):
		is_solved = true
	_refresh()


func key_pressed(symbol: String, player: Node) -> void:
	if is_solved:
		return
	match symbol:
		"✕":
			entry = ""
		"✓":
			if entry == code:
				is_solved = true
				Sfx.play_at(&"unlock", self)
				GameState.set_flag(solved_flag, true)
				solved.emit()
			else:
				Sfx.play_at(&"deny", self)
				if player:
					player.notify("Wrong code.")
				_flash_error()
				return
		_:
			if entry.length() < 8:
				entry += symbol
	_refresh()


func _flash_error() -> void:
	display.text = "ERROR"
	display.modulate = Color(1, 0.25, 0.2)
	entry = ""
	get_tree().create_timer(0.8).timeout.connect(_refresh)


func _refresh() -> void:
	if not is_instance_valid(display):
		return
	if is_solved:
		display.text = "OPEN"
		display.modulate = Color(0.4, 1, 0.5)
	else:
		display.text = entry if entry != "" else "----"
		display.modulate = Color(0.5, 1, 0.6)


func save_state() -> Dictionary:
	return {"entry": entry}


func load_state(d: Dictionary) -> void:
	entry = d.get("entry", "")
	_refresh()


