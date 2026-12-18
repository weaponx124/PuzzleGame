class_name Player
extends CharacterBody3D
## First-person player.
##   WALK:    move, look, focus things with the centre dot, interact, give/drop items.
##   INSPECT: camera moves to an Inspectable's close-up; a cursor works its PuzzleParts.
##   EXAMINE: hold an inventory item up to your face, turn it over, work its parts.

signal state_changed(state: State)
signal notified(text: String)

enum State { WALK, INSPECT, EXAMINE }

const INTERACT_MASK := 2
const WORLD_MASK := 1
const PLAYER_COLORS := [Color(0.85, 0.45, 0.2), Color(0.25, 0.55, 0.85)]
const EXAMINE_DISTANCE := 0.38
const EXAMINE_RADIANS_PER_PIXEL := 0.012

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
var hovered_part: PuzzlePart  ## What the cursor is on (INSPECT / EXAMINE).
var dragging_part: PuzzlePart
var cursor := Vector2.ZERO  ## Inspect cursor, in view pixels.
var inventory := Inventory.new()
var message := ""
var message_time := 0.0
var examine_stage: Node3D  ## Holds the examined item's model, in front of the eyes.
var examine_light: OmniLight3D  ## Soft key light so held items are always readable.

var _rotating_item := false

@onready var head: Node3D = $Head
@onready var eye: Node3D = $Head/Eye
@onready var body_mesh: MeshInstance3D = $Body
@onready var handoff_body: StaticBody3D = $Handoff/Body


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PLAYER_COLORS[player_index % PLAYER_COLORS.size()]
	mat.roughness = 0.6
	body_mesh.material_override = mat
	# Each player's own body is hidden from their own camera (render layers 11/12).
	body_mesh.layers = 1 << (10 + player_index)
	examine_stage = Node3D.new()
	examine_stage.name = "ExamineStage"
	examine_stage.position = Vector3(0, -0.03, -EXAMINE_DISTANCE)
	examine_stage.visible = false
	eye.add_child(examine_stage)
	examine_light = OmniLight3D.new()
	examine_light.name = "ExamineLight"
	examine_light.position = Vector3(-0.18, 0.2, -0.12)
	examine_light.light_color = Color(1.0, 0.9, 0.75)
	examine_light.light_energy = 0.9
	examine_light.omni_range = 0.9
	examine_light.light_specular = 0.6
	examine_light.visible = false
	eye.add_child(examine_light)
	inventory.changed.connect(_on_inventory_changed)


func set_spawn(xform: Transform3D) -> void:
	global_position = xform.origin
	yaw = xform.basis.get_euler().y
	pitch = 0.0
	_apply_look()


## Turn to look straight at a world point (used by scripts and tests).
func face_point(point: Vector3) -> void:
	var d := point - eye.global_position
	yaw = atan2(-d.x, -d.z)
	pitch = atan2(d.y, Vector2(d.x, d.z).length())
	_apply_look()


func get_camera_transform() -> Transform3D:
	if state == State.INSPECT and inspecting:
		return inspecting.get_view_transform()
	return eye.global_transform


func notify(text: String) -> void:
	message = text
	message_time = 2.5
	notified.emit(text)


# --- Inspect -------------------------------------------------------------------

func begin_inspect(target: Inspectable) -> void:
	if not target.can_interact(self):
		return
	target.occupant = self
	inspecting = target
	focused = null
	_center_cursor()
	_set_state(State.INSPECT)


func end_inspect() -> void:
	_release_drag()
	if inspecting:
		inspecting.occupant = null
		inspecting = null
	_set_state(State.WALK)


# --- Items ---------------------------------------------------------------------

func take(pickup: Pickup) -> void:
	inventory.add(pickup.item)
	Sfx.play_at(&"pickup", pickup)
	notify("Picked up: " + pickup.item.display_name)
	pickup.taken.emit(self)
	pickup.queue_free()
	if hovered_part == pickup:
		hovered_part = null


func drop_held() -> void:
	var item := inventory.held_item()
	if item == null:
		return
	var fwd := -eye.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var chest := global_position + Vector3.UP * 1.0
	var target := chest + fwd * 0.6
	var wall := _ray(chest, target, [get_rid()], WORLD_MASK)
	if not wall.is_empty():
		target = wall.position - fwd * 0.15
	var floor_hit := _ray(target, target + Vector3.DOWN * 2.0, [get_rid()], WORLD_MASK)
	var spot: Vector3 = floor_hit.position if not floor_hit.is_empty() else Vector3(target.x, global_position.y, target.z)
	inventory.remove(item)
	var p := Pickup.spawn(item, get_parent(), spot)
	Sfx.play_at(&"drop", p)


func begin_examine() -> void:
	if inventory.is_empty():
		return
	if inventory.held < 0:
		inventory.held = 0
	_center_cursor()
	_set_state(State.EXAMINE)
	_build_examine_model()


func end_examine() -> void:
	_release_drag()
	_rotating_item = false
	_clear_examine_model()
	_set_state(State.WALK)


func _build_examine_model() -> void:
	_clear_examine_model()
	var item := inventory.held_item()
	if item == null:
		return
	examine_stage.rotation = Vector3.ZERO
	if item.model:
		examine_stage.add_child(item.model.instantiate())
	examine_stage.visible = true
	examine_light.visible = true


func _clear_examine_model() -> void:
	examine_stage.visible = false
	examine_light.visible = false
	for c in examine_stage.get_children():
		examine_stage.remove_child(c)
		c.queue_free()


func _on_inventory_changed() -> void:
	if state == State.EXAMINE:
		if inventory.is_empty():
			end_examine()
		else:
			_build_examine_model()


# --- Frame update ----------------------------------------------------------------

func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)


func _process(delta: float) -> void:
	if message_time > 0.0:
		message_time -= delta
	# A body with no device (the solo test partner while parked) keeps whatever it is
	# doing: still inspecting, still holding a lever.
	if input == null or input.device == InputRouter.NONE:
		return
	match state:
		State.WALK:
			_process_walk()
		State.INSPECT:
			_process_inspect()
		State.EXAMINE:
			_process_examine()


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
	if input.just_pressed(&"interact") and focused and focused.can_interact(self):
		focused.interact(self)
	elif input.just_pressed(&"inventory"):
		begin_examine()
	elif input.just_pressed(&"back") and inventory.held_item():
		drop_held()
	elif input.nudge != 0 and inventory.size() > 1:
		inventory.cycle(input.nudge)


func _process_inspect() -> void:
	if input.just_pressed(&"back"):
		end_inspect()
		return
	_move_cursor()
	_work_parts()


func _process_examine() -> void:
	if input.just_pressed(&"back") or input.just_pressed(&"inventory"):
		end_examine()
		return
	_move_cursor()
	if dragging_part == null and not _rotating_item and input.nudge != 0:
		inventory.cycle(input.nudge)
		return
	var rot := Vector2.ZERO
	if not input.using_mouse:
		rot += Vector2(input.look.x, -input.look.y)  # right stick turns the item directly
	if _rotating_item:
		if input.is_down(&"interact"):
			rot += input.cursor * EXAMINE_RADIANS_PER_PIXEL
		else:
			_rotating_item = false
	elif not _work_parts() and input.just_pressed(&"interact"):
		_rotating_item = true  # pressed on the item itself, not a part: drag to turn it
	if rot != Vector2.ZERO:
		examine_stage.global_rotate(eye.global_basis.y, rot.x)
		examine_stage.global_rotate(eye.global_basis.x, rot.y)


## Shared cursor logic for close-ups. Returns true if the cursor is busy with a part.
func _work_parts() -> bool:
	if dragging_part:
		dragging_part.drag(self, input.cursor)
		if not input.is_down(&"interact"):
			_release_drag()
		return true
	hovered_part = pick_part(cursor)
	if hovered_part == null:
		return false
	if input.nudge != 0:
		hovered_part.nudge(self, input.nudge)
	if input.just_pressed(&"interact"):
		var part := hovered_part
		part.press(self)
		if is_instance_valid(part) and part.is_draggable():
			dragging_part = part
			part.begin_drag(self)
	return true


func _release_drag() -> void:
	if dragging_part:
		dragging_part.end_drag(self)
		dragging_part = null
	hovered_part = null


func _move_cursor() -> void:
	var bounds: Vector2 = view.size if view else Vector2(1920, 1080)
	cursor = (cursor + input.cursor).clamp(Vector2.ZERO, bounds)


func _center_cursor() -> void:
	cursor = view.size * 0.5 if view else Vector2.ZERO


func _apply_look() -> void:
	rotation.y = yaw
	head.rotation.x = pitch


# --- Picking -----------------------------------------------------------------------

func _find_focus() -> Interactable:
	var from := eye.global_position
	var to := from - eye.global_basis.z * reach
	var hit := _ray(from, to, [get_rid(), handoff_body.get_rid()], WORLD_MASK | INTERACT_MASK)
	if hit.is_empty():
		return null
	var it := Interactable.find_from(hit.collider)  # walls etc. block: they resolve to null
	# Parts that need a close-up focus their Inspectable instead.
	while it is PuzzlePart and (it as PuzzlePart).require_inspect:
		it = Interactable.find_from(it.get_parent())
	if it is PuzzlePart and not (it as PuzzlePart).is_pickable():
		return null
	return it


## The PuzzlePart under a view-space point, within the current close-up or examined item.
func pick_part(screen_pos: Vector2) -> PuzzlePart:
	var root: Node = inspecting if state == State.INSPECT else examine_stage
	if view == null or root == null:
		return null
	var cam: Camera3D = view.camera
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 5.0
	var exclude: Array[RID] = [get_rid(), handoff_body.get_rid()]
	for _i in 8:  # look past non-part colliders (the box shell, etc.)
		var hit := _ray(from, to, exclude, INTERACT_MASK)
		if hit.is_empty():
			return null
		var it := Interactable.find_from(hit.collider)
		if it is PuzzlePart and root.is_ancestor_of(it) and (it as PuzzlePart).is_pickable():
			return it
		exclude.append(hit.rid)
	return null


func _ray(from: Vector3, to: Vector3, exclude: Array[RID], mask := INTERACT_MASK) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)
