extends Node2D
## The game scene: knows about the game's flow (playing → game over → restart)
## and spawns the enemies.

## Where enemies may appear: the arena floor inside the hedges (the hedge is 1 tile = 16 px
## on the sides and bottom, 2 tiles = 32 px at the top), minus a little margin.
const SPAWN_AREA := Rect2(32, 64, 1216, 624)

## The enemy scene to spawn. Set in the Inspector (Main → Enemy Scene → enemy.tscn).
@export var enemy_scene: PackedScene
## Enemies never appear closer to the snowman than this (px), so they can't pop up on top of him.
@export var min_spawn_distance: float = 150.0

var is_game_over: bool = false

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $World/Player
@onready var enemies: Node2D = $World/Enemies
@onready var spawn_timer: Timer = $SpawnTimer


## Connected to SpawnTimer's "timeout" signal: one new enemy every wait_time seconds (1 s).
func _on_spawn_timer_timeout() -> void:
	# instantiate() creates a new copy of the scene's node tree, like "new" for a class.
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.position = _random_spawn_position()
	enemy.target = player
	enemies.add_child(enemy)  # only now is it part of the game: it gets _ready() and starts moving
	# Physics interpolation would otherwise draw it sliding in from (0, 0) on its first frame.
	enemy.reset_physics_interpolation()


## A random point in SPAWN_AREA that is far enough from the snowman.
func _random_spawn_position() -> Vector2:
	var position_candidate: Vector2 = _random_point_in_spawn_area()
	while position_candidate.distance_to(player.global_position) < min_spawn_distance:
		position_candidate = _random_point_in_spawn_area()  # too close: try another one
	return position_candidate


func _random_point_in_spawn_area() -> Vector2:
	return Vector2(
		randf_range(SPAWN_AREA.position.x, SPAWN_AREA.end.x),
		randf_range(SPAWN_AREA.position.y, SPAWN_AREA.end.y)
	)


## Connected to the Player's "died" signal (in main.tscn).
func _on_player_died() -> void:
	is_game_over = true
	spawn_timer.stop()
	hud.show_game_over()


## Called for input that no other node (e.g. UI) has used up.
func _unhandled_input(event: InputEvent) -> void:
	if is_game_over and event.is_action_pressed("restart"):
		# Throws the whole scene away and loads it fresh from main.tscn:
		# full health, starting position, no enemies, everything reset.
		get_tree().reload_current_scene()
