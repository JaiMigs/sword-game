extends Node2D
## Delayed Flow-empowered phantom slash spawned along Shadow Dash's path.

enum Phase { TELEGRAPH, ACTIVE, FADE }

@export var delay_duration: float = 0.28
@export var active_duration: float = 0.10
@export var fade_duration: float = 0.14
@export var slash_damage: int = 14
@export var slash_knockback: float = 150.0
@export var slash_break_damage: float = 12.0

var slash_direction: Vector2 = Vector2.RIGHT
var corridor_length: float = 96.0
var source_player: Node = null
var phase: Phase = Phase.TELEGRAPH
var hit_count: int = 0
var _phase_timer: float = 0.28

@onready var visuals: Node2D = $Visuals
@onready var phantom_silhouette: Polygon2D = $Visuals/PhantomSilhouette
@onready var corridor_telegraph: Polygon2D = $Visuals/CorridorTelegraph
@onready var slash_wave: Polygon2D = $Visuals/SlashWave
@onready var echo_hitbox: Hitbox = $EchoHitbox
@onready var echo_hitbox_shape: CollisionShape2D = $EchoHitbox/CollisionShape2D


func _ready() -> void:
	if not is_in_group("shadow_echoes"):
		add_to_group("shadow_echoes")
	echo_hitbox.is_ability_attack = true
	echo_hitbox_shape.disabled = true
	echo_hitbox.hit_landed.connect(_on_echo_hitbox_hit_landed)
	_apply_corridor_geometry()
	_phase_timer = delay_duration


func configure(
	direction: Vector2,
	length: float,
	owner_player: Node,
	new_damage: int,
	new_knockback: float,
	new_break_damage: float,
	new_delay: float = 0.28
) -> void:
	slash_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	corridor_length = clampf(length, 28.0, 96.0)
	source_player = owner_player
	slash_damage = new_damage
	slash_knockback = new_knockback
	slash_break_damage = maxf(0.0, new_break_damage)
	delay_duration = maxf(0.05, new_delay)
	rotation = slash_direction.angle()
	_phase_timer = delay_duration
	if is_node_ready():
		_apply_corridor_geometry()


func _physics_process(delta: float) -> void:
	_phase_timer -= delta
	match phase:
		Phase.TELEGRAPH:
			var pulse: float = 1.0 + 0.10 * sin(Time.get_ticks_msec() * 0.03)
			phantom_silhouette.scale = Vector2(pulse, pulse)
			corridor_telegraph.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.04)
			if _phase_timer <= 0.0:
				_enter_active()
		Phase.ACTIVE:
			if _phase_timer <= 0.0:
				_enter_fade()
		Phase.FADE:
			visuals.modulate.a = clampf(_phase_timer / maxf(0.01, fade_duration), 0.0, 1.0)
			if _phase_timer <= 0.0:
				queue_free()


func _apply_corridor_geometry() -> void:
	var visual_scale_x: float = corridor_length / 96.0
	corridor_telegraph.scale.x = visual_scale_x
	slash_wave.scale.x = visual_scale_x
	var shape := RectangleShape2D.new()
	shape.size = Vector2(corridor_length, 40.0)
	echo_hitbox_shape.shape = shape
	echo_hitbox_shape.position = Vector2(corridor_length * 0.5 + 4.0, 0.0)


func _enter_active() -> void:
	phase = Phase.ACTIVE
	_phase_timer = active_duration
	phantom_silhouette.scale = Vector2.ONE
	corridor_telegraph.visible = false
	slash_wave.visible = true
	echo_hitbox.configure_attack(slash_damage, slash_knockback, slash_direction, source_player, slash_break_damage)
	echo_hitbox_shape.disabled = false


func _enter_fade() -> void:
	phase = Phase.FADE
	_phase_timer = fade_duration
	echo_hitbox_shape.disabled = true


func _on_echo_hitbox_hit_landed(hurtbox: Hurtbox, damage: int, hit_position: Vector2) -> void:
	hit_count += 1
	var target: Node = hurtbox.get_parent()
	EventBus.hit_landed.emit(target, damage, hit_position, true)
	print("[ShadowEcho] Slashed %s for %d dmg (hits=%d)" % [target.name if is_instance_valid(target) else "target", damage, hit_count])
