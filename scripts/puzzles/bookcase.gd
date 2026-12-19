class_name Bookcase
extends Inspectable
## A bookcase built in code. Some books on the middle shelf are secretly levers: pull them (click,
## drag down, or nudge) and they tip out. Pull the right four in the right order (`code`, indices
## into `books`) and the cupboard below swings open; pull a wrong set and they all thump back.
## A pulled book can be pushed back in before the fourth one is pulled.
##
## Each entry of `books` is "colour:emblem"; book i's spine is column i of `spine_texture`
## (see tools/gen_study_textures.py). Put the cupboard's contents under this node as Pickups
## that require `solved_flag`.

signal solved

const COLOURS := {
	"red": Color(0.5, 0.1, 0.08), "blue": Color(0.1, 0.17, 0.42), "green": Color(0.1, 0.3, 0.15),
	"black": Color(0.05, 0.045, 0.04),
}

@export var books: PackedStringArray = []
@export var code: PackedInt32Array = []
@export var spine_texture: Texture2D
@export var solved_flag: StringName = &"shelf_open"
@export var width := 1.0
@export var height := 2.05
@export var depth := 0.34
@export var puzzle_shelf := 1.12
@export var wood: Material
@export var brass: Material

var pulled: Array[int] = []
var is_solved := false
var levers: Array[BookLever] = []
var doors: Array[Node3D] = []
var _resetting := false

const BOOK_W := 0.05
const BOOK_H := 0.27
const BOOK_D := 0.2


class BookLever extends PuzzlePart:
	var case: Bookcase
	var index := 0
	var out := false
	var _drag := 0.0

	func is_pickable() -> bool:
		return enabled and not case.is_solved

	func is_draggable() -> bool:
		return is_pickable()

	func get_hint(player: Node) -> String:
		return glyph(player) + ("Push the book back" if out else "Pull the book")

	# A click arrives as press + a short drag; the toggle happens when the drag ends.
	func begin_drag(_player: Node) -> void:
		_drag = 0.0

	func drag(_player: Node, delta: Vector2) -> void:
		_drag += delta.y

	func end_drag(player: Node) -> void:
		if not is_pickable():
			return
		if absf(_drag) < 6.0 or (_drag > 0.0) != out:
			case.toggle(index)

	func nudge(_player: Node, s: int) -> void:
		if is_pickable() and (s > 0) != out:
			case.toggle(index)

	func set_out(o: bool, animate: bool) -> void:
		out = o
		var rot := deg_to_rad(22.0) if o else 0.0
		var pos := Vector3(position.x, position.y, case.depth * 0.5 - 0.02 + (0.035 if o else 0.0))
		if not animate or not is_inside_tree():
			rotation.x = rot
			position = pos
			return
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "rotation:x", rot, 0.25)
		t.tween_property(self, "position", pos, 0.25)


func _init() -> void:
	prompt = "Inspect bookcase"


func _ready() -> void:
	add_to_group(&"persist")
	_build()
	if solved_flag != &"" and GameState.get_flag(solved_flag):
		is_solved = true
		for i in code:
			levers[i].set_out(true, false)
		for d in doors:
			d.rotation.y = d.get_meta("open")


func save_state() -> Dictionary:
	return {"pulled": pulled.duplicate()}


func load_state(d: Dictionary) -> void:
	if is_solved:
		return
	pulled.clear()
	for v in d.get("pulled", []):
		pulled.append(int(v))
	for l in levers:
		l.set_out(pulled.has(l.index), false)


func toggle(i: int) -> void:
	if is_solved or _resetting:
		return
	var l := levers[i]
	if l.out:
		pulled.erase(i)
		l.set_out(false, true)
		Sfx.play_at(&"book", l, -4.0)
		return
	pulled.append(i)
	l.set_out(true, true)
	Sfx.play_at(&"book", l)
	if pulled.size() < code.size():
		return
	if PackedInt32Array(pulled) == code:
		_solve()
	else:
		_reset()


func _reset() -> void:
	_resetting = true
	var t := get_tree().create_timer(0.7) if is_inside_tree() else null
	if t:
		await t.timeout
	for l in levers:
		if l.out:
			l.set_out(false, true)
	pulled.clear()
	Sfx.play_at(&"locked", self)
	_resetting = false


func _solve() -> void:
	is_solved = true
	Sfx.play_at(&"unlock", self)
	if solved_flag != &"":
		GameState.set_flag(solved_flag, true)
	solved.emit()
	if not is_inside_tree():
		for d in doors:
			d.rotation.y = d.get_meta("open")
		return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for d in doors:
		t.tween_property(d, "rotation:y", float(d.get_meta("open")), 1.1).set_delay(0.5)
	get_tree().create_timer(0.5).timeout.connect(func() -> void: Sfx.play_at(&"reveal", self))


# --- Building -----------------------------------------------------------------------

func _build() -> void:
	var w := width
	var hd := depth * 0.5
	var t := 0.03
	var carcass := Node3D.new()
	carcass.name = "Carcass"
	add_child(carcass)
	_board(carcass, Vector3(t, height, depth), Vector3(-w / 2 + t / 2, height / 2, 0))
	_board(carcass, Vector3(t, height, depth), Vector3(w / 2 - t / 2, height / 2, 0))
	_board(carcass, Vector3(w, 0.012, depth), Vector3(0, height / 2, -hd + 0.006), Vector3(0, 0, 0), true)
	_board(carcass, Vector3(w + 0.06, 0.05, depth + 0.04), Vector3(0, height - 0.025, 0.01))
	_board(carcass, Vector3(w + 0.03, 0.07, depth + 0.02), Vector3(0, 0.035, 0.005))
	var cupboard_top := 0.74
	for y in [cupboard_top, puzzle_shelf, puzzle_shelf + 0.38, 0.08]:
		_board(carcass, Vector3(w - 2 * t, 0.025, depth - 0.02), Vector3(0, y - 0.0125, -0.01))

	# Filler books on the other shelves, and either side of the puzzle books.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1857
	var fill := Node3D.new()
	fill.name = "Filler"
	add_child(fill)
	# Filler books in browns and tans, never one of the puzzle colours.
	var dull := [Color(0.42, 0.27, 0.15), Color(0.5, 0.36, 0.22), Color(0.36, 0.22, 0.14), Color(0.55, 0.46, 0.32),
		Color(0.46, 0.33, 0.2), Color(0.6, 0.5, 0.36)]
	for shelf_y in [cupboard_top, puzzle_shelf + 0.38]:
		var x := -w / 2 + t + 0.01
		while x < w / 2 - t - 0.06:
			var bw := rng.randf_range(0.03, 0.06)
			var bh := rng.randf_range(0.22, 0.32)
			_book_mesh(fill, Vector3(bw, bh, rng.randf_range(0.17, 0.22)), dull[rng.randi() % dull.size()],
				Vector3(x + bw / 2, shelf_y + bh / 2, hd - 0.13))
			x += bw + 0.002
			if rng.randf() < 0.12:
				x += 0.08
	var row_w := books.size() * (BOOK_W + 0.003)
	for side in [-1, 1]:
		var x: float = -row_w / 2 - 0.005 if side < 0 else row_w / 2 + 0.005
		var limit := w / 2 - t - 0.01
		while absf(x) < limit - 0.06:
			var bw := rng.randf_range(0.03, 0.055)
			var bh := rng.randf_range(0.22, 0.3)
			_book_mesh(fill, Vector3(bw, bh, 0.19), dull[rng.randi() % dull.size()],
				Vector3(x + side * bw / 2, puzzle_shelf + bh / 2, hd - 0.12))
			x += side * (bw + 0.002)

	# The puzzle books.
	for i in books.size():
		var parts := books[i].split(":")
		var lever := BookLever.new()
		lever.name = "Book%d" % i
		lever.case = self
		lever.index = i
		lever.position = Vector3(-row_w / 2 + (i + 0.5) * (BOOK_W + 0.003), puzzle_shelf, hd - 0.02)
		add_child(lever)
		var col: Color = COLOURS.get(parts[0], Color.BROWN)
		_book_mesh(lever, Vector3(BOOK_W, BOOK_H, BOOK_D), col, Vector3(0, BOOK_H / 2, -BOOK_D / 2))
		var spine := MeshInstance3D.new()
		spine.name = "Spine"
		var q := QuadMesh.new()
		q.size = Vector2(BOOK_W - 0.002, BOOK_H - 0.004)
		var m := StandardMaterial3D.new()
		m.albedo_texture = spine_texture
		m.uv1_scale = Vector3(1.0 / books.size(), 1, 1)
		m.uv1_offset = Vector3(float(i) / books.size(), 0, 0)
		m.roughness = 0.6
		m.metallic_specular = 0.6
		q.material = m
		spine.mesh = q
		spine.position = Vector3(0, BOOK_H / 2, 0.0012)
		lever.add_child(spine)
		var hb := StaticBody3D.new()
		hb.name = "Hitbox"
		hb.collision_layer = 2
		hb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(BOOK_W, BOOK_H, 0.04)
		cs.shape = bs
		cs.position = Vector3(0, BOOK_H / 2, -0.015)
		hb.add_child(cs)
		lever.add_child(hb)
		levers.append(lever)

	# Cupboard doors: hinged at the outer edges, opening outwards.
	var door_h := cupboard_top - 0.1
	var dw := (w - 2 * t) / 2 + 0.006  # the right door laps over the left: no gap to see through
	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "DoorL" if side < 0 else "DoorR"
		hinge.position = Vector3(side * (w / 2 - t), 0.085, hd + (0.004 if side > 0 else 0.0))
		hinge.set_meta("open", deg_to_rad(100.0 * side))
		add_child(hinge)
		_board(hinge, Vector3(dw, door_h, 0.022), Vector3(-side * dw / 2, door_h / 2, -0.011), Vector3.ZERO, false, true)
		var frame := PanelFrame.new()
		frame.size = Vector2(dw - 0.05, door_h - 0.06)
		frame.width = 0.02
		frame.depth = 0.012
		frame.material = wood
		frame.position = Vector3(-side * dw / 2, door_h / 2, 0.002)
		hinge.add_child(frame)
		var pull := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = 0.014
		ps.height = 0.024
		ps.material = brass
		pull.mesh = ps
		pull.position = Vector3(-side * (dw - 0.04), door_h * 0.62, 0.012)
		hinge.add_child(pull)
		doors.append(hinge)

	# Shell over the open shelves (walking, line of sight, focus); the cupboard below stays clear
	# so its contents can be taken once the doors open.
	var shell := StaticBody3D.new()
	shell.name = "Shell"
	shell.collision_layer = 3
	shell.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, height - cupboard_top, depth)
	cs.shape = box
	cs.position = Vector3(0, cupboard_top + box.size.y / 2, 0)
	shell.add_child(cs)
	add_child(shell)
	var low := StaticBody3D.new()  # cupboard sides and back block walking only
	low.name = "Base"
	for x in [-w / 2 + t / 2, w / 2 - t / 2]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(t, cupboard_top, depth)
		c.shape = b
		c.position = Vector3(x, cupboard_top / 2, 0)
		low.add_child(c)
	add_child(low)


func _board(parent: Node3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO, back := false,
		solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BevelBoxMesh.new()
	m.size = size
	m.bevel = 0.004 if not back else 0.001
	m.material = wood
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	if solid:  # doors: block the ray to the cupboard while shut
		var body := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		c.shape = b
		c.position = pos
		body.add_child(c)
		parent.add_child(body)
	return mi


func _book_mesh(parent: Node3D, size: Vector3, col: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := BevelBoxMesh.new()
	m.size = size
	m.bevel = 0.003
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	m.material = mat
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)
