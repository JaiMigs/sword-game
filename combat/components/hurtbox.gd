class_name Hurtbox
extends Area2D
## Passive damage receiver that notifies its owner when an attack Hitbox overlaps it.

signal damaged(amount: int, knockback: Vector2, hit_position: Vector2, attacker: Node)


func _ready() -> void:
	# Hurtboxes are detected passively by Hitboxes; they do not need to scan other areas.
	monitoring = false
	monitorable = true


func receive_hit(amount: int, knockback: Vector2, hit_position: Vector2, attacker: Node = null) -> void:
	damaged.emit(amount, knockback, hit_position, attacker)
