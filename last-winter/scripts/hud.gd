extends CanvasLayer
## On-screen UI. A CanvasLayer is drawn on top of the game and ignores the
## camera, so the health bar stays in the corner while the world scrolls.
## The HUD only displays things; it learns about changes through signals.

@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var game_over_label: Label = $GameOverLabel


## Connected to the Player's "health_changed" signal (in main.tscn).
func _on_player_health_changed(health: int, max_health: int) -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	health_label.text = "%d / %d" % [health, max_health]


func show_game_over() -> void:
	game_over_label.visible = true
