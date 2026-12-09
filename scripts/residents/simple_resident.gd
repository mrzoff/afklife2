extends Node3D
## Idle placeholder resident with a tiny bob so the village feels alive.

@export var bob_amp: float = 0.04
@export var bob_speed: float = 1.8

var _base_y: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_phase = randf() * TAU


func _process(delta: float) -> void:
	_phase += delta * bob_speed
	position.y = _base_y + sin(_phase) * bob_amp
