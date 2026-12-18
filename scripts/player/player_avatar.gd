class_name PlayerAvatar
extends Node3D
## The body the *other* player sees: a rigged crew member whose suit is tinted in the
## player's colour. Picks idle / walk / run from the player's ground speed and tilts the
## head with the player's pitch. Hidden from its own player's camera via render layers.

const IDLE := &"Rig|idle"
const WALK := &"Rig|walk"
const RUN := &"Rig|run"
const WALK_SPEED := 1.3  ## Ground speed (m/s) the walk cycle was authored for.
const RUN_SPEED := 3.6
const SUIT_MESH := &"Object_79"  ## The imported MeshInstance3D that holds the suit.

## Suit tint per player index; multiplies the grey suit texture.
const SUIT_TINTS := [Color(0.95, 0.72, 0.52), Color(0.55, 0.68, 0.95)]

var pitch := 0.0  ## Radians, + looks up. Set by the player each frame.

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _tilt: HeadTilt


func _ready() -> void:
	_anim = find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_skeleton = find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n: StringName in [IDLE, WALK, RUN]:
		_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anim.play(IDLE)
	_tilt = HeadTilt.new()
	_tilt.avatar = self
	_skeleton.add_child(_tilt)


## Render only on `layer_bit` and tint the suit for this player.
func setup(player_index: int, layer_bit: int) -> void:
	var tint: Color = SUIT_TINTS[player_index % SUIT_TINTS.size()]
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.layers = layer_bit
		# Cloth and skin, not plastic: the source material is quite glossy.
		var mat := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		mat.roughness = 0.85
		if mi.name == SUIT_MESH:
			mat.albedo_color = tint
		mi.material_override = mat


## Called each physics frame with the player's horizontal speed (m/s).
func set_ground_speed(speed: float) -> void:
	if not _anim:
		return
	var want := IDLE
	var scale := 1.0
	if speed > RUN_SPEED * 0.75:
		want = RUN
		scale = speed / RUN_SPEED
	elif speed > 0.15:
		want = WALK
		scale = clampf(speed / WALK_SPEED, 0.6, 1.8)
	if _anim.current_animation != want:
		_anim.play(want, 0.2)
	_anim.speed_scale = scale


## Tilts the head bone after the animation has posed it, so the body looks where its
## player looks.
class HeadTilt extends SkeletonModifier3D:
	var avatar: PlayerAvatar
	var _head := -1
	var _neck := -1

	func _process_modification() -> void:
		var sk := get_skeleton()
		if not sk or not avatar:
			return
		if _head < 0:
			_head = sk.find_bone("Head_06")
			_neck = sk.find_bone("Neck_05")
			if _head < 0 or _neck < 0:
				return
		var angle := clampf(avatar.pitch, -0.9, 0.9) * 0.5
		for b: int in [_neck, _head]:
			var gp := sk.get_bone_global_pose(b)
			gp.basis = Basis(Vector3.RIGHT, -angle) * gp.basis
			sk.set_bone_global_pose(b, gp)
