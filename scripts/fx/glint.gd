class_name Glint
extends Sprite3D
## A four-point sparkle that flashes now and then on loot, so valuables catch the eye
## without a HUD marker. Added by Pickup for items with a loot_value.

static var _star: ImageTexture

var _wait := 0.0
var _t := -1.0


func _ready() -> void:
	texture = _star_texture()
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	no_depth_test = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	transparent = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pixel_size = 0.0022
	modulate = Color(1.0, 0.95, 0.8)
	scale = Vector3.ZERO
	_wait = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	if _t < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_t = 0.0
		return
	_t += delta
	var k := _t / 0.45
	if k >= 1.0:
		_t = -1.0
		_wait = randf_range(2.5, 5.0)
		scale = Vector3.ZERO
		return
	var s := sin(k * PI)
	scale = Vector3.ONE * s
	rotation.z = k * 0.6


static func _star_texture() -> ImageTexture:
	if _star:
		return _star
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var cross := exp(-absf(u) * 22.0) * exp(-v * v * 3.0) + exp(-absf(v) * 22.0) * exp(-u * u * 3.0)
			var core := exp(-(u * u + v * v) * 40.0)
			var a := clampf(cross + core, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_star = ImageTexture.create_from_image(img)
	return _star
