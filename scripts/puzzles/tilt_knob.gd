class_name TiltKnob
extends PuzzlePart
## One of the knobs round a TiltMaze: click (or nudge) to tilt the maze toward `dir`.
## A knob with `dir` "R" puts the marble back at the start.

@export var dir := "N"
@export var maze_path: NodePath = ^".."

var _tween: Tween


func get_hint(player: Node) -> String:
	if dir == "R":
		return glyph(player) + "Start the marble again"
	var names := {"N": "away", "S": "toward you", "E": "right", "W": "left"}
	return glyph(player) + "Tilt the maze %s" % names.get(dir, dir)


func press(player: Node) -> void:
	var maze := get_node(maze_path) as TiltMaze
	if maze == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector3.ONE * 0.85, 0.05)
	_tween.tween_property(self, "scale", Vector3.ONE, 0.1)
	if dir == "R":
		maze.reset_marble()
	else:
		maze.tilt(dir)


func nudge(player: Node, _steps: int) -> void:
	press(player)
