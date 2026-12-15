extends Node2D
## Coordinates TestArena practice helpers such as optional ForestStalker respawning.

@export var respawn_forest_stalker_enabled: bool = true
@export var forest_stalker_respawn_delay: float = 3.0
@export var forest_stalker_spawn_position: Vector2 = Vector2(312.0, -96.0)
@export var forest_stalker_scene: PackedScene = preload("res://entities/enemies/forest_stalker.tscn")

var _respawn_pending: bool = false


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(enemy: Node, _death_position: Vector2) -> void:
	if not respawn_forest_stalker_enabled or _respawn_pending or forest_stalker_scene == null:
		return
	if not is_instance_valid(enemy) or not enemy.is_in_group("enemies"):
		return

	_respawn_pending = true
	print("[TestArena] ForestStalker defeated — respawning in %.1fs..." % forest_stalker_respawn_delay)
	get_tree().create_timer(forest_stalker_respawn_delay, false).timeout.connect(_spawn_forest_stalker)


func _spawn_forest_stalker() -> void:
	_respawn_pending = false
	if not is_inside_tree() or not respawn_forest_stalker_enabled or forest_stalker_scene == null:
		return

	var enemy := forest_stalker_scene.instantiate() as Node2D
	if enemy == null:
		return
	add_child(enemy)
	enemy.global_position = forest_stalker_spawn_position
	print("[TestArena] Respawned ForestStalker at (%.1f, %.1f)." % [forest_stalker_spawn_position.x, forest_stalker_spawn_position.y])
