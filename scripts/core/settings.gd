extends Node
## Player-facing options, saved to user://settings.cfg. Scripted runs (tests, captures)
## always use the defaults so results don't depend on the machine.

signal changed

const PATH := "user://settings.cfg"

## Two-person holds (spring levers): press once to grab, press again to let go.
var hold_toggle := false
var invert_y := false
var look_sensitivity := 1.0  ## Multiplier for mouse and stick look.


func _ready() -> void:
	if not _scripted():
		load_settings()


func set_option(option: StringName, value: Variant) -> void:
	set(option, value)
	if not _scripted():
		save_settings()
	changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	hold_toggle = cfg.get_value("controls", "hold_toggle", hold_toggle)
	invert_y = cfg.get_value("controls", "invert_y", invert_y)
	look_sensitivity = cfg.get_value("controls", "look_sensitivity", look_sensitivity)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "hold_toggle", hold_toggle)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "look_sensitivity", look_sensitivity)
	cfg.save(PATH)


func reset_defaults() -> void:
	hold_toggle = false
	invert_y = false
	look_sensitivity = 1.0


func _scripted() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--run-tests" or a.begins_with("--capture"):
			return true
	return false
