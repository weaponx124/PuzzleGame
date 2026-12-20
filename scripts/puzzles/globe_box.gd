class_name GlobeBox
extends Inspectable
## A floor globe that is secretly a puzzle box, built in code. Spin it (drag, or nudge in
## 15° steps) until the right city sits under the brass meridian at the front, then press the
## brass knob on the north pole: the catch gives and the northern hemisphere lifts on its hinge.
## Pickups placed under this node (inside the sphere) should require `open_flag`.
##
## The map texture is equirectangular. Step v brings longitude v * 360/steps east to the front,
## so a city's step is round(longitude / (360 / steps)).

signal opened

@export var map: Texture2D
@export var radius := 0.22
@export var centre_height := 0.92
@export var steps := 24
@export var target_step := 1
@export var start_step := 12
## Pole lean away from the viewer, in degrees.
@export var tilt := 18.0
@export var open_flag: StringName = &"globe_open"
@export var wood: Material
@export var brass: Material
@export var wrong_hint := "The catch won't give."

var value := 0
var is_open := false
var spin: Spinner
var knob: PoleKnob
var lid_hinge: Node3D
var _angle := 0.0
var _tween: Tween
var _lid_axis := Vector3.RIGHT
var _hinge_pos := Vector3.ZERO


class Spinner extends PuzzlePart:
	var globe: GlobeBox

	func is_pickable() -> bool:
		return enabled and not globe.is_open

	func is_draggable() -> bool:
		return is_pickable()

	func get_hint(player: Node) -> String:
		return "Drag or scroll to spin the globe" if uses_mouse(player) else "Hold (A) + stick, or LB/RB to spin"

	func begin_drag(_player: Node) -> void:
		globe.kill_tween()

	func drag(_player: Node, delta: Vector2) -> void:
		if is_pickable():
			globe.spin_by(-delta.x * 0.01)

	func end_drag(_player: Node) -> void:
		globe.snap()

	func nudge(_player: Node, s: int) -> void:
		if is_pickable():
			globe.step(-s)


class PoleKnob extends PuzzlePart:
	var globe: GlobeBox

	func is_pickable() -> bool:
		return enabled and not globe.is_open

	func get_hint(player: Node) -> String:
		return glyph(player) + "Press the pole"

	func press(player: Node) -> void:
		if is_pickable():
			globe.try_open(player)

	func nudge(player: Node, _s: int) -> void:
		press(player)


func _init() -> void:
	prompt = "Inspect globe"


func _ready() -> void:
	add_to_group(&"persist")
	value = posmod(start_step, steps)
	_build()
	_angle = -value * _step()
	_apply()
	if open_flag != &"" and GameState.get_flag(open_flag):
		_open(false)


func save_state() -> Dictionary:
	return {"value": value}


func load_state(d: Dictionary) -> void:
	if is_open:
		return
	value = posmod(int(d.get("value", value)), steps)
	_angle = -value * _step()
	_apply()


func _step() -> float:
	return TAU / steps


func kill_tween() -> void:
	if _tween:
		_tween.kill()


func spin_by(radians: float) -> void:
	_angle += radians
	_apply()
	var v := posmod(int(roundf(-_angle / _step())), steps)
	if v != value:
		value = v
		Sfx.play_at(&"tick", self, -6.0)


func step(s: int) -> void:
	kill_tween()
	_angle = -value * _step()
	spin_by(-s * _step())
	snap()


func snap() -> void:
	var target := -value * _step()
	# take the short way round
	target = _angle + wrapf(target - _angle, -PI, PI)
	kill_tween()
	if not is_inside_tree():
		_angle = target
		_apply()
		return
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(a: float) -> void:
		_angle = a
		_apply(), _angle, target, 0.2)


func _apply() -> void:
	if spin:
		spin.rotation.y = _angle


var guard: GuessGuard


func try_open(player: Node) -> void:
	if is_open:
		return
	if guard == null:
		guard = GuessGuard.for_node(self)
	if not guard.allow(player, knob):
		return
	if value != target_step:
		if guard.wrong(player, knob):
			return
		Sfx.play_at(&"locked", knob)
		if player:
			player.notify(wrong_hint)
		return
	Sfx.play_at(&"latch", knob)
	_open(true)


func _open(animate: bool) -> void:
	is_open = true
	kill_tween()
	_angle = -target_step * _step()
	value = target_step
	_apply()
	var hb := spin.get_node_or_null("Hitbox") as CollisionObject3D
	if hb:
		hb.collision_layer = 0  # let the contents be taken
	var kb := knob.get_node_or_null("Hitbox") as CollisionObject3D
	if kb:
		kb.collision_layer = 0
	var open_basis := Basis(_lid_axis, deg_to_rad(105.0))
	if open_flag != &"":
		GameState.set_flag(open_flag, true)
	opened.emit()
	if not animate or not is_inside_tree():
		lid_hinge.basis = open_basis
		return
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void: Sfx.play_at(&"reveal", self))
	t.tween_method(func(a: float) -> void: lid_hinge.basis = Basis(_lid_axis, a), 0.0, deg_to_rad(105.0), 1.2)


# --- Building -----------------------------------------------------------------------

func _build() -> void:
	var map_mat := StandardMaterial3D.new()
	map_mat.albedo_texture = map
	map_mat.albedo_color = Color(0.72, 0.62, 0.48)  # old varnish: keeps it from glaring in lamplight
	map_mat.roughness = 0.5
	map_mat.clearcoat_enabled = true
	map_mat.clearcoat = 0.35
	var inner := StandardMaterial3D.new()
	inner.albedo_color = Color(0.32, 0.2, 0.12)
	inner.roughness = 0.8

	# Stand: three splayed legs, a stretcher ring and the wooden horizon ring.
	var stand := Node3D.new()
	stand.name = "Stand"
	add_child(stand)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 6.0
		var leg := _cyl(0.018, 0.012, centre_height - 0.12, wood)
		var foot := Vector3(sin(a) * 0.3, 0, cos(a) * 0.3)
		var top := Vector3(sin(a) * (radius + 0.05), centre_height - 0.06, cos(a) * (radius + 0.05))
		leg.position = (foot + top) * 0.5
		leg.basis = _basis_along(top - foot)
		leg.scale = Vector3(1, (top - foot).length() / (centre_height - 0.12), 1)
		stand.add_child(leg)
		var toe := _cyl(0.026, 0.03, 0.025, brass)
		toe.position = foot + Vector3.UP * 0.012
		stand.add_child(toe)
	var stretcher := _torus(0.15, 0.165, wood)
	stretcher.position.y = 0.3
	stand.add_child(stretcher)
	var horizon := _torus(radius + 0.035, radius + 0.075, wood)
	horizon.position.y = centre_height
	horizon.scale.y = 0.5
	stand.add_child(horizon)
	var cup := _cyl(0.05, 0.035, 0.05, brass)
	cup.position.y = centre_height - radius - 0.06
	stand.add_child(cup)

	var body := StaticBody3D.new()  # walking into it, and line of sight
	body.name = "Shell"
	body.collision_layer = 3
	body.collision_mask = 0
	var bs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.26
	cyl.height = centre_height - radius
	bs.shape = cyl
	bs.position.y = cyl.height * 0.5
	body.add_child(bs)
	add_child(body)

	var tilt_node := Node3D.new()
	tilt_node.name = "Tilt"
	tilt_node.position.y = centre_height
	tilt_node.rotation_degrees.x = -tilt
	add_child(tilt_node)
	# Brass meridian ring through the poles, in front of the viewer: the city under it is chosen.
	var meridian := _torus(radius + 0.008, radius + 0.02, brass, 64)
	meridian.rotation_degrees.z = 90
	tilt_node.add_child(meridian)
	var pin := _cyl(0.008, 0.008, 2 * radius + 0.06, brass)
	tilt_node.add_child(pin)
	pin.visible = false  # the axle, hidden inside

	spin = Spinner.new()
	spin.name = "Spin"
	spin.globe = self
	tilt_node.add_child(spin)
	var lower := MeshInstance3D.new()
	lower.name = "South"
	lower.mesh = _hemisphere(false, map_mat)
	spin.add_child(lower)
	var tray := _cyl(radius - 0.004, radius - 0.004, 0.006, inner, 48)
	tray.position.y = -0.004
	spin.add_child(tray)
	spin.add_child(_hitbox(SphereShape3D.new(), radius))

	# Lid hinge at the back of the sphere when the right city faces front.
	var front_lon := target_step * _step()
	var back := front_lon + PI
	_hinge_pos = Vector3(sin(back), 0, cos(back)) * radius
	var tangent := Vector3(cos(back), 0, -sin(back))
	# Pick the axis direction that lifts the front edge.
	var front := Vector3(sin(front_lon), 0, cos(front_lon)) * radius - _hinge_pos
	_lid_axis = tangent if (Basis(tangent, 0.5) * front).y > 0.0 else -tangent
	lid_hinge = Node3D.new()
	lid_hinge.name = "LidHinge"
	lid_hinge.position = _hinge_pos
	spin.add_child(lid_hinge)
	var lid := MeshInstance3D.new()
	lid.name = "North"
	lid.mesh = _hemisphere(true, map_mat)
	lid.position = -_hinge_pos
	lid_hinge.add_child(lid)
	var under := _cyl(radius - 0.004, radius - 0.004, 0.004, inner, 48)
	under.position = -_hinge_pos + Vector3.UP * 0.003
	lid_hinge.add_child(under)

	knob = PoleKnob.new()
	knob.name = "Knob"
	knob.globe = self
	knob.position = -_hinge_pos + Vector3.UP * (radius + 0.012)
	lid_hinge.add_child(knob)
	var k := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = 0.018
	ks.height = 0.03
	ks.material = brass
	k.mesh = ks
	k.position.y = 0.012
	knob.add_child(k)
	var collar := _cyl(0.022, 0.026, 0.012, brass)
	knob.add_child(collar)
	knob.add_child(_hitbox(SphereShape3D.new(), 0.035))


func _hitbox(shape: SphereShape3D, r: float) -> StaticBody3D:
	var hb := StaticBody3D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 2
	hb.collision_mask = 0
	var cs := CollisionShape3D.new()
	shape.radius = r
	cs.shape = shape
	hb.add_child(cs)
	return hb


## Half of a UV sphere, with equirectangular UVs that match the map texture.
func _hemisphere(north: bool, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lon_seg := 72
	var lat_seg := 18
	var lat0 := 0.0 if north else -PI / 2
	for j in lat_seg:
		for i in lon_seg:
			var quad: Array[Vector2] = []
			for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				quad.append(c)
			var verts: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c in quad:
				var lon := -PI + TAU * c.x / lon_seg
				var lat := lat0 + (PI / 2) * c.y / lat_seg
				verts.append(Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)))
				uvs.append(Vector2(c.x / lon_seg, 0.5 - lat / PI))
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_normal(verts[idx])
				st.set_uv(uvs[idx])
				st.add_vertex(verts[idx] * radius)
	st.set_material(mat)
	st.generate_tangents()
	return st.commit()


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


func _torus(ri: float, ro: float, mat: Material, rings := 48) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = ri
	m.outer_radius = ro
	m.rings = rings
	m.ring_segments = 10
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi


static func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y)).orthonormalized()
