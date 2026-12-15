class_name WeaponAttackStep
extends Resource
## Defines one swing step in a weapon's directional combo chain.

@export var anim_name: StringName = &"sword_swing_1"
@export var damage: int = 15
@export var knockback: float = 150.0
@export var break_damage: float = 12.0
@export var spirit_gain: float = 6.0
@export var is_finisher: bool = false
