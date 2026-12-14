extends CharacterBody2D
## Stationary practice target for testing sword hitboxes, damage, and knockback recoil.

@export var max_health: int = 100
@export var knockback_friction: float = 900.0
@export var hit_flash_duration: float = 0.08
@export var hit_flash_color: Color = Color(1.0, 1.0, 1.0, 1.0)

var current_health: int = 100
var hit_count: int = 0
var _post_base_color: Color = Color.WHITE
var _target_mark_base_color: Color = Color.WHITE
var _hit_flash_timer: float = 0.0

@onready var hurtbox: Hurtbox = $Hurtbox
@onready var post_visual: Polygon2D = $Visuals/Post
@onready var target_mark_visual: Polygon2D = $Visuals/TargetMark
@onready var health_bar_fill: Polygon2D = $Visuals/HealthBar/BarFill


func _ready() -> void:
	current_health = max_health
	_post_base_color = post_visual.color
	_target_mark_base_color = target_mark_visual.color
	_update_health_bar()
	hurtbox.damaged.connect(_on_hurtbox_damaged)


func _process(delta: float) -> void:
	if _hit_flash_timer <= 0.0:
		return
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _hit_flash_timer <= 0.0:
		post_visual.color = _post_base_color
		target_mark_visual.color = _target_mark_base_color


func _physics_process(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, knockback_friction * delta)
	move_and_slide()


func _on_hurtbox_damaged(amount: int, knockback: Vector2, _hit_position: Vector2, _attacker: Node) -> void:
	hit_count += 1
	current_health = maxi(0, current_health - amount)
	velocity = knockback
	_trigger_hit_flash()
	print("[TrainingDummy] Took %d damage (HP: %d/%d)" % [amount, current_health, max_health])

	if current_health <= 0:
		print("[TrainingDummy] Defeated! Resetting HP to %d/%d." % [max_health, max_health])
		current_health = max_health

	_update_health_bar()


func _trigger_hit_flash() -> void:
	post_visual.color = hit_flash_color
	target_mark_visual.color = hit_flash_color
	_hit_flash_timer = hit_flash_duration


func _update_health_bar() -> void:
	var ratio: float = clampf(float(current_health) / float(max_health), 0.0, 1.0)
	health_bar_fill.scale.x = ratio
