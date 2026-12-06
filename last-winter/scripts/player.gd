extends CharacterBody2D
## The snowman: the character the player controls. He slowly melts:
## every time MeltTimer fires he loses 1 health and shrinks by 1%.

## Signals are Godot's events: the player announces that something happened,
## and whoever is connected (the HUD, the main scene) reacts. The player
## doesn't need to know who is listening.
signal health_changed(health: int, max_health: int)
signal died

## Walking speed in pixels per second. @export makes it show up in the
## Inspector, so it can be tuned there without touching the code.
@export var speed: float = 110.0
## Health at the start. 1 health = 1% of the snowman's size.
@export var max_health: int = 100
## The snowman never gets smaller than this (0.1 = 10% of full size).
@export var min_scale: float = 0.1

var health: int

## @onready: filled in right before _ready(), once the child nodes exist.
## $Sprite is shorthand for get_node("Sprite").
@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var melt_timer: Timer = $MeltTimer
## Where the collision circle sits at full size; we scale this offset with the snowman.
@onready var collision_base_position: Vector2 = collision.position


## Called once, when the node enters the scene tree and its children are ready.
func _ready() -> void:
	health = max_health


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


## Connected to MeltTimer's "timeout" signal (see the Node tab → Signals in the editor).
## The timer fires every wait_time seconds (10 s) while the game runs.
func _on_melt_timer_timeout() -> void:
	health -= 1
	_update_size()
	health_changed.emit(health, max_health)
	if health <= 0:
		_die()


## Size follows health: 100 health = 100% size, 50 = 50%, never below min_scale.
func _update_size() -> void:
	var size: float = maxf(min_scale, float(health) / max_health)
	# We scale the sprite and the collision shape, NOT the Player node itself:
	# Godot's physics doesn't support scaling physics bodies.
	sprite.scale = Vector2(size, size)
	collision.scale = Vector2(size, size)
	# The origin is at the feet, so the circle has to move down with the shrinking body
	# (otherwise a tiny snowman would have its collision floating above its feet).
	collision.position = collision_base_position * size


func _die() -> void:
	melt_timer.stop()
	set_physics_process(false)  # no more _physics_process calls = no more movement
	died.emit()
