class_name PlayerAvatar
extends Node3D
## The body the *other* player sees: one of the two thieves. Picks idle / walk / run from the
## player's ground speed and tilts the head with the player's pitch. Hidden from its own
## player's camera via render layers.
##
## Character models are imported with Godot's humanoid retargeting (a BoneMap per model in
## its .glb.import, skeleton renamed to "GeneralSkeleton"), so every thief shares bone names
## and any model's animations can drive any other. `anim_source` borrows them.

@export var idle_anim: StringName = &"idle"
@export var walk_anim: StringName = &"walk"
@export var run_anim: StringName = &"run"
## Scene whose AnimationPlayer supplies idle/walk/run, for models without their own.
@export var anim_source: PackedScene
@export var walk_speed := 1.3  ## Ground speed (m/s) the walk cycle was authored for.
@export var run_speed := 3.6
## Overrides every surface's roughness when >= 0 (some models ship too glossy).
@export var roughness := -1.0
## Height of the head bone (base of the skull) above the floor. The child named "Model" is
## scaled and lifted to match, since downloaded models come in any unit and origin.
@export var head_height := 1.55
## Degrees to lower both upper arms after animating: animations borrowed from a model rigged
## in an A-pose hold a T-pose model's arms away from its sides.
@export var arm_drop := 0.0

const CROUCH_ANIM := &"landing"
const CROUCH_TIME := 0.3

var pitch := 0.0  ## Radians, + looks up. Set by the player each frame.
var crouching := false  ## Set by the player; holds a squat pose instead of walking.

var _anim: AnimationPlayer
var _prefix := ""  ## "crew/" when the animations come from anim_source.

static var _borrowed := {}  ## anim_source path -> AnimationLibrary, shared by all avatars.


func _ready() -> void:
	_anim = find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if anim_source:
		_anim.add_animation_library(&"crew", _library_from(anim_source))
		_prefix = "crew/"
	for n: StringName in [idle_anim, walk_anim, run_anim]:
		_anim.get_animation(_name(n)).loop_mode = Animation.LOOP_LINEAR
	_anim.play(_name(idle_anim))
	var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_fit_model(skeleton)
	var tilt := HeadTilt.new()
	tilt.avatar = self
	skeleton.add_child(tilt)


## Render only on `layer_bit` (the other player's camera sees it, its own doesn't).
func setup(layer_bit: int) -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.layers = layer_bit
		if roughness >= 0.0:
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					var m := mat.duplicate() as BaseMaterial3D
					m.roughness = roughness
					mi.set_surface_override_material(s, m)


## Called each physics frame with the player's horizontal speed (m/s).
func set_ground_speed(speed: float) -> void:
	if not _anim:
		return
	if crouching:
		# No crouch-walk clip: hold the deepest frame of the landing squat.
		if _anim.current_animation != _name(CROUCH_ANIM):
			_anim.play(_name(CROUCH_ANIM), 0.2)
			_anim.seek(CROUCH_TIME, true)
		_anim.speed_scale = 0.0
		return
	var want := idle_anim
	var scale := 1.0
	if speed > run_speed * 0.75:
		want = run_anim
		scale = speed / run_speed
	elif speed > 0.15:
		want = walk_anim
		scale = clampf(speed / walk_speed, 0.6, 1.8)
	if _anim.current_animation != _name(want):
		_anim.play(_name(want), 0.2)
	_anim.speed_scale = scale


## Scale and lift "Model" so in the idle pose the toes rest on the floor and the head bone is
## at head_height.
func _fit_model(sk: Skeleton3D) -> void:
	var model := get_node_or_null(^"Model") as Node3D
	if not model:
		return
	# Measure the idle pose, not the rest pose: animations can move the hips well away from it.
	_anim.advance(0.0)
	var to_model := model.global_transform.affine_inverse() * sk.global_transform
	var head := (to_model * sk.get_bone_global_pose(sk.find_bone("Head"))).origin
	var toes := (to_model * sk.get_bone_global_pose(sk.find_bone("LeftToes"))).origin
	var s := head_height / (head.y - toes.y)
	model.scale = Vector3.ONE * s
	model.position.y = -toes.y * s + 0.02


func _name(n: StringName) -> StringName:
	return StringName(_prefix + String(n))


static func _library_from(scene: PackedScene) -> AnimationLibrary:
	if not _borrowed.has(scene.resource_path):
		var inst := scene.instantiate()
		var ap := inst.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		_borrowed[scene.resource_path] = ap.get_animation_library(&"")
		inst.free()
	return _borrowed[scene.resource_path]


## Tilts neck and head after the animation has posed them, so the body looks where its
## player looks, and applies arm_drop. Bone names are the humanoid profile's.
class HeadTilt extends SkeletonModifier3D:
	var avatar: PlayerAvatar
	var _bones: Array[int] = []

	func _process_modification() -> void:
		var sk := get_skeleton()
		if not sk or not avatar:
			return
		if _bones.is_empty():
			for n in ["Neck", "Head"]:
				var b := sk.find_bone(n)
				if b >= 0:
					_bones.append(b)
		var angle := clampf(avatar.pitch, -0.9, 0.9) * 0.5
		for b in _bones:
			var gp := sk.get_bone_global_pose(b)
			gp.basis = Basis(Vector3.RIGHT, -angle) * gp.basis
			sk.set_bone_global_pose(b, gp)
		if avatar.arm_drop != 0.0:
			for side in [["LeftUpperArm", 1.0], ["RightUpperArm", -1.0]]:
				var a := sk.find_bone(side[0])
				var ap := sk.get_bone_global_pose(a)
				ap.basis = Basis(Vector3.FORWARD, deg_to_rad(avatar.arm_drop) * side[1]) * ap.basis
				sk.set_bone_global_pose(a, ap)
