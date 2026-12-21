class_name Player
extends CharacterBody3D
## First-person player.
##   WALK:    move, look, focus things with the centre dot, interact, give/drop items.
##   INSPECT: camera moves to an Inspectable's close-up; a cursor works its PuzzleParts.
##   EXAMINE: hold an inventory item up to your face, turn it over, work its parts.
##   READ:    a note fills your half of the screen.
##   JOURNAL: the shared clue log is open.

signal state_changed(state: State)
signal notified(text: String)

enum State { WALK, INSPECT, EXAMINE, READ, JOURNAL, INVENTORY }

const INTERACT_MASK := 2
const WORLD_MASK := 1
## The two thieves: P1 the man in the flat cap, P2 the woman in the corset.
const THIEVES := [preload("res://scenes/player/thief_man.tscn"), preload("res://scenes/player/thief_woman.tscn")]
const PLAYER_COLORS := [Color(0.85, 0.45, 0.2), Color(0.25, 0.55, 0.85)]
const EXAMINE_DISTANCE := 0.38
const EXAMINE_RADIANS_PER_PIXEL := 0.012
const PING_RANGE := 15.0
const DROP_HOLD := 0.7  ## Seconds to hold Back in the inventory panel to drop an item.
const STAND_EYE := 1.6
const CROUCH_EYE := 0.9  ## Low enough to look straight at a vent or a bottom drawer.
const STAND_HEIGHT := 1.75
const CROUCH_HEIGHT := 1.05
const CROUCH_SPEED := 0.5  ## Fraction of move_speed while crouched.
const CROUCH_RATE := 6.0  ## How fast the eye glides between heights (1/s).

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
var reading_title := ""
var reading_text := ""
var _read_return := State.WALK  ## Where closing the reader goes: back to the close-up, or walking.
var journal_index := 0  ## Selected entry while the journal is open.
var drop_progress := -1.0  ## 0..1 while Back is held in the inventory panel; -1 when not.

var crouching := false  ## Toggled with the crouch button; stays down while there's no headroom.
var _crouch_k := 0.0  ## 0 standing .. 1 fully crouched, eased toward `crouching`.
var _rotating_item := false

@onready var head: Node3D = $Head
@onready var eye: Node3D = $Head/Eye
var avatar: PlayerAvatar  ## This player's thief, seen only by the other player.
@onready var handoff_body: StaticBody3D = $Handoff/Body
@onready var body_shape: CollisionShape3D = $Collision


func _ready() -> void:
	# Each player's own body is hidden from their own camera (render layers 11/12).
	avatar = (THIEVES[player_index % THIEVES.size()] as PackedScene).instantiate() as PlayerAvatar
	avatar.name = "Avatar"
	add_child(avatar)
	# The capsule resource is shared by both players' scenes: give each its own to resize.
	body_shape.shape = body_shape.shape.duplicate()
	avatar.setup(1 << (10 + player_index))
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
	GameState.journal_added.connect(func(e: Dictionary) -> void: notify("Journal: " + e.title))


func set_spawn(xform: Transform3D) -> void:
	global_position = xform.origin
	crouching = false
	_crouch_k = 0.0
	_apply_crouch()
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


func get_camera_fov() -> float:
	if state == State.INSPECT and inspecting and inspecting.view_fov > 0.0:
		return inspecting.view_fov
	return 70.0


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


## Drop whatever you're doing (level changes, loading a save).
func reset_to_walk() -> void:
	if state == State.EXAMINE:
		end_examine()
		_set_state(State.WALK)
	elif state == State.INVENTORY:
		close_inventory()
	else:
		end_inspect()


# --- Items ---------------------------------------------------------------------

func take(pickup: Pickup) -> void:
	var it := pickup.item
	if it.loot_value > 0:
		GameState.add_loot(it)
		Sfx.play_at(&"loot", pickup)
		notify("Loot! %s  (+£%d)" % [it.display_name, it.loot_value])
	else:
		inventory.add(it)
		Sfx.play_at(&"pickup", pickup)
		notify("Picked up: " + it.display_name)
	if not pickup.is_in_group(&"dropped"):
		var level := get_tree().get_first_node_in_group(&"level")
		if level and level.is_ancestor_of(pickup):
			GameState.mark_taken(level.scene_file_path, String(level.get_path_to(pickup)))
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


## Combine the held item with another in the inventory, if a recipe exists.
func combine_held() -> bool:
	var held := inventory.held_item()
	var recipe := inventory.find_recipe(held)
	if recipe.is_empty():
		if held:
			notify("That doesn't combine with anything you're carrying.")
		return false
	var other: ItemDef = recipe[0]
	var result: ItemDef = recipe[1]
	inventory.remove(held)
	inventory.remove(other)
	inventory.add(result)
	Sfx.play_at(&"combine", self)
	notify("Combined into: " + result.display_name)
	return true


# --- Ping, reading, journal ------------------------------------------------------

## Mark a spot for your partner: where the centre dot (or close-up cursor) points.
func ping() -> void:
	var from: Vector3
	var dir: Vector3
	if state in [State.INSPECT, State.EXAMINE] and view:
		var cam: Camera3D = view.camera
		from = cam.project_ray_origin(cursor)
		dir = cam.project_ray_normal(cursor)
	else:
		from = eye.global_position
		dir = -eye.global_basis.z
	var hit := _ray(from, from + dir * PING_RANGE, [get_rid(), handoff_body.get_rid()], WORLD_MASK | INTERACT_MASK)
	var at: Vector3 = hit.position if not hit.is_empty() else from + dir * 4.0
	var level := get_tree().get_first_node_in_group(&"level")
	Ping.place(level if level else get_parent(), at, player_index, PLAYER_COLORS[player_index])


func begin_reading(title: String, text: String) -> void:
	reading_title = title
	reading_text = text
	# Read from inside a close-up (a NotePart): put the reader back in the close-up afterwards.
	_read_return = State.INSPECT if state == State.INSPECT and inspecting != null else State.WALK
	_set_state(State.READ)


func open_journal() -> void:
	journal_index = maxi(0, GameState.journal.size() - 1)  # newest first in view
	_set_state(State.JOURNAL)


## The inventory panel: every item you carry, with the selected one in hand.
func open_inventory() -> void:
	if inventory.held < 0 and not inventory.is_empty():
		inventory.held = 0
	focused = null
	drop_progress = -1.0
	_inv_stick_held = true  # the stick may still be pushed from walking
	_center_cursor()
	_set_state(State.INVENTORY)


func close_inventory() -> void:
	drop_progress = -1.0
	_set_state(State.WALK)


## Turn the selected item over in close-up. Back returns to the panel.
func begin_examine() -> void:
	if inventory.is_empty():
		notify("Your pockets are empty.")
		return
	if inventory.held < 0:
		inventory.held = 0
	drop_progress = -1.0
	_center_cursor()
	_set_state(State.EXAMINE)
	_build_examine_model()


func end_examine() -> void:
	_release_drag()
	_rotating_item = false
	_clear_examine_model()
	_set_state(State.INVENTORY)


func _build_examine_model() -> void:
	_clear_examine_model()
	var item := inventory.held_item()
	if item == null:
		return
	examine_stage.rotation = Vector3.ZERO
	if item.model:
		examine_stage.add_child(item.model.instantiate())
	if item.clue_text != "":
		GameState.add_journal("item:" + String(item.id), item.display_name, item.clue_text)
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
			close_inventory()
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
		State.INVENTORY:
			_process_inventory(delta)
		State.READ:
			if input.just_pressed(&"back") or input.just_pressed(&"interact") or input.just_pressed(&"journal"):
				_set_state(_read_return if inspecting != null else State.WALK)
		State.JOURNAL:
			_process_journal()
	if input.just_pressed(&"ping") and state in [State.WALK, State.INSPECT, State.EXAMINE]:
		ping()
	_update_highlight()


## Rim glow on what this player is aiming at (scripts/fx/highlight.gd).
func _update_highlight() -> void:
	var target: Node = null
	match state:
		State.WALK:
			if focused and focused.can_interact(self):
				target = focused
		State.INSPECT, State.EXAMINE:
			target = dragging_part if dragging_part else hovered_part
	Highlight.show_on(player_index, target)


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if input and state == State.WALK:
		dir = global_basis * Vector3(input.move.x, 0.0, -input.move.y)
		dir.y = 0.0
		dir = dir.limit_length(1.0)
	var speed := move_speed * lerpf(1.0, CROUCH_SPEED, _crouch_k)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	var flat := get_real_velocity()
	flat.y = 0.0
	avatar.set_ground_speed(flat.length())
	avatar.pitch = pitch
	avatar.crouching = crouching
	var k := move_toward(_crouch_k, 1.0 if crouching else 0.0, CROUCH_RATE * delta)
	if k != _crouch_k:
		_crouch_k = k
		_apply_crouch()


## Crouch or stand. Standing up waits until there's room overhead (under a desk, say).
func toggle_crouch() -> void:
	if crouching and not _room_to_stand():
		notify("No room to stand up here")
		return
	crouching = not crouching


func _room_to_stand() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = (body_shape.shape as CapsuleShape3D).radius - 0.02
	cap.height = STAND_HEIGHT - CROUCH_HEIGHT
	q.shape = cap
	q.transform = Transform3D(Basis(), global_position + Vector3.UP * (CROUCH_HEIGHT + cap.height * 0.5))
	q.collision_mask = WORLD_MASK
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _apply_crouch() -> void:
	var e := ease(_crouch_k, -2.0)  # smooth in and out
	head.position.y = lerpf(STAND_EYE, CROUCH_EYE, e)
	var h := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, e)
	var cap := body_shape.shape as CapsuleShape3D
	cap.height = h
	body_shape.position.y = h * 0.5


func _process_walk() -> void:
	yaw -= input.look.x
	pitch = clampf(pitch + input.look.y, -1.45, 1.45)
	_apply_look()
	focused = _find_focus()
	if input.just_pressed(&"crouch"):
		toggle_crouch()
	if input.just_pressed(&"interact") and focused and focused.can_interact(self):
		focused.interact(self)
	elif input.just_pressed(&"inventory"):
		open_inventory()
	elif input.just_pressed(&"journal"):
		open_journal()
	elif input.nudge != 0 and inventory.size() > 1:
		inventory.cycle(input.nudge)


func _process_inspect() -> void:
	if input.just_pressed(&"back"):
		end_inspect()
		return
	_move_cursor()
	_work_parts()


func _process_examine() -> void:
	if input.just_pressed(&"inventory"):
		end_examine()
		close_inventory()
		return
	if input.just_pressed(&"back"):
		end_examine()
		return
	_move_cursor()
	if dragging_part == null and not _rotating_item and input.nudge != 0:
		inventory.cycle(input.nudge)
		return
	if input.just_pressed(&"combine"):
		combine_held()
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
		var toggle_hold := Settings.hold_toggle and dragging_part.is_hold_part()
		if (toggle_hold and input.just_pressed(&"interact")) or (not toggle_hold and not input.is_down(&"interact")):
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


func _process_inventory(delta: float) -> void:
	if input.just_pressed(&"inventory"):
		close_inventory()
		return
	# Back: a tap closes the panel, a deliberate hold drops the selected item.
	if input.just_pressed(&"back"):
		drop_progress = 0.0
	elif drop_progress >= 0.0:
		if not input.is_down(&"back"):
			close_inventory()
			return
		drop_progress += delta / DROP_HOLD
		if drop_progress >= 1.0:
			drop_progress = -1.0
			var item := inventory.held_item()
			if item:
				drop_held()
				notify("Dropped: " + item.display_name)
			if inventory.is_empty():
				close_inventory()
			return
	if inventory.is_empty():
		return
	_move_cursor()
	var n := inventory.size()
	var sel := inventory.held
	if input.using_mouse and input.cursor != Vector2.ZERO and view:
		var hover := PlayerHud.inventory_slot_at(cursor, n, view.size)
		if hover >= 0:
			sel = hover
	if input.nudge != 0:
		sel = posmod(sel + input.nudge, n)
	var mv := input.move
	if mv.length() > 0.6 and not _inv_stick_held:
		_inv_stick_held = true
		if absf(mv.x) > absf(mv.y):
			sel = clampi(sel + (1 if mv.x > 0 else -1), 0, n - 1)
		else:
			var step := -PlayerHud.INV_COLUMNS if mv.y > 0 else PlayerHud.INV_COLUMNS
			if sel + step >= 0 and sel + step < n:
				sel += step
	elif mv.length() < 0.3:
		_inv_stick_held = false
	if sel != inventory.held:
		inventory.held = sel
		inventory.changed.emit()
		Sfx.play_at(&"tick", self)
	if input.just_pressed(&"combine"):
		combine_held()
	elif input.just_pressed(&"interact"):
		begin_examine()


var _inv_stick_held := false


func _process_journal() -> void:
	if input.just_pressed(&"back") or input.just_pressed(&"journal"):
		_set_state(State.WALK)
		return
	var n := GameState.journal.size()
	if n == 0:
		return
	var step := input.nudge
	if input.just_pressed(&"interact"):
		step += 1
	# Move-stick / WASD up and down also flick through entries.
	if absf(input.move.y) > 0.6 and not _journal_stick_held:
		step += 1 if input.move.y > 0 else -1
		_journal_stick_held = true
	elif absf(input.move.y) < 0.3:
		_journal_stick_held = false
	journal_index = clampi(journal_index + step, 0, n - 1)


var _journal_stick_held := false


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

## How far off-centre (degrees) the crosshair may be and still find something: aiming at a
## keyhole shouldn't need pixel precision. Rings of rays are tried outward from the centre.
const FOCUS_SLACK_DEGREES: Array[float] = [2.0, 4.0]
## The same forgiveness for the close-up cursor, in pixels at 1080p.
const PICK_SLACK_PX: Array[float] = [14.0, 28.0]


func _find_focus() -> Interactable:
	var it := _focus_along(-eye.global_basis.z)
	if it:
		return it
	for deg in FOCUS_SLACK_DEGREES:
		for k in 8:
			var a := k * TAU / 8.0
			var off := (eye.global_basis.x * cos(a) + eye.global_basis.y * sin(a)) * tan(deg_to_rad(deg))
			it = _focus_along((-eye.global_basis.z + off).normalized())
			if it:
				return it
	return null


func _focus_along(dir: Vector3) -> Interactable:
	var from := eye.global_position
	var to := from + dir * reach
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
	var part := _pick_at(screen_pos)
	if part or view == null:
		return part
	var scale_px: float = view.size.y / 1080.0
	for r in PICK_SLACK_PX:
		for k in 8:
			var a := k * TAU / 8.0
			part = _pick_at(screen_pos + Vector2(cos(a), sin(a)) * r * scale_px)
			if part:
				return part
	return null


## How far from an inspected object a loose Pickup can lie and still be taken from its close-up.
const LOOSE_ITEM_REACH := 0.8


func _pick_at(screen_pos: Vector2) -> PuzzlePart:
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
		# A loose item lying right at the thing in the close-up (a key in a clock's base) is
		# takeable from the close-up too, even though it isn't part of that object.
		if it is Pickup and state == State.INSPECT and (it as Pickup).is_pickable() \
				and (it as Node3D).global_position.distance_to(inspecting.global_position) < LOOSE_ITEM_REACH:
			return it
		exclude.append(hit.rid)
	return null


func _ray(from: Vector3, to: Vector3, exclude: Array[RID], mask := INTERACT_MASK) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)


func _exit_tree() -> void:
	Highlight.clear(player_index)
