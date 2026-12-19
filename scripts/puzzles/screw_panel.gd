class_name ScrewPanel
extends Node3D
## A panel held on by `Screw` parts (its children, at any depth). Take every screw out with the
## right tool and `solved_flag` is set (hang the cover on a FlagMover on that flag to drop it).

signal solved

@export var solved_flag: StringName
var screws: Array[Screw] = []
var out := {}  ## screw name -> true


func _ready() -> void:
	add_to_group(&"persist")
	for n in find_children("*", "Screw", true, false):
		screws.append(n as Screw)
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		for s in screws:
			out[String(s.name)] = true
			s.vanish()


func screw_out(s: Screw) -> void:
	out[String(s.name)] = true
	if out.size() >= screws.size() and solved_flag != &"" and not GameState.get_flag(solved_flag):
		await get_tree().create_timer(0.5).timeout
		Sfx.play_at(&"vent_drop", self)
		GameState.set_flag(solved_flag, true)
		solved.emit()


func save_state() -> Dictionary:
	return {"out": out.keys()}


func load_state(d: Dictionary) -> void:
	for n: String in d.get("out", []):
		out[n] = true
		for c in screws:
			if String(c.name) == n:
				c.vanish()
