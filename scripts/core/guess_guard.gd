class_name GuessGuard
extends RefCounted
## Stops a puzzle from being solved by guessing or spamming. A part asks `allow()` before it
## takes an attempt and reports each wrong one with `wrong()`. A few wrong tries in a row are free
## (working through the last options by elimination is fine); after that the mechanism jams for a
## while, and each jam lasts longer than the last. Free tries and jam times follow the room's
## `Level.tier` (later rooms are stricter). A right answer gives one free try back.

const JAM_SECONDS: Array[float] = [10.0, 20.0, 40.0, 60.0]

## Turn off to let scripted runs try freely (tests set this when they mean to brute-force).
static var enabled := true

var free_tries := 3
var misses := 0
var jams := 0
var jam_text := "It's jammed. Give it %d seconds."
var _until_msec := 0


static func for_node(n: Node, free_override := -1) -> GuessGuard:
	var g := GuessGuard.new()
	var tier := 1
	if n and n.is_inside_tree():
		var lv := n.get_tree().get_first_node_in_group(&"level")
		if lv and "tier" in lv:
			tier = int(lv.tier)
	g.free_tries = free_override if free_override >= 0 else (3 if tier <= 2 else 2)
	return g


func jammed() -> bool:
	return enabled and Time.get_ticks_msec() < _until_msec


func seconds_left() -> int:
	return maxi(1, ceili((_until_msec - Time.get_ticks_msec()) / 1000.0))


## True if an attempt may be made now; otherwise tells the player how long it's jammed for.
func allow(player: Node, at: Node3D = null) -> bool:
	if not jammed():
		return true
	if at:
		Sfx.play_at(&"locked", at, -6.0)
	if player and player.has_method("notify"):
		player.notify(jam_text % seconds_left())
	return false


## A wrong attempt. Returns true if it jammed the mechanism.
func wrong(player: Node, at: Node3D = null) -> bool:
	if not enabled:
		return false
	misses += 1
	if misses <= free_tries:
		return false
	misses = 0
	var secs: float = JAM_SECONDS[mini(jams, JAM_SECONDS.size() - 1)]
	jams += 1
	_until_msec = Time.get_ticks_msec() + int(secs * 1000.0)
	if at:
		Sfx.play_at(&"locked", at)
	if player and player.has_method("notify"):
		player.notify(("Too many wrong tries: " + jam_text) % int(secs))
	return true


func right() -> void:
	misses = maxi(0, misses - 1)
