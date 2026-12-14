class_name Hitbox
extends Area2D
## Active attack area that damages overlapping Hurtboxes at most once per swing.

signal hit_landed(hurtbox: Hurtbox, damage: int, hit_position: Vector2)

@export var damage: int = 15
@export var knockback_strength: float = 160.0

var knockback_direction: Vector2 = Vector2.RIGHT
var attacker: Node = null
var _hit_hurtboxes: Array[Hurtbox] = []


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func reset_hits() -> void:
	_hit_hurtboxes.clear()


func configure_attack(new_damage: int, new_knockback_strength: float, direction: Vector2, source: Node = null) -> void:
	damage = new_damage
	knockback_strength = new_knockback_strength
	knockback_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	attacker = source
	reset_hits()


func _on_area_entered(area: Area2D) -> void:
	if not (area is Hurtbox):
		return

	var hurtbox := area as Hurtbox
	# Prevent a single swing from damaging the same Hurtbox multiple times across active frames.
	if hurtbox in _hit_hurtboxes:
		return

	_hit_hurtboxes.append(hurtbox)
	var knockback_vector: Vector2 = knockback_direction * knockback_strength
	hurtbox.receive_hit(damage, knockback_vector, hurtbox.global_position, attacker)
	hit_landed.emit(hurtbox, damage, hurtbox.global_position)
