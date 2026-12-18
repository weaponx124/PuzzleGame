class_name Readable
extends Interactable
## A note, sign, calling card or book page. Interact to read it full-screen; its text is
## copied into the shared journal so nobody has to walk back to it.

@export var title := "Note"
@export_multiline var text := ""
@export var add_to_journal := true
## Set once someone has read it (e.g. to open the way on only after the last card is read).
@export var read_flag: StringName


func _init() -> void:
	prompt = "Read"


func get_hint(player: Node) -> String:
	return glyph(player) + prompt + " " + title.to_lower()


func interact(player: Node) -> void:
	if add_to_journal:
		GameState.add_journal("read:" + String(get_path()), title, text)
	if read_flag != &"":
		GameState.set_flag(read_flag, true)
	player.begin_reading(title, text)
