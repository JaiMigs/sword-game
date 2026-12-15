class_name WeaponData
extends Resource
## Data-driven definition for a sword archetype or unique blade.

@export var weapon_id: StringName = &"iron_longsword"
@export var display_name: String = "Iron Longsword"
@export var archetype: StringName = &"balanced_sword"
@export var combo_steps: Array[WeaponAttackStep] = []
@export var combo_chain_cooldown: float = 0.04
@export var combo_finisher_cooldown: float = 0.18
@export var combo_reset_timeout: float = 0.65
@export var attack_move_speed_multiplier: float = 0.45
@export var flow_counter_spirit_gain: float = 12.0
@export var cancel_lockout_duration: float = 0.0
@export var hitbox_radius: float = 11.0
@export var hitbox_height: float = 46.0
@export var hitbox_offset_x: float = 21.0
@export var blade_scale: Vector2 = Vector2(1.0, 1.0)
@export var blade_color: Color = Color(0.95, 0.97, 1.0, 1.0)
@export var slash_arc_scale: Vector2 = Vector2(1.0, 1.0)
@export var slash_arc_color: Color = Color(0.82, 0.95, 1.0, 0.92)
@export var hud_accent_color: Color = Color(0.45, 0.92, 1.0, 1.0)


func get_step_count() -> int:
	return combo_steps.size()


func get_step(index: int) -> WeaponAttackStep:
	if index < 0 or index >= combo_steps.size():
		return null
	return combo_steps[index]


func has_animation(anim_name: StringName) -> bool:
	for step in combo_steps:
		if step != null and step.anim_name == anim_name:
			return true
	return false
