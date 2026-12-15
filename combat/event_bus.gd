extends Node
## Central signal relay for decoupled gameplay and combat feedback (Stage 3-5 signals).

signal sword_swung(combo_step: int, direction: Vector2)
signal hit_landed(target: Node, damage: int, hit_position: Vector2, is_finisher: bool)
signal enemy_telegraph_started(enemy: Node, attack_id: StringName, duration: float)
signal enemy_died(enemy: Node, death_position: Vector2)
signal dodge_counter_triggered(attacker: Node, dodge_position: Vector2)
signal perfect_parry_triggered(attacker: Node, parry_position: Vector2)
signal flow_window_changed(active: bool, source: StringName, duration: float)
