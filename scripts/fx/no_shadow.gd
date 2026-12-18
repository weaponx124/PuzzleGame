extends Node3D
## Put on a decor root whose model shouldn't cast shadows (a chandelier around a ceiling light,
## a flat rug). Imported models can't be edited in place, so this switches it off at load.


func _ready() -> void:
	_off(self)


func _off(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_off(c)
