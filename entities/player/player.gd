extends CharacterBody2D
## Handles responsive 8-directional top-down movement and 360-degree mouse aiming.

@export var move_speed: float = 150.0
@export var acceleration: float = 1400.0
@export var friction: float = 1600.0

var aim_direction: Vector2 = Vector2.RIGHT

@onready var aim_pivot: Node2D = $Visuals/AimPivot


func _ready() -> void:
	# Join the "players" group so cameras and enemies can find players without hardcoded paths.
	if not is_in_group("players"):
		add_to_group("players")


func _process(_delta: float) -> void:
	_apply_aim(_read_aim_direction())


func _physics_process(delta: float) -> void:
	var move_direction: Vector2 = _read_move_input()
	_apply_movement(move_direction, delta)
	move_and_slide()


func _read_move_input() -> Vector2:
	# Input.get_vector normalizes diagonal input automatically so diagonal speed matches straight speed.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _apply_movement(direction: Vector2, delta: float) -> void:
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * move_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


func _read_aim_direction() -> Vector2:
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	# Keep the current aim direction when the cursor sits directly on the player's center.
	if to_mouse.length_squared() < 0.001:
		return aim_direction
	return to_mouse.normalized()


func _apply_aim(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	aim_direction = direction.normalized()
	aim_pivot.rotation = aim_direction.angle()
