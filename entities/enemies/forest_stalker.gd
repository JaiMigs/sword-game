extends CharacterBody2D
## First enemy AI (Skirmisher): navigates obstacles, visually telegraphs attacks, and performs a 2-hit lunge.

enum State { IDLE, CHASE, TELEGRAPH, LUNGE_1, BETWEEN_LUNGES, LUNGE_2, RECOVER, STAGGERED, BROKEN }

const TELEGRAPH_BODY_COLOR: Color = Color(1.0, 0.62, 0.26, 1.0)
const STAGGERED_BODY_COLOR: Color = Color(0.98, 0.88, 0.42, 1.0)
const BROKEN_BODY_COLOR: Color = Color(1.0, 0.80, 0.30, 1.0)
const NORMAL_BREAK_BAR_COLOR: Color = Color(0.98, 0.72, 0.22, 1.0)
const BROKEN_BAR_COLOR: Color = Color(1.0, 0.94, 0.52, 1.0)

@export var move_speed: float = 95.0
@export var acceleration: float = 900.0
@export var friction: float = 1000.0
@export var detection_radius: float = 220.0
@export var disengage_radius: float = 360.0
@export var preferred_attack_distance: float = 42.0
@export var path_refresh_interval: float = 0.10
@export var target_group: StringName = &"players"

@export var attack_trigger_range: float = 76.0
@export var telegraph_duration: float = 0.42
@export var lunge_1_duration: float = 0.16
@export var between_lunges_duration: float = 0.24
@export var lunge_2_duration: float = 0.18
@export var recover_duration: float = 0.65
@export var post_attack_cooldown: float = 0.35
@export var parry_stagger_duration: float = 0.90
@export var parry_recoil_speed: float = 175.0
@export var lunge_1_speed: float = 260.0
@export var lunge_2_speed: float = 290.0
@export var lunge_1_damage: int = 12
@export var lunge_2_damage: int = 16
@export var lunge_1_knockback: float = 140.0
@export var lunge_2_knockback: float = 190.0
@export var windup_pullback_pixels: float = 4.0
@export var max_health: int = 80
@export var hit_flash_duration: float = 0.08
@export var hit_flash_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var max_break: float = 100.0
@export var break_decay_delay: float = 3.5
@export var break_decay_rate: float = 12.0
@export var broken_duration: float = 2.8
@export var broken_damage_multiplier: float = 1.35
@export var mark_damage_multiplier: float = 1.35

var current_state: State = State.IDLE
var facing_direction: Vector2 = Vector2.LEFT
var attack_direction: Vector2 = Vector2.RIGHT
var current_health: int = 80
var current_break: float = 0.0
var hit_count: int = 0
var break_count: int = 0
var mark_applied_count: int = 0
var mark_consumed_count: int = 0
var _is_dead: bool = false
var _hit_flash_timer: float = 0.0
var _break_decay_delay_timer: float = 0.0
var _mark_timer: float = 0.0
var _target: Node2D = null
var _path_refresh_timer: float = 0.0
var _state_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _body_base_color: Color = Color(0.76, 0.28, 0.34, 1.0)
var _mantle_base_color: Color = Color(0.24, 0.45, 0.32, 1.0)

@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var visuals: Node2D = $Visuals
@onready var mantle_visual: Polygon2D = $Visuals/Mantle
@onready var body_visual: Polygon2D = $Visuals/Body
@onready var facing_pivot: Node2D = $Visuals/FacingPivot
@onready var state_indicator: Polygon2D = $Visuals/StateIndicator
@onready var mark_indicator: Polygon2D = $Visuals/MarkIndicator
@onready var health_bar_fill: Polygon2D = $Visuals/HealthBar/BarFill
@onready var break_bar_fill: Polygon2D = $Visuals/BreakBar/BarFill
@onready var lunge_pivot: Node2D = $Visuals/LungePivot
@onready var claw_slash: Polygon2D = $Visuals/LungePivot/ClawSlash
@onready var telegraph_glint: Polygon2D = $Visuals/TelegraphGlint
@onready var body_collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var attack_pivot: Node2D = $AttackPivot
@onready var lunge_hitbox: Hitbox = $AttackPivot/LungeHitbox
@onready var lunge_hitbox_shape: CollisionShape2D = $AttackPivot/LungeHitbox/CollisionShape2D


func _ready() -> void:
	if not is_in_group("enemies"):
		add_to_group("enemies")
	current_health = max_health
	current_break = 0.0
	_body_base_color = body_visual.color
	_mantle_base_color = mantle_visual.color
	_update_health_bar()
	_update_break_bar()
	hurtbox.damaged.connect(_on_hurtbox_damaged)
	facing_pivot.rotation = facing_direction.angle()
	_reset_attack_visuals()
	mark_indicator.visible = false
	mark_indicator.scale = Vector2.ONE
	state_indicator.color = Color(0.55, 0.62, 0.72, 0.85)


func _process(_delta: float) -> void:
	if _is_dead:
		return
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - _delta)
		if _hit_flash_timer <= 0.0:
			mantle_visual.color = _mantle_base_color
			_restore_state_body_color()
	if is_marked():
		var pulse: float = 1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.024)
		mark_indicator.scale = Vector2(pulse, pulse)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	# Wait until the NavigationServer2D map finishes its initial sync.
	if NavigationServer2D.map_get_iteration_id(navigation_agent.get_navigation_map()) == 0:
		return

	if current_state == State.IDLE or current_state == State.CHASE:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	if not is_broken() and current_break > 0.0:
		if _break_decay_delay_timer > 0.0:
			_break_decay_delay_timer = maxf(0.0, _break_decay_delay_timer - delta)
		else:
			current_break = maxf(0.0, current_break - break_decay_rate * delta)
			_update_break_bar()

	if _mark_timer > 0.0:
		_mark_timer = maxf(0.0, _mark_timer - delta)
		if _mark_timer <= 0.0:
			mark_indicator.visible = false
			mark_indicator.scale = Vector2.ONE

	_target = _find_nearest_player()

	match current_state:
		State.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			if _target != null and global_position.distance_to(_target.global_position) <= detection_radius:
				_enter_chase()
		State.CHASE:
			if not is_instance_valid(_target) or global_position.distance_to(_target.global_position) > disengage_radius:
				_target = null
				_enter_idle()
				velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			else:
				var distance_to_target: float = global_position.distance_to(_target.global_position)
				_update_facing(_target.global_position - global_position)

				if _attack_cooldown_timer <= 0.0 and distance_to_target <= attack_trigger_range and _has_clear_line_of_sight(_target.global_position):
					_enter_telegraph()
				elif distance_to_target <= preferred_attack_distance:
					velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
				else:
					_steer_toward_target(delta)
		State.TELEGRAPH:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			# Track slightly during early windup, then lock direction so sidestepping rewards the player.
			if is_instance_valid(_target) and _state_timer > telegraph_duration * 0.5:
				_aim_attack_toward(_target.global_position)
			_apply_coil_visual()
			if _state_timer <= 0.0:
				_enter_lunge(1)
		State.LUNGE_1:
			_state_timer -= delta
			velocity = attack_direction * lunge_1_speed
			if _state_timer <= 0.0:
				_end_active_lunge()
				_enter_between_lunges()
		State.BETWEEN_LUNGES:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, friction * 1.5 * delta)
			if is_instance_valid(_target):
				_aim_attack_toward(_target.global_position)
			_apply_coil_visual()
			if _state_timer <= 0.0:
				_enter_lunge(2)
		State.LUNGE_2:
			_state_timer -= delta
			velocity = attack_direction * lunge_2_speed
			if _state_timer <= 0.0:
				_end_active_lunge()
				_enter_recover()
		State.RECOVER:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			if _state_timer <= 0.0:
				_finish_recovery_to_chase_or_idle()
		State.STAGGERED:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			if _state_timer <= 0.0:
				_finish_recovery_to_chase_or_idle()
		State.BROKEN:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
			visuals.position = Vector2(sin(Time.get_ticks_msec() * 0.06) * 1.2, 0.0)
			break_bar_fill.scale.x = clampf(_state_timer / maxf(0.01, broken_duration), 0.0, 1.0)
			if _state_timer <= 0.0:
				visuals.position = Vector2.ZERO
				current_break = 0.0
				break_bar_fill.color = NORMAL_BREAK_BAR_COLOR
				_update_break_bar()
				_finish_recovery_to_chase_or_idle()

	move_and_slide()


func _steer_toward_target(delta: float) -> void:
	_path_refresh_timer -= delta
	if _path_refresh_timer <= 0.0:
		navigation_agent.target_position = _target.global_position
		_path_refresh_timer = path_refresh_interval

	var next_point: Vector2 = navigation_agent.get_next_path_position()
	var steer_vector: Vector2 = next_point - global_position
	if steer_vector.length_squared() > 1.0:
		velocity = velocity.move_toward(steer_vector.normalized() * move_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


func _enter_idle() -> void:
	var changed: bool = current_state != State.IDLE
	current_state = State.IDLE
	_reset_attack_visuals()
	state_indicator.color = Color(0.55, 0.62, 0.72, 0.85)
	if changed:
		print("[ForestStalker] State -> IDLE")


func _enter_chase() -> void:
	var changed: bool = current_state != State.CHASE
	current_state = State.CHASE
	_reset_attack_visuals()
	state_indicator.color = Color(0.98, 0.36, 0.28, 1.0)
	if is_instance_valid(_target):
		navigation_agent.target_position = _target.global_position
	_path_refresh_timer = path_refresh_interval
	if changed:
		print("[ForestStalker] State -> CHASE")


func _enter_telegraph() -> void:
	current_state = State.TELEGRAPH
	_state_timer = telegraph_duration
	if is_instance_valid(_target):
		_aim_attack_toward(_target.global_position)
	lunge_hitbox_shape.disabled = true
	claw_slash.visible = false
	telegraph_glint.visible = true
	if _hit_flash_timer <= 0.0:
		body_visual.color = TELEGRAPH_BODY_COLOR
	state_indicator.color = Color(1.0, 0.86, 0.28, 1.0)
	_apply_coil_visual()
	EventBus.enemy_telegraph_started.emit(self, &"two_hit_lunge", telegraph_duration)
	print("[ForestStalker] State -> TELEGRAPH (2-hit lunge)")


func _enter_lunge(hit_number: int) -> void:
	visuals.position = Vector2.ZERO
	telegraph_glint.visible = false
	telegraph_glint.scale = Vector2.ONE
	if _hit_flash_timer <= 0.0:
		body_visual.color = _body_base_color
	lunge_pivot.rotation = attack_direction.angle()
	attack_pivot.rotation = attack_direction.angle()
	claw_slash.visible = true

	if hit_number == 1:
		current_state = State.LUNGE_1
		_state_timer = lunge_1_duration
		lunge_hitbox.configure_attack(lunge_1_damage, lunge_1_knockback, attack_direction, self)
		velocity = attack_direction * lunge_1_speed
	else:
		current_state = State.LUNGE_2
		_state_timer = lunge_2_duration
		lunge_hitbox.configure_attack(lunge_2_damage, lunge_2_knockback, attack_direction, self)
		velocity = attack_direction * lunge_2_speed

	lunge_hitbox_shape.disabled = false


func _enter_between_lunges() -> void:
	current_state = State.BETWEEN_LUNGES
	_state_timer = between_lunges_duration
	if is_instance_valid(_target):
		_aim_attack_toward(_target.global_position)
	telegraph_glint.visible = true
	if _hit_flash_timer <= 0.0:
		body_visual.color = TELEGRAPH_BODY_COLOR
	_apply_coil_visual()


func _enter_recover() -> void:
	current_state = State.RECOVER
	_state_timer = recover_duration
	_reset_attack_visuals()
	state_indicator.color = Color(0.45, 0.72, 0.82, 0.85)
	print("[ForestStalker] State -> RECOVER")


func _end_active_lunge() -> void:
	lunge_hitbox_shape.disabled = true
	claw_slash.visible = false


func _reset_attack_visuals() -> void:
	visuals.position = Vector2.ZERO
	if _hit_flash_timer <= 0.0:
		body_visual.color = _body_base_color
	claw_slash.visible = false
	telegraph_glint.visible = false
	telegraph_glint.scale = Vector2.ONE
	lunge_hitbox_shape.disabled = true


func _apply_coil_visual() -> void:
	visuals.position = -attack_direction * windup_pullback_pixels
	var pulse: float = 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.03)
	telegraph_glint.scale = Vector2(pulse, pulse)


func _aim_attack_toward(target_pos: Vector2) -> void:
	var dir: Vector2 = target_pos - global_position
	if dir.length_squared() < 0.001:
		return
	attack_direction = dir.normalized()
	_update_facing(attack_direction)


func _has_clear_line_of_sight(target_pos: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target_pos, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _update_facing(direction: Vector2) -> void:
	if direction.length_squared() < 0.001:
		return
	facing_direction = direction.normalized()
	facing_pivot.rotation = facing_direction.angle()


func _find_nearest_player() -> Node2D:
	var nearest: Node2D = null
	var nearest_dist_sq: float = INF
	for candidate in get_tree().get_nodes_in_group(target_group):
		if not (candidate is Node2D):
			continue
		var dist_sq: float = global_position.distance_squared_to(candidate.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = candidate
	return nearest


func is_broken() -> bool:
	return current_state == State.BROKEN


func is_marked() -> bool:
	return _mark_timer > 0.0


func apply_mark(duration: float = 5.0) -> void:
	if _is_dead or duration <= 0.0:
		return
	_mark_timer = maxf(_mark_timer, duration)
	mark_applied_count += 1
	mark_indicator.visible = true
	print("[ForestStalker] MARKED! (%.1fs, +35%% next ability damage)" % _mark_timer)


func consume_mark_multiplier() -> float:
	if _is_dead or not is_marked():
		return 1.0
	_mark_timer = 0.0
	mark_consumed_count += 1
	mark_indicator.visible = false
	mark_indicator.scale = Vector2.ONE
	print("[ForestStalker] MARK CONSUMED! (%.2fx ability damage)" % mark_damage_multiplier)
	return mark_damage_multiplier


func _finish_recovery_to_chase_or_idle() -> void:
	_attack_cooldown_timer = post_attack_cooldown
	if is_instance_valid(_target) and global_position.distance_to(_target.global_position) <= disengage_radius:
		_enter_chase()
	else:
		_target = null
		_enter_idle()


func _on_hurtbox_damaged(amount: int, knockback: Vector2, _hit_position: Vector2, attacker: Node) -> void:
	if _is_dead or amount <= 0:
		return

	hit_count += 1
	var final_damage: int = int(round(float(amount) * broken_damage_multiplier)) if is_broken() else amount
	current_health = maxi(0, current_health - final_damage)
	velocity = knockback
	if is_broken():
		print("[ForestStalker] Took %d damage [BROKEN!] (HP: %d/%d)" % [final_damage, current_health, max_health])
	else:
		print("[ForestStalker] Took %d damage (HP: %d/%d)" % [final_damage, current_health, max_health])
	_update_health_bar()

	if current_health <= 0:
		_die()
		return

	_trigger_hit_flash()
	if current_state == State.IDLE and attacker is Node2D:
		_target = attacker as Node2D
		_enter_chase()


func apply_break_damage(amount: float) -> void:
	if _is_dead or is_broken() or amount <= 0.0:
		return
	current_break = clampf(current_break + amount, 0.0, max_break)
	_break_decay_delay_timer = break_decay_delay
	_update_break_bar()
	if current_break >= max_break:
		_enter_broken()


func _enter_broken() -> void:
	current_state = State.BROKEN
	_state_timer = broken_duration
	break_count += 1
	current_break = max_break
	visuals.position = Vector2.ZERO
	claw_slash.visible = false
	telegraph_glint.visible = false
	telegraph_glint.scale = Vector2.ONE
	# Defer disabling the lunge hitbox because Break triggers synchronously inside area_entered.
	lunge_hitbox_shape.set_deferred("disabled", true)
	if _hit_flash_timer <= 0.0:
		body_visual.color = BROKEN_BODY_COLOR
	state_indicator.color = Color(1.0, 0.72, 0.22, 1.0)
	break_bar_fill.color = BROKEN_BAR_COLOR
	break_bar_fill.scale.x = 1.0
	print("[ForestStalker] BROKEN! (%.2fs stun, %.2fx damage taken)" % [broken_duration, broken_damage_multiplier])
	EventBus.enemy_broken.emit(self, global_position, broken_duration)


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	_mark_timer = 0.0
	mark_indicator.visible = false
	visuals.visible = false
	velocity = Vector2.ZERO
	# Defer collision/area shutdown because _die() runs synchronously inside area_entered.
	lunge_hitbox_shape.set_deferred("disabled", true)
	hurtbox_shape.set_deferred("disabled", true)
	body_collision_shape.set_deferred("disabled", true)
	lunge_hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	print("[ForestStalker] Defeated!")
	EventBus.enemy_died.emit(self, global_position)
	queue_free()


func apply_parry_stagger(push_direction: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or is_broken():
		return
	current_state = State.STAGGERED
	_state_timer = parry_stagger_duration
	visuals.position = Vector2.ZERO
	claw_slash.visible = false
	telegraph_glint.visible = false
	telegraph_glint.scale = Vector2.ONE
	# Defer disabling the lunge hitbox because parry callbacks fire synchronously inside area_entered.
	lunge_hitbox_shape.set_deferred("disabled", true)
	if _hit_flash_timer <= 0.0:
		body_visual.color = STAGGERED_BODY_COLOR
	state_indicator.color = Color(1.0, 0.94, 0.35, 1.0)
	var recoil_dir: Vector2 = push_direction.normalized() if push_direction.length_squared() > 0.001 else -attack_direction
	velocity = recoil_dir * parry_recoil_speed
	print("[ForestStalker] State -> STAGGERED (%.2fs punish window)" % parry_stagger_duration)


func _trigger_hit_flash() -> void:
	body_visual.color = hit_flash_color
	mantle_visual.color = hit_flash_color
	_hit_flash_timer = hit_flash_duration


func _restore_state_body_color() -> void:
	if current_state == State.TELEGRAPH or current_state == State.BETWEEN_LUNGES:
		body_visual.color = TELEGRAPH_BODY_COLOR
	elif current_state == State.STAGGERED:
		body_visual.color = STAGGERED_BODY_COLOR
	elif current_state == State.BROKEN:
		body_visual.color = BROKEN_BODY_COLOR
	else:
		body_visual.color = _body_base_color


func _update_health_bar() -> void:
	var ratio: float = clampf(float(current_health) / float(max_health), 0.0, 1.0)
	health_bar_fill.scale.x = ratio


func _update_break_bar() -> void:
	var ratio: float = clampf(current_break / maxf(1.0, max_break), 0.0, 1.0)
	break_bar_fill.scale.x = ratio
