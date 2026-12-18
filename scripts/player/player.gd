class_name Player
extends CharacterBody3D
## First-person player. WALK: move, look, focus Interactables with the centre dot.
## INSPECT: camera moves to an Inspectable's close-up and the player drives a cursor.

signal state_changed(state: State)

enum State { WALK, INSPECT }

const INTERACT_MASK := 2
const PLAYER_COLORS := [Color(0.85, 0.45, 0.2), Color(0.25, 0.55, 0.85)]

@export var move_speed := 3.0
@export var reach := 2.3

var player_index := 0
var input: PlayerInput
var view: Node  ## PlayerView showing this player; provides the camera and cursor bounds.
var state := State.WALK
var yaw := 0.0
var pitch := 0.0
var focused: Interactable  ## What the centre dot is on (WALK).
var inspecting: Inspectable
var hovered_part: PuzzlePart  ## What the cursor is on (INSPECT).
var dragging_part: PuzzlePart
var cursor := Vector2.ZERO  ## Inspect cursor, in view pixels.

@onready var head: Node3D = $Head
@onready var eye: Node3D = $Head/Eye
@onready var body_mesh: MeshInstance3D = $Body


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PLAYER_COLORS[player_index % PLAYER_COLORS.size()]
	mat.roughness = 0.6
	body_mesh.material_override = mat
	# Each player's own body is hidden from their own camera (render layers 11/12).
	body_mesh.layers = 1 << (10 + player_index)


func set_spawn(xform: Transform3D) -> void:
	global_position = xform.origin
	yaw = xform.basis.get_euler().y
	pitch = 0.0
	_apply_look()


## Turn to look straight at a world point (used by scripts and tests).
func face_point(point: Vector3) -> void:
	var from := eye.global_position
	var d := point - from
	yaw = atan2(-d.x, -d.z)
	pitch = atan2(d.y, Vector2(d.x, d.z).length())
	_apply_look()


func get_camera_transform() -> Transform3D:
	if state == State.INSPECT and inspecting:
		return inspecting.get_view_transform()
	return eye.global_transform


func begin_inspect(target: Inspectable) -> void:
	if not target.can_interact(self):
		return
	target.occupant = self
	inspecting = target
	focused = null
	cursor = view.size * 0.5 if view else Vector2.ZERO
	_set_state(State.INSPECT)


func end_inspect() -> void:
	if dragging_part:
		dragging_part.end_drag(self)
		dragging_part = null
	hovered_part = null
	if inspecting:
		inspecting.occupant = null
		inspecting = null
	_set_state(State.WALK)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)


func _process(_delta: float) -> void:
	if input == null:
		return
	match state:
		State.WALK:
			_process_walk()
		State.INSPECT:
			_process_inspect()


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if input and state == State.WALK:
		dir = global_basis * Vector3(input.move.x, 0.0, -input.move.y)
		dir.y = 0.0
		dir = dir.limit_length(1.0)
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func _process_walk() -> void:
	yaw -= input.look.x
	pitch = clampf(pitch + input.look.y, -1.45, 1.45)
	_apply_look()
	focused = _find_focus()
	if focused and input.just_pressed(&"interact") and focused.can_interact(self):
		focused.interact(self)


func _process_inspect() -> void:
	if input.just_pressed(&"back"):
		end_inspect()
		return
	var bounds: Vector2 = view.size if view else Vector2(1920, 1080)
	cursor = (cursor + input.cursor).clamp(Vector2.ZERO, bounds)
	if dragging_part:
		dragging_part.drag(self, input.cursor)
		if not input.is_down(&"interact"):
			dragging_part.end_drag(self)
			dragging_part = null
		return
	hovered_part = pick_part(cursor)
	if hovered_part == null:
		return
	if input.nudge != 0:
		hovered_part.nudge(self, input.nudge)
	if input.just_pressed(&"interact"):
		hovered_part.press(self)
		if hovered_part.is_draggable():
			dragging_part = hovered_part
			hovered_part.begin_drag(self)


func _apply_look() -> void:
	rotation.y = yaw
	head.rotation.x = pitch


func _find_focus() -> Interactable:
	var from := eye.global_position
	var to := from - eye.global_basis.z * reach
	var hit := _ray(from, to, [get_rid()])
	if hit.is_empty():
		return null
	var it := Interactable.find_from(hit.collider)
	# Parts that need a close-up focus their Inspectable instead.
	while it is PuzzlePart and (it as PuzzlePart).require_inspect:
		it = Interactable.find_from(it.get_parent())
	return it


## The PuzzlePart of the current Inspectable under a view-space point, if any.
func pick_part(screen_pos: Vector2) -> PuzzlePart:
	if view == null or inspecting == null:
		return null
	var cam: Camera3D = view.camera
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 5.0
	var exclude: Array[RID] = [get_rid()]
	for _i in 6:  # skip non-part colliders (the box shell, etc.)
		var hit := _ray(from, to, exclude)
		if hit.is_empty():
			return null
		var it := Interactable.find_from(hit.collider)
		if it is PuzzlePart and inspecting.is_ancestor_of(it) and (it as PuzzlePart).enabled:
			return it
		exclude.append(hit.rid)
	return null


func _ray(from: Vector3, to: Vector3, exclude: Array[RID]) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, INTERACT_MASK, exclude)
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)
