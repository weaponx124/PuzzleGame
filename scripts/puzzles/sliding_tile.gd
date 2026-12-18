class_name SlidingTile
extends PuzzlePart
## One tile of a SlidingTiles puzzle. Click (or nudge) to slide it into the gap.

var number := 0
var face := "1"
var edge := 0.056
var puzzle: SlidingTiles

var _tween: Tween

const TILE_MAT := preload("res://materials/brass.tres")
const SERIF := preload("res://assets/fonts/LibreBaskerville-Regular.ttf")


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var box := BevelBoxMesh.new()
	box.size = Vector3(edge, edge, 0.01)
	box.bevel = 0.0025
	box.material = TILE_MAT
	mesh.mesh = box
	mesh.position.z = 0.005
	add_child(mesh)
	var l := Label3D.new()
	l.text = face
	l.font_size = 64
	l.pixel_size = 0.00045
	l.font = SERIF
	l.outline_size = 0
	l.modulate = Color(0.14, 0.09, 0.04)
	l.position.z = 0.0105
	add_child(l)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(edge, edge, 0.012)
	shape.shape = bs
	shape.position.z = 0.006
	body.add_child(shape)
	add_child(body)


func get_hint(player: Node) -> String:
	return (glyph(player) + "Slide") if puzzle.can_move(number) else ""


func press(_player: Node) -> void:
	puzzle.move_tile(number)


func nudge(_player: Node, _steps: int) -> void:
	puzzle.move_tile(number)


func slide_to(pos: Vector3) -> void:
	if _tween:
		_tween.kill()
	if not is_inside_tree():
		position = pos
		return
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", pos, 0.12)
