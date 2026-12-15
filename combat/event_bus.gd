extends Node
## Central signal relay for decoupled gameplay and combat feedback (Stage 3-7 signals).

signal sword_swung(combo_step: int, direction: Vector2)
signal hit_landed(target: Node, damage: int, hit_position: Vector2, is_finisher: bool)
signal enemy_telegraph_started(enemy: Node, attack_id: StringName, duration: float)
signal enemy_died(enemy: Node, death_position: Vector2)
signal enemy_broken(enemy: Node, break_position: Vector2, duration: float)
signal dodge_counter_triggered(attacker: Node, dodge_position: Vector2)
signal perfect_parry_triggered(attacker: Node, parry_position: Vector2)
signal flow_window_changed(active: bool, source: StringName, duration: float)
signal player_health_changed(player: Node, current_hp: int, max_hp: int)
signal player_spirit_changed(player: Node, current_spirit: float, max_spirit: float)
signal ability_used(player: Node, slot_index: int, ability_id: StringName, cooldown: float)
signal ability_cooldowns_reset(player: Node)
signal weapon_equipped(player: Node, weapon_data: Resource)
