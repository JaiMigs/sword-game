extends Camera2D
## Smoothly follows the first player in the target group without hardcoded node paths.

@export var target_group: StringName = &"players"

var _target: Node2D = null


func _ready() -> void:
	_acquire_target()
	if _target != null:
		# Snap directly to the player on frame 1 so the camera does not swoop in from (0, 0).
		global_position = _target.global_position
		reset_smoothing()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_target):
		_acquire_target()
		if _target == null:
			return
	global_position = _target.global_position


func _acquire_target() -> void:
	var found: Node = get_tree().get_first_node_in_group(target_group)
	if found is Node2D:
		_target = found
	else:
		_target = null
