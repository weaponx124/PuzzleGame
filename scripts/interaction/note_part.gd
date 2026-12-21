class_name NotePart
extends PuzzlePart
## Writing inside a close-up (a note, a label, a card) that can be read full-screen: click it and
## it opens in the reader (and the journal); closing the reader goes back to the close-up. Put it
## as a child of the Label3D it reads: it takes the label's text if `text` is empty and builds its
## own click area over the label. Any writing that's small on screen in a close-up should have one.

@export var title := "Note"
@export_multiline var text := ""
## Off by default: the close-up's own clue usually puts the same words in the journal already.
@export var add_to_journal := false


func _init() -> void:
	prompt = "Read"


func _ready() -> void:
	var label := get_parent() as Label3D
	if label == null:
		return
	if text == "":
		text = label.text
	if get_node_or_null("Hitbox") == null:
		var box := label.get_aabb()
		var body := StaticBody3D.new()
		body.name = "Hitbox"
		body.collision_layer = 2
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		var pad := Vector3(0.01, 0.01, 0.0) / label.global_basis.get_scale()
		b.size = Vector3(maxf(box.size.x, 0.02), maxf(box.size.y, 0.02), 0.006) + pad
		shape.shape = b
		shape.position = box.get_center()
		body.add_child(shape)
		add_child(body)


func get_hint(player: Node) -> String:
	# "Read the note on the safe", but "Read Lady Whitlock's note": names keep their capitals.
	var t := "the" + title.substr(3) if title.begins_with("The ") else title
	if uses_mouse(player):
		return "Click to read " + t
	return glyph(player) + "Read " + t


func press(player: Node) -> void:
	if player == null or not player.has_method("begin_reading"):
		return
	if add_to_journal:
		GameState.add_journal("read:" + String(get_path()), title, text)
	player.begin_reading(title, text)
