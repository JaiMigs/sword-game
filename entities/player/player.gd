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
@export var max_health: int = 100
@export var invulnerability_duration: float = 0.22
@export var respawn_invulnerability_duration: float = 0.50
@export var hit_flash_duration: float = 0.10
@export var hit_flash_color: Color = Color(1.0, 0.42, 0.42, 1.0)

var aim_direction: Vector2 = Vector2.RIGHT
var attack_direction: Vector2 = Vector2.RIGHT
var combo_step: int = 0
var is_attacking: bool = false
var current_health: int = 100
var hit_taken_count: int = 0
var _attack_cooldown_timer: float = 0.0
var _combo_reset_timer: float = 0.0
var _attack_buffer_timer: float = 0.0
var _invulnerability_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _body_base_color: Color = Color.WHITE
var _spawn_position: Vector2 = Vector2.ZERO

@onready var body_visual: Polygon2D = $Visuals/Body
@onready var health_bar_fill: Polygon2D = $Visuals/HealthBar/BarFill
@onready var aim_pivot: Node2D = $Visuals/AimPivot
@onready var slash_pivot: Node2D = $Visuals/SlashPivot
@onready var attack_pivot: Node2D = $AttackPivot
@onready var sword_hitbox: Hitbox = $AttackPivot/SwordHitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_animation_player: AnimationPlayer = $AttackAnimationPlayer


func _ready() -> void:
	# Join the "players" group so cameras and enemies can find players without hardcoded paths.
	if not is_in_group("players"):
		add_to_group("players")
	current_health = max_health
	_body_base_color = body_visual.color
	_spawn_position = global_position
	if get_parent() != null:
		var spawn_marker: Node2D = get_parent().get_node_or_null("PlayerSpawn") as Node2D
		if spawn_marker != null:
			_spawn_position = spawn_marker.global_position
	_update_health_bar()
	hurtbox.damaged.connect(_on_hurtbox_damaged)
	attack_animation_player.animation_finished.connect(_on_attack_animation_finished)
	sword_hitbox.hit_landed.connect(_on_sword_hitbox_hit_landed)


func _process(delta: float) -> void:
	_apply_aim(_read_aim_direction())
	if _read_attack_input():
		request_attack()
	_update_damage_visuals(delta)


func _physics_process(delta: float) -> void:
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)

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


func is_invulnerable() -> bool:
	return _invulnerability_timer > 0.0


func _on_hurtbox_damaged(amount: int, knockback: Vector2, _hit_position: Vector2, _attacker: Node) -> void:
	if amount <= 0 or is_invulnerable():
		return

	hit_taken_count += 1
	current_health = maxi(0, current_health - amount)
	velocity = knockback
	print("[Player] Took %d damage (HP: %d/%d)" % [amount, current_health, max_health])

	if current_health <= 0:
		_respawn_at_spawn()
	else:
		_invulnerability_timer = invulnerability_duration
		_trigger_hit_flash()
		_update_health_bar()


func _respawn_at_spawn() -> void:
	print("[Player] Defeated! Respawning at spawn with %d/%d HP." % [max_health, max_health])
	cancel_attack()
	current_health = max_health
	velocity = Vector2.ZERO
	global_position = _spawn_position
	_invulnerability_timer = respawn_invulnerability_duration
	_hit_flash_timer = 0.0
	body_visual.color = _body_base_color
	_update_health_bar()


func _trigger_hit_flash() -> void:
	body_visual.color = hit_flash_color
	_hit_flash_timer = hit_flash_duration


func _update_damage_visuals(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			body_visual.color = _body_base_color

	if _invulnerability_timer > 0.0:
		body_visual.modulate.a = 0.45 if int(Time.get_ticks_msec() / 45.0) % 2 == 0 else 1.0
	else:
		body_visual.modulate.a = 1.0


func _update_health_bar() -> void:
	var ratio: float = clampf(float(current_health) / float(max_health), 0.0, 1.0)
	health_bar_fill.scale.x = ratio
	if ratio <= 0.25:
		health_bar_fill.color = Color(0.92, 0.28, 0.28, 1.0)
	elif ratio <= 0.50:
		health_bar_fill.color = Color(0.96, 0.74, 0.24, 1.0)
	else:
		health_bar_fill.color = Color(0.32, 0.85, 0.48, 1.0)


func _is_combo_animation(anim_name: StringName) -> bool:
	for step in COMBO_STEPS:
		if step["anim"] == anim_name:
			return true
	return false
