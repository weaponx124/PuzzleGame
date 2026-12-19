class_name MagicLantern
extends Inspectable
## A magic lantern (slide projector) on its stand, built in code. It needs a lamp in its side door
## (`LampSocket`) and a slide in the slot behind the lens (`SlideSocket`); with both, it throws
## the slide onto the `projection` quad on a wall. The brass focus wheel (`Focus`, a Dial) has to
## be turned to `focus_target` before the picture is sharp, and the person at the wheel is looking
## at the lantern, not the wall: someone else has to say "sharper" or "worse". Solo, step back
## and look.
##
## Faces +Z (the side with the door, wheel and slot); the lens points along local -X.

@export var projection: NodePath
## Slide pictures from sharp (0) to badly blurred (last).
@export var slides: Array[Texture2D] = []
@export var focus_target := 8
@export var focus_start := 2
@export var lamp_flag: StringName = &"lamp_placed"
@export var slide_flag: StringName = &"slide_placed"
@export var lit_flag: StringName = &"projector_lit"
@export var focused_flag: StringName = &"projector_focused"
@export var stand_height := 1.0
@export var body_material: Material
@export var brass: Material
@export var wood: Material
## Upward tilt of the beam, degrees (aim the picture at the wall's centre).
@export var beam_pitch := 4.0

var lamp_socket: ItemSocket
var slide_socket: ItemSocket
var focus: Dial
var lit := false
var _pic: MeshInstance3D
var _pic_mat: StandardMaterial3D
var _spot: SpotLight3D
var _glow: OmniLight3D
var _window_mat: StandardMaterial3D


func _init() -> void:
	prompt = "Inspect magic lantern"


func _ready() -> void:
	_build()
	_pic = get_node_or_null(projection) as MeshInstance3D
	if _pic:
		_pic_mat = StandardMaterial3D.new()
		_pic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pic_mat.albedo_color = Color(1.0, 0.95, 0.82, 0.92)
		_pic.material_override = _pic_mat
		_pic.visible = false
	focus.value_changed.connect(func(_v: int) -> void: _refresh())
	GameState.flag_changed.connect(func(f: StringName, _v: Variant) -> void:
		if f == lamp_flag or f == slide_flag:
			_refresh())
	_refresh()


func blur_level() -> int:
	var d := absi(focus.value - focus_target)
	d = mini(d, focus.positions - d)
	return mini(d, slides.size() - 1)


func _refresh() -> void:
	var on := bool(GameState.get_flag(lamp_flag)) and bool(GameState.get_flag(slide_flag))
	if on and not lit:
		lit = true
		Sfx.play_at(&"lamp_on", self)
		if lit_flag != &"":
			GameState.set_flag(lit_flag, true)
	_spot.visible = lit
	_glow.visible = lit
	_window_mat.emission_enabled = lit
	if _pic:
		_pic.visible = lit
		if lit and not slides.is_empty():
			_pic_mat.albedo_texture = slides[blur_level()]
	if lit and blur_level() == 0 and focused_flag != &"" and not GameState.get_flag(focused_flag):
		GameState.set_flag(focused_flag, true)


# --- Building -----------------------------------------------------------------------

func _build() -> void:
	var h := stand_height
	# Stand: a small round table on a turned column and three feet.
	var top := _cyl(0.2, 0.2, 0.03, wood, 32)
	top.position.y = h - 0.015
	add_child(top)
	var column := _cyl(0.03, 0.045, h - 0.1, wood)
	column.position.y = (h - 0.1) / 2 + 0.06
	add_child(column)
	for i in 3:
		var a := TAU * i / 3.0
		var foot := _box(Vector3(0.05, 0.04, 0.28), wood)
		foot.position = Vector3(sin(a) * 0.12, 0.02, cos(a) * 0.12)
		foot.rotation.y = a
		add_child(foot)
	var body := StaticBody3D.new()
	body.name = "Shell"
	body.collision_layer = 3
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.2
	shape.height = h + 0.3
	cs.shape = shape
	cs.position.y = shape.height / 2
	body.add_child(cs)
	add_child(body)

	# The lantern: a japanned box with a chimney, on a little base, lens barrel to -X.
	var lantern := Node3D.new()
	lantern.name = "Lantern"
	lantern.position.y = h
	add_child(lantern)
	var base := _box(Vector3(0.36, 0.02, 0.2), brass)
	base.position = Vector3(-0.03, 0.01, 0)
	lantern.add_child(base)
	var box := _box(Vector3(0.2, 0.2, 0.18), body_material)
	box.position = Vector3(0.05, 0.12, 0)
	lantern.add_child(box)
	var chimney := _cyl(0.035, 0.04, 0.12, body_material)
	chimney.position = Vector3(0.05, 0.28, 0)
	lantern.add_child(chimney)
	var cap := _cyl(0.055, 0.03, 0.025, brass)
	cap.position = Vector3(0.05, 0.35, 0)
	lantern.add_child(cap)
	# A little red glass window that glows when lit.
	var window := MeshInstance3D.new()
	var wq := QuadMesh.new()
	wq.size = Vector2(0.05, 0.05)
	_window_mat = StandardMaterial3D.new()
	_window_mat.albedo_color = Color(0.45, 0.12, 0.05)
	_window_mat.emission = Color(1.0, 0.55, 0.2)
	_window_mat.emission_energy_multiplier = 2.5
	wq.material = _window_mat
	window.mesh = wq
	window.position = Vector3(0.11, 0.16, 0.0905)
	lantern.add_child(window)
	# Slide carrier between the box and the lens.
	var carrier := _box(Vector3(0.03, 0.16, 0.2), brass)
	carrier.position = Vector3(-0.065, 0.12, 0)
	lantern.add_child(carrier)
	# Lens barrel: two brass tubes and a glass.
	var barrel := _cyl(0.045, 0.045, 0.1, brass, 24)
	barrel.rotation_degrees.z = 90
	barrel.position = Vector3(-0.13, 0.12, 0)
	lantern.add_child(barrel)
	var tube := _cyl(0.036, 0.036, 0.09, brass, 24)
	tube.rotation_degrees.z = 90
	tube.position = Vector3(-0.21, 0.12, 0)
	lantern.add_child(tube)
	var glass := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.032
	gm.height = 0.02
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.7, 0.8, 0.85, 0.35)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.metallic_specular = 1.0
	glass_mat.roughness = 0.05
	gm.material = glass_mat
	glass.mesh = gm
	glass.rotation_degrees.z = 90
	glass.position = Vector3(-0.255, 0.12, 0)
	lantern.add_child(glass)

	# Light: a glow inside, and the beam from the lens.
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.7, 0.4)
	_glow.light_energy = 0.6
	_glow.omni_range = 0.8
	_glow.position = Vector3(0.05, 0.14, 0.12)
	lantern.add_child(_glow)
	_spot = SpotLight3D.new()
	_spot.name = "Beam"
	_spot.light_color = Color(1.0, 0.9, 0.72)
	_spot.light_energy = 6.0
	_spot.light_volumetric_fog_energy = 3.0
	_spot.spot_range = 6.0
	_spot.spot_angle = 8.0
	_spot.spot_attenuation = 0.4
	_spot.shadow_enabled = true
	_spot.position = Vector3(-0.27, 0.12, 0)
	_spot.rotation_degrees = Vector3(0, 90, 0)
	_spot.rotate_object_local(Vector3.RIGHT, deg_to_rad(beam_pitch))
	lantern.add_child(_spot)

	# Sockets and the focus wheel, all on the +Z side.
	lamp_socket = _socket("LampSocket", &"oil_lamp", lamp_flag, "The lamp chamber is empty. It needs a lamp.",
		Vector3(0.05, 0.12, 0.1), Vector3(0.12, 0.16, 0.03))
	var door := _box(Vector3(0.12, 0.15, 0.008), body_material)
	door.name = "Door"
	door.position = Vector3(0, 0, 0.0)
	lamp_socket.add_child(door)
	slide_socket = _socket("SlideSocket", &"lantern_slide", slide_flag, "An empty slot behind the lens. A slide goes here.",
		Vector3(-0.065, 0.12, 0.11), Vector3(0.04, 0.16, 0.04))
	slide_socket.get_node("Anchor").rotation_degrees = Vector3(0, 90, 0)
	focus = Dial.new()
	focus.name = "Focus"
	focus.positions = 12
	focus.value = focus_start
	focus.position = Vector3(-0.13, 0.12, 0.05)
	var knob := Node3D.new()
	knob.name = "Knob"
	focus.add_child(knob)
	var wheel := _cyl(0.03, 0.03, 0.014, brass, 24)
	wheel.rotation_degrees.x = 90
	wheel.position.z = 0.007
	knob.add_child(wheel)
	for i in 12:  # knurled grip
		var a := TAU * i / 12.0
		var stud := _box(Vector3(0.006, 0.006, 0.014), brass)
		stud.position = Vector3(sin(a) * 0.031, cos(a) * 0.031, 0.007)
		stud.rotation.z = -a
		knob.add_child(stud)
	var spoke := _box(Vector3(0.004, 0.022, 0.003), body_material)
	spoke.position = Vector3(0, 0.012, 0.0155)
	knob.add_child(spoke)
	var fhb := StaticBody3D.new()
	fhb.name = "Hitbox"
	fhb.collision_layer = 2
	fhb.collision_mask = 0
	var fcs := CollisionShape3D.new()
	var fsh := CylinderShape3D.new()
	fsh.radius = 0.036
	fsh.height = 0.03
	fcs.shape = fsh
	fcs.rotation_degrees.x = 90
	fcs.position.z = 0.01
	fhb.add_child(fcs)
	focus.add_child(fhb)
	lantern.add_child(focus)
	var engraving := Label3D.new()
	engraving.text = "FOCUS"
	engraving.font_size = 32
	engraving.pixel_size = 0.0004
	engraving.outline_size = 0
	engraving.modulate = Color(0.95, 0.8, 0.5)
	engraving.position = Vector3(-0.13, 0.065, 0.06)
	lantern.add_child(engraving)


func _socket(nm: String, accepts: StringName, flag: StringName, hint: String, pos: Vector3,
		box_size: Vector3) -> ItemSocket:
	var s := ItemSocket.new()
	s.name = nm
	s.accepts = accepts
	s.filled_flag = flag
	s.empty_hint = hint
	s.position = pos
	var anchor := Node3D.new()
	anchor.name = "Anchor"
	s.add_child(anchor)
	var hb := StaticBody3D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 2
	hb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = box_size
	cs.shape = b
	hb.add_child(cs)
	s.add_child(hb)
	get_node("Lantern").add_child(s)
	return s


func _cyl(r_top: float, r_bot: float, h: float, mat: Material, seg := 16) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = seg
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi


func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var m := BevelBoxMesh.new()
	m.size = size
	m.bevel = minf(0.004, size[size.min_axis_index()] * 0.3)
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi
