extends Node
## Listens to EventBus combat signals to trigger resumable hitstop and impact sparks.

# Initial test range (40-70 ms) for feel testing; not a permanent balance lock.
@export var hitstop_normal_sec: float = 0.04
@export var hitstop_finisher_sec: float = 0.07
@export var hitstop_dodge_counter_sec: float = 0.045
@export var hitstop_parry_sec: float = 0.075
@export var hitstop_break_sec: float = 0.085
@export var hitstop_time_scale: float = 0.05
@export var hit_sparks_scene: PackedScene = preload("res://combat/feedback/hit_sparks.tscn")

var is_hitstop_active: bool = false
var _hitstop_end_usec: int = 0
var _saved_time_scale: float = 1.0


func _ready() -> void:
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.dodge_counter_triggered.connect(_on_dodge_counter_triggered)
	EventBus.perfect_parry_triggered.connect(_on_perfect_parry_triggered)
	EventBus.enemy_broken.connect(_on_enemy_broken)
	EventBus.ability_used.connect(_on_ability_used)


func _process(_delta: float) -> void:
	# Track real wall-clock microseconds so hitstop always resumes regardless of Engine.time_scale.
	if is_hitstop_active and Time.get_ticks_usec() >= _hitstop_end_usec:
		_end_hitstop()


func _exit_tree() -> void:
	# Guarantee normal time scale is restored if the arena unloads mid-hitstop.
	if is_hitstop_active:
		_end_hitstop()


func trigger_hitstop(duration_sec: float) -> void:
	var clamped_sec: float = clampf(duration_sec, 0.0, 0.2)
	if clamped_sec <= 0.0:
		return

	var new_end_usec: int = Time.get_ticks_usec() + int(round(clamped_sec * 1_000_000.0))
	if not is_hitstop_active:
		_saved_time_scale = Engine.time_scale if Engine.time_scale > 0.0 else 1.0
		is_hitstop_active = true
		Engine.time_scale = clampf(hitstop_time_scale, 0.01, 1.0)

	_hitstop_end_usec = maxi(_hitstop_end_usec, new_end_usec)


func _end_hitstop() -> void:
	if not is_hitstop_active:
		return
	is_hitstop_active = false
	_hitstop_end_usec = 0
	Engine.time_scale = _saved_time_scale if _saved_time_scale > 0.0 else 1.0


func _on_hit_landed(_target: Node, _damage: int, hit_position: Vector2, is_finisher: bool) -> void:
	trigger_hitstop(hitstop_finisher_sec if is_finisher else hitstop_normal_sec)
	_spawn_hit_sparks(hit_position, is_finisher)


func _on_enemy_died(_enemy: Node, death_position: Vector2) -> void:
	trigger_hitstop(hitstop_finisher_sec)
	_spawn_defeat_burst(death_position)


func _on_dodge_counter_triggered(_attacker: Node, dodge_position: Vector2) -> void:
	trigger_hitstop(hitstop_dodge_counter_sec)
	_spawn_dodge_counter_burst(dodge_position)


func _on_perfect_parry_triggered(_attacker: Node, parry_position: Vector2) -> void:
	trigger_hitstop(hitstop_parry_sec)
	_spawn_parry_clash_burst(parry_position)


func _on_enemy_broken(_enemy: Node, break_position: Vector2, _duration: float) -> void:
	trigger_hitstop(hitstop_break_sec)
	_spawn_burst(break_position, &"play_break_shatter_burst")


func _on_ability_used(player: Node, _slot_index: int, ability_id: StringName, _cooldown: float) -> void:
	if ability_id == &"shadow_dash" and player is Node2D:
		_spawn_burst((player as Node2D).global_position, &"play_shadow_dash_burst")


func _spawn_hit_sparks(hit_position: Vector2, is_finisher: bool) -> void:
	if hit_sparks_scene == null:
		return
	var host: Node = get_parent()
	if host == null:
		return
	var sparks := hit_sparks_scene.instantiate() as Node2D
	if sparks == null:
		return
	host.add_child(sparks)
	sparks.global_position = hit_position
	sparks.call("play_burst", is_finisher)


func _spawn_defeat_burst(death_position: Vector2) -> void:
	_spawn_burst(death_position, &"play_defeat_burst")


func _spawn_dodge_counter_burst(dodge_position: Vector2) -> void:
	_spawn_burst(dodge_position, &"play_dodge_counter_burst")


func _spawn_parry_clash_burst(parry_position: Vector2) -> void:
	_spawn_burst(parry_position, &"play_parry_clash_burst")


func _spawn_burst(spawn_position: Vector2, method_name: StringName) -> void:
	if hit_sparks_scene == null:
		return
	var host: Node = get_parent()
	if host == null:
		return
	var sparks := hit_sparks_scene.instantiate() as Node2D
	if sparks == null:
		return
	host.add_child(sparks)
	sparks.global_position = spawn_position
	sparks.call(method_name)
