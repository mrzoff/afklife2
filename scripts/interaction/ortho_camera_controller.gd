extends Node3D
## Isometric orthographic camera with mouse/touch pan and wheel zoom.

@export var move_speed: float = 18.0
@export var zoom_speed: float = 4.0
@export var min_size: float = 8.0
@export var max_size: float = 36.0
@export var start_size: float = 18.0
@export var bounds: Rect2 = Rect2(-22, -18, 44, 36)

var _camera: Camera3D

var _dragging := false
var _last_pointer := Vector2.ZERO
var _pivot := Vector3.ZERO


func _ready() -> void:
	_camera = $Camera3D
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = start_size
	_camera.near = 0.05
	_camera.far = 200.0
	rotation_degrees = Vector3(-35.0, -45.0, 0.0)
	_pivot = global_position
	_apply_pivot()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
			_last_pointer = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_camera.size = clampf(_camera.size - zoom_speed * 0.35, min_size, max_size)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_camera.size = clampf(_camera.size + zoom_speed * 0.35, min_size, max_size)

	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pan_by_pixels(mm.relative)
		_last_pointer = mm.position

	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_dragging = touch.pressed
		_last_pointer = touch.position

	elif event is InputEventScreenDrag and _dragging:
		var drag := event as InputEventScreenDrag
		_pan_by_pixels(drag.relative)


func _process(delta: float) -> void:
	var keyboard := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)
	if keyboard != Vector2.ZERO:
		var right := Vector3.RIGHT.rotated(Vector3.UP, rotation.y)
		var forward := Vector3.FORWARD.rotated(Vector3.UP, rotation.y)
		_pivot += (right * keyboard.x + forward * keyboard.y) * move_speed * delta
		_clamp_pivot()
		_apply_pivot()


func _pan_by_pixels(relative: Vector2) -> void:
	var world_per_pixel := _camera.size / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var right := Vector3.RIGHT.rotated(Vector3.UP, rotation.y)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, rotation.y)
	_pivot -= right * relative.x * world_per_pixel
	_pivot += forward * relative.y * world_per_pixel
	_clamp_pivot()
	_apply_pivot()


func _clamp_pivot() -> void:
	_pivot.x = clampf(_pivot.x, bounds.position.x, bounds.end.x)
	_pivot.z = clampf(_pivot.z, bounds.position.y, bounds.end.y)
	_pivot.y = 0.0


func _apply_pivot() -> void:
	global_position = _pivot
