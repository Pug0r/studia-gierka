extends CharacterBody2D
## The snowman: the character the player controls.

## Walking speed in pixels per second. @export makes it show up in the
## Inspector, so it can be tuned there without touching the code.
@export var speed: float = 110.0

## @onready: filled in right before _ready(), once the child nodes exist.
## $Sprite is shorthand for get_node("Sprite").
@onready var sprite: Sprite2D = $Sprite


## Runs at a fixed rate (60 times per second by default), in step with the
## physics engine. Anything that moves a physics body belongs here.
func _physics_process(_delta: float) -> void:
	# Combines the four input actions (Project Settings → Input Map) into one
	# direction vector. Diagonals are normalised, so they aren't faster.
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# velocity is a built-in CharacterBody2D property, in pixels per SECOND.
	# move_and_slide() multiplies it by delta itself, moves the body and,
	# if we hit something, slides along it instead of stopping dead.
	velocity = direction * speed
	move_and_slide()

	# The sprite faces right (the carrot points right). Mirror it when walking
	# left; when moving only up or down, keep the last direction.
	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0.0
