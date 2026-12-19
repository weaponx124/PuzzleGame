class_name SpotMiss
extends PuzzlePart
## The rest of a spot-the-difference picture: clicking here is a miss. Give it a layer-2 hitbox
## the size of the picture, a little behind the Spots.

@export var miss_text := "That looks just the same as the original."


func get_hint(player: Node) -> String:
	return glyph(player) + "Circle a difference"  # the same as a Spot, so hovering gives nothing away


func press(player: Node) -> void:
	Sfx.play_at(&"deny", self, -6.0)
	player.notify(miss_text)
