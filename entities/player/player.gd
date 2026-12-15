extends CharacterBody2D
## Handles 8-directional top-down movement, 360-degree mouse aiming, and 3-hit combo swordplay.

const FLOW_AURA_DODGE_COLOR: Color = Color(0.45, 0.96, 1.0, 0.38)
const FLOW_AURA_PARRY_COLOR: Color = Color(1.0, 0.88, 0.35, 0.44)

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
@export var dash_speed: float = 420.0
@export var dash_duration: float = 0.18
@export var dash_iframe_duration: float = 0.18
@export var dash_cooldown: float = 0.55
@export var dash_end_speed_multiplier: float = 0.85
@export var dash_tint_color: Color = Color(0.68, 0.96, 1.0, 1.0)
@export var flow_window_duration: float = 1.2
@export var flow_counter_damage_multiplier: float = 1.35
@export var flow_counter_knockback_multiplier: float = 1.2
@export var parry_window_duration: float = 0.20
@export var parry_whiff_recovery_duration: float = 0.30
@export var parry_move_speed_multiplier: float = 0.30
@export var parry_success_grace_duration: float = 0.20
@export var parry_whiff_tint_color: Color = Color(0.60, 0.56, 0.68, 1.0)

var aim_direction: Vector2 = Vector2.RIGHT
var attack_direction: Vector2 = Vector2.RIGHT
var dash_direction: Vector2 = Vector2.RIGHT
var combo_step: int = 0
var is_attacking: bool = false
var is_dashing: bool = false
var is_parrying: bool = false
var is_parry_whiffing: bool = false
var is_flow_active: bool = false
var flow_source: StringName = &""
var current_health: int = 100
var hit_taken_count: int = 0
var dodge_counter_count: int = 0
var perfect_parry_count: int = 0
var _attack_cooldown_timer: float = 0.0
var _combo_reset_timer: float = 0.0
var _attack_buffer_timer: float = 0.0
var _invulnerability_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_iframe_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _parry_timer: float = 0.0
var _parry_whiff_timer: float = 0.0
var _flow_timer: float = 0.0
var _dodge_counter_triggered_this_dash: bool = false
var _active_swing_is_flow_counter: bool = false
var _hit_flash_timer: float = 0.0
var _body_base_color: Color = Color.WHITE
var _spawn_position: Vector2 = Vector2.ZERO

@onready var body_visual: Polygon2D = $Visuals/Body
@onready var health_bar_fill: Polygon2D = $Visuals/HealthBar/BarFill
@onready var flow_aura: Polygon2D = $Visuals/FlowAura
@onready var dash_pivot: Node2D = $Visuals/DashPivot
@onready var dash_trail: Polygon2D = $Visuals/DashPivot/DashTrail
@onready var aim_pivot: Node2D = $Visuals/AimPivot
@onready var parry_pivot: Node2D = $Visuals/ParryPivot
@onready var parry_arc: Polygon2D = $Visuals/ParryPivot/ParryArc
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
	if _read_dodge_input():
		request_dash()
	if _read_parry_input():
		request_parry()
	if _read_attack_input():
		request_attack()
	_update_damage_visuals(delta)


func _physics_process(delta: float) -> void:
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
	_dash_iframe_timer = maxf(0.0, _dash_iframe_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	if is_flow_active:
		_flow_timer = maxf(0.0, _flow_timer - delta)
		if _flow_timer <= 0.0:
			_close_flow_window()

	if is_parrying:
		_parry_timer -= delta
		if _parry_timer <= 0.0:
			_enter_parry_whiff()
	elif is_parry_whiffing:
		_parry_whiff_timer -= delta
		if _parry_whiff_timer <= 0.0:
			_finish_parry_whiff()

	if is_dashing:
		_dash_timer -= delta
		velocity = dash_direction * dash_speed
		if _dash_timer <= 0.0:
			_finish_dash()
	else:
		# Reset the combo cleanly after inactivity instead of waiting indefinitely on Hit 1 or Hit 2.
		if not is_attacking and combo_step > 0:
			_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
			if _combo_reset_timer <= 0.0:
				reset_combo()

		if not is_attacking and not is_parrying and not is_parry_whiffing and _attack_cooldown_timer <= 0.0 and _attack_buffer_timer > 0.0:
			_attack_buffer_timer = 0.0
			start_attack(aim_direction)

		var move_direction: Vector2 = _read_move_input()
		_apply_movement(move_direction, delta)

	move_and_slide()


func _read_move_input() -> Vector2:
	# Input.get_vector normalizes diagonal input automatically so diagonal speed matches straight speed.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _apply_movement(direction: Vector2, delta: float) -> void:
	var active_speed: float = move_speed
	if is_parrying or is_parry_whiffing:
		active_speed = move_speed * parry_move_speed_multiplier
	elif is_attacking:
		active_speed = move_speed * attack_move_speed_multiplier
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


func _read_dodge_input() -> bool:
	return Input.is_action_just_pressed("dodge")


func _resolve_dash_direction() -> Vector2:
	var move_dir: Vector2 = _read_move_input()
	if move_dir.length_squared() > 0.001:
		return move_dir.normalized()
	return aim_direction


func request_dash() -> bool:
	return start_dash(_resolve_dash_direction())


func start_dash(direction: Vector2) -> bool:
	if is_dashing or is_parrying or is_parry_whiffing or _dash_cooldown_timer > 0.0:
		return false

	# Canceling an active swing lets players react mid-combo instead of getting animation-locked.
	if is_attacking:
		cancel_attack()

	dash_direction = direction.normalized() if direction.length_squared() > 0.001 else aim_direction
	is_dashing = true
	_dodge_counter_triggered_this_dash = false
	_dash_timer = dash_duration
	_dash_iframe_timer = dash_iframe_duration
	dash_pivot.rotation = dash_direction.angle()
	dash_trail.visible = true
	if _hit_flash_timer <= 0.0:
		body_visual.color = dash_tint_color
	velocity = dash_direction * dash_speed
	print("[Player] Dash -> dir=(%.2f, %.2f)" % [dash_direction.x, dash_direction.y])
	return true


func _finish_dash() -> void:
	is_dashing = false
	_dash_timer = 0.0
	_dash_cooldown_timer = dash_cooldown
	dash_trail.visible = false
	velocity = dash_direction * (move_speed * dash_end_speed_multiplier)
	if _hit_flash_timer <= 0.0:
		body_visual.color = _body_base_color


func _read_parry_input() -> bool:
	return Input.is_action_just_pressed("parry")


func request_parry() -> bool:
	return start_parry(aim_direction)


func start_parry(direction: Vector2) -> bool:
	if is_dashing or is_parrying or is_parry_whiffing:
		return false

	# Parry cancels an active sword swing so players can guard reactively.
	if is_attacking:
		cancel_attack()

	var parry_dir: Vector2 = direction.normalized() if direction.length_squared() > 0.001 else aim_direction
	parry_pivot.rotation = parry_dir.angle()
	is_parrying = true
	_parry_timer = parry_window_duration
	parry_arc.visible = true
	return true


func _enter_parry_whiff() -> void:
	is_parrying = false
	_parry_timer = 0.0
	is_parry_whiffing = true
	_parry_whiff_timer = parry_whiff_recovery_duration
	parry_arc.visible = false
	if _hit_flash_timer <= 0.0:
		body_visual.color = parry_whiff_tint_color
	print("[Player] Parry whiffed (%.2fs recovery)" % parry_whiff_recovery_duration)


func _finish_parry_whiff() -> void:
	is_parry_whiffing = false
	_parry_whiff_timer = 0.0
	if _hit_flash_timer <= 0.0:
		body_visual.color = _body_base_color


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
	if is_attacking or is_dashing or is_parrying or is_parry_whiffing or _attack_cooldown_timer > 0.0:
		return false

	var step_index: int = combo_step % COMBO_STEPS.size()
	combo_step = step_index + 1
	_combo_reset_timer = 0.0

	# Lock each swing's direction when it begins, allowing re-aiming between combo hits.
	attack_direction = direction.normalized() if direction != Vector2.ZERO else aim_direction
	slash_pivot.rotation = attack_direction.angle()
	attack_pivot.rotation = attack_direction.angle()

	var step_data: Dictionary = COMBO_STEPS[step_index]
	var swing_damage: int = step_data["damage"]
	var swing_knockback: float = step_data["knockback"]
	if is_flow_active:
		swing_damage = int(round(float(swing_damage) * flow_counter_damage_multiplier))
		swing_knockback *= flow_counter_knockback_multiplier
		_active_swing_is_flow_counter = true
		_close_flow_window()
		print("[Player] Counter-Strike empowered! (%d dmg)" % swing_damage)
	else:
		_active_swing_is_flow_counter = false

	sword_hitbox.configure_attack(swing_damage, swing_knockback, attack_direction, self)
	is_attacking = true
	attack_animation_player.play(step_data["anim"])
	EventBus.sword_swung.emit(combo_step, attack_direction)
	return true


func reset_combo() -> void:
	combo_step = 0
	_combo_reset_timer = 0.0


func cancel_attack() -> void:
	is_attacking = false
	_active_swing_is_flow_counter = false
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
	_active_swing_is_flow_counter = false
	if combo_step >= COMBO_STEPS.size():
		reset_combo()
		_attack_cooldown_timer = combo_finisher_cooldown
	else:
		_attack_cooldown_timer = combo_chain_cooldown
		_combo_reset_timer = combo_reset_timeout


func _on_sword_hitbox_hit_landed(hurtbox: Hurtbox, damage: int, hit_position: Vector2) -> void:
	var target: Node = hurtbox.get_parent()
	var is_finisher: bool = combo_step >= COMBO_STEPS.size() or _active_swing_is_flow_counter
	EventBus.hit_landed.emit(target, damage, hit_position, is_finisher)


func is_dash_invulnerable() -> bool:
	return _dash_iframe_timer > 0.0


func is_invulnerable() -> bool:
	return _invulnerability_timer > 0.0 or _dash_iframe_timer > 0.0


func _on_hurtbox_damaged(amount: int, knockback: Vector2, hit_position: Vector2, attacker: Node) -> void:
	if amount <= 0:
		return

	if is_parrying:
		_trigger_perfect_parry(attacker, hit_position)
		return

	if is_dash_invulnerable():
		if not _dodge_counter_triggered_this_dash:
			_trigger_dodge_counter(attacker, hit_position)
		return

	if is_invulnerable():
		return

	if is_parry_whiffing:
		is_parry_whiffing = false
		_parry_whiff_timer = 0.0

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


func _trigger_dodge_counter(attacker: Node, _hit_position: Vector2) -> void:
	_dodge_counter_triggered_this_dash = true
	dodge_counter_count += 1
	_open_flow_window(&"dodge_counter")
	EventBus.dodge_counter_triggered.emit(attacker, global_position)
	print("[Player] DODGE-COUNTER! Flow Window active (%.2fs)" % flow_window_duration)


func _trigger_perfect_parry(attacker: Node, hit_position: Vector2) -> void:
	is_parrying = false
	_parry_timer = 0.0
	is_parry_whiffing = false
	_parry_whiff_timer = 0.0
	parry_arc.visible = false
	if _hit_flash_timer <= 0.0:
		body_visual.color = _body_base_color

	perfect_parry_count += 1
	_invulnerability_timer = maxf(_invulnerability_timer, parry_success_grace_duration)
	_open_flow_window(&"perfect_parry")

	if is_instance_valid(attacker) and attacker.has_method("apply_parry_stagger"):
		var push_dir: Vector2 = (attacker.global_position - global_position).normalized()
		attacker.call("apply_parry_stagger", push_dir)

	EventBus.perfect_parry_triggered.emit(attacker, hit_position)
	print("[Player] PERFECT PARRY! Flow Window active (%.2fs)" % flow_window_duration)


func _open_flow_window(source: StringName) -> void:
	is_flow_active = true
	flow_source = source
	_flow_timer = flow_window_duration
	flow_aura.color = FLOW_AURA_PARRY_COLOR if source == &"perfect_parry" else FLOW_AURA_DODGE_COLOR
	flow_aura.visible = true
	EventBus.flow_window_changed.emit(true, source, flow_window_duration)


func _close_flow_window() -> void:
	if not is_flow_active:
		return
	is_flow_active = false
	flow_source = &""
	_flow_timer = 0.0
	flow_aura.visible = false
	flow_aura.scale = Vector2.ONE
	EventBus.flow_window_changed.emit(false, &"", 0.0)


func _respawn_at_spawn() -> void:
	print("[Player] Defeated! Respawning at spawn with %d/%d HP." % [max_health, max_health])
	cancel_attack()
	is_dashing = false
	_dash_timer = 0.0
	_dash_iframe_timer = 0.0
	_dash_cooldown_timer = 0.0
	is_parrying = false
	_parry_timer = 0.0
	is_parry_whiffing = false
	_parry_whiff_timer = 0.0
	parry_arc.visible = false
	_dodge_counter_triggered_this_dash = false
	_active_swing_is_flow_counter = false
	_close_flow_window()
	dash_trail.visible = false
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
			if is_dashing:
				body_visual.color = dash_tint_color
			elif is_parry_whiffing:
				body_visual.color = parry_whiff_tint_color
			else:
				body_visual.color = _body_base_color

	if _dash_iframe_timer > 0.0:
		body_visual.modulate.a = 0.65
	elif _invulnerability_timer > 0.0:
		body_visual.modulate.a = 0.45 if int(Time.get_ticks_msec() / 45.0) % 2 == 0 else 1.0
	else:
		body_visual.modulate.a = 1.0

	if is_flow_active:
		var pulse: float = 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.025)
		flow_aura.scale = Vector2(pulse, pulse)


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
