extends Node3D
## Lightweight wanderer for Visual Prototype 0.1 birds.

@export var roam_radius: float = 4.0
@export var fly_height: float = 2.4
@export var speed: float = 1.6

var _origin := Vector3.ZERO
var _target := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_origin = global_position
	_pick_target()


func _process(delta: float) -> void:
	var to_target := _target - global_position
	if to_target.length() < 0.2:
		_pick_target()
		return
	global_position += to_target.normalized() * speed * delta
	look_at(_target, Vector3.UP)


func _pick_target() -> void:
	var angle := _rng.randf() * TAU
	var dist := _rng.randf_range(0.8, roam_radius)
	_target = _origin + Vector3(cos(angle) * dist, fly_height + _rng.randf_range(-0.3, 0.5), sin(angle) * dist)
