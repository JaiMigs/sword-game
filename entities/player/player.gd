extends CharacterBody2D
## Handles 8-directional top-down movement, 360-degree mouse aiming, and 3-hit combo swordplay.

const COMBO_STEPS: Array[Dictionary] = [
	{"anim": &"sword_swing_1", "damage": 15, "knockback": 150.0},
	{"anim": &"sword_swing_2", "damage": 18, "knockback": 165.0},
	{"anim": &"sword_swing_3", "damage": 28, "knockback": 250.0},
]

@export var move_speed: float = 150.0
@export var acceleration: float = 1400.0
@export var friction: float = 1600.0
@export var attack_move_speed_multiplier: float = 0.45
@export var combo_chain_cooldown: float = 0.04
@export var combo_finisher_cooldown: float = 0.18
@export var combo_reset_timeout: float = 0.65
@export var attack_buffer_duration: float = 0.16

var aim_direction: Vector2 = Vector2.RIGHT
var attack_direction: Vector2 = Vector2.RIGHT
var combo_step: int = 0
var is_attacking: bool = false
var _attack_cooldown_timer: float = 0.0
var _combo_reset_timer: float = 0.0
var _attack_buffer_timer: float = 0.0

@onready var aim_pivot: Node2D = $Visuals/AimPivot
@onready var slash_pivot: Node2D = $Visuals/SlashPivot
@onready var attack_pivot: Node2D = $AttackPivot
@onready var sword_hitbox: Hitbox = $AttackPivot/SwordHitbox
@onready var attack_animation_player: AnimationPlayer = $AttackAnimationPlayer


func _ready() -> void:
	# Join the "players" group so cameras and enemies can find players without hardcoded paths.
	if not is_in_group("players"):
		add_to_group("players")
	attack_animation_player.animation_finished.connect(_on_attack_animation_finished)
	sword_hitbox.hit_landed.connect(_on_sword_hitbox_hit_landed)


func _process(_delta: float) -> void:
	_apply_aim(_read_aim_direction())
	if _read_attack_input():
		request_attack()


func _physics_process(delta: float) -> void:
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)

	# Reset the combo cleanly after inactivity instead of waiting indefinitely on Hit 1 or Hit 2.
	if not is_attacking and combo_step > 0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			reset_combo()

	if not is_attacking and _attack_cooldown_timer <= 0.0 and _attack_buffer_timer > 0.0:
		_attack_buffer_timer = 0.0
		start_attack(aim_direction)

	var move_direction: Vector2 = _read_move_input()
	_apply_movement(move_direction, delta)
	move_and_slide()


func _read_move_input() -> Vector2:
	# Input.get_vector normalizes diagonal input automatically so diagonal speed matches straight speed.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _apply_movement(direction: Vector2, delta: float) -> void:
	var active_speed: float = move_speed * attack_move_speed_multiplier if is_attacking else move_speed
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * active_speed, acceleration * delta)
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


func _read_attack_input() -> bool:
	return Input.is_action_just_pressed("attack")


func request_attack() -> bool:
	if start_attack(aim_direction):
		_attack_buffer_timer = 0.0
		return true

	# Buffer slightly early clicks so fast combo presses chain smoothly when the swing ends.
	_attack_buffer_timer = attack_buffer_duration
	return false


func start_attack(direction: Vector2) -> bool:
	if is_attacking or _attack_cooldown_timer > 0.0:
		return false

	var step_index: int = combo_step % COMBO_STEPS.size()
	combo_step = step_index + 1
	_combo_reset_timer = 0.0

	# Lock each swing's direction when it begins, allowing re-aiming between combo hits.
	attack_direction = direction.normalized() if direction != Vector2.ZERO else aim_direction
	slash_pivot.rotation = attack_direction.angle()
	attack_pivot.rotation = attack_direction.angle()

	var step_data: Dictionary = COMBO_STEPS[step_index]
	sword_hitbox.configure_attack(step_data["damage"], step_data["knockback"], attack_direction, self)
	is_attacking = true
	attack_animation_player.play(step_data["anim"])
	EventBus.sword_swung.emit(combo_step, attack_direction)
	return true


func reset_combo() -> void:
	combo_step = 0
	_combo_reset_timer = 0.0


func cancel_attack() -> void:
	is_attacking = false
	_attack_buffer_timer = 0.0
	_attack_cooldown_timer = 0.0
	reset_combo()
	attack_animation_player.play(&"RESET")
	attack_animation_player.advance(0.0)
	attack_animation_player.stop()


func _on_attack_animation_finished(anim_name: StringName) -> void:
	if not is_attacking or not _is_combo_animation(anim_name):
		return

	is_attacking = false
	if combo_step >= COMBO_STEPS.size():
		reset_combo()
		_attack_cooldown_timer = combo_finisher_cooldown
	else:
		_attack_cooldown_timer = combo_chain_cooldown
		_combo_reset_timer = combo_reset_timeout


func _on_sword_hitbox_hit_landed(hurtbox: Hurtbox, damage: int, hit_position: Vector2) -> void:
	var target: Node = hurtbox.get_parent()
	var is_finisher: bool = combo_step >= COMBO_STEPS.size()
	EventBus.hit_landed.emit(target, damage, hit_position, is_finisher)


func _is_combo_animation(anim_name: StringName) -> bool:
	for step in COMBO_STEPS:
		if step["anim"] == anim_name:
			return true
	return false
