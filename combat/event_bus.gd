extends Node
## Central signal relay for decoupled gameplay and combat feedback (Stage 3 signals only).

signal sword_swung(combo_step: int, direction: Vector2)
signal hit_landed(target: Node, damage: int, hit_position: Vector2, is_finisher: bool)
