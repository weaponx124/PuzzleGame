class_name FlickerLight
extends OmniLight3D
## Firelight / candlelight: energy and range wobble with layered noise.

@export var amount := 0.25  ## Fraction of the base energy that flickers.
@export var speed := 1.0

var _base := 1.0
var _t := 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_base = light_energy
	_noise.frequency = 2.0
	_noise.seed = randi()


func _process(delta: float) -> void:
	_t += delta * speed
	var n := _noise.get_noise_1d(_t * 10.0) * 0.7 + _noise.get_noise_1d(_t * 37.0) * 0.3
	light_energy = _base * (1.0 + n * amount * 2.0)
