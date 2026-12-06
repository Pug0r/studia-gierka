extends Node2D
## The game scene: knows about the game's flow (playing → game over → restart).

var is_game_over: bool = false

@onready var hud: CanvasLayer = $HUD


## Connected to the Player's "died" signal (in main.tscn).
func _on_player_died() -> void:
	is_game_over = true
	hud.show_game_over()


## Called for input that no other node (e.g. UI) has used up.
func _unhandled_input(event: InputEvent) -> void:
	if is_game_over and event.is_action_pressed("restart"):
		# Throws the whole scene away and loads it fresh from main.tscn:
		# full health, starting position, everything reset.
		get_tree().reload_current_scene()
