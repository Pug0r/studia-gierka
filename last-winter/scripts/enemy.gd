class_name Enemy
extends CharacterBody2D
## A hot thing (for now: always a cocoa mug) that walks straight at the snowman.
## class_name makes "Enemy" a type usable in other scripts (var e: Enemy).
## Touching the snowman melts him: the player's Hurtbox reads contact_damage.
## Hit by the snowman's attack: take_damage(). At 0 health it disappears.
##
## Every enemy uses this scene and script for now. A different enemy later can be
## an inherited scene (other sprite and numbers), or extend this script and
## override _physics_process() for a different way of moving.

## Walking speed in px/s (the snowman walks at 110, so he can outrun them).
@export var speed: float = 60.0
@export var max_health: int = 20
## How much health the snowman loses when this enemy touches him.
@export var contact_damage: int = 5

## Who to walk towards. main.gd sets this when it spawns the enemy.
var target: Node2D
var health: int

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	health = max_health


func _physics_process(_delta: float) -> void:
	if target == null:
		return
	# direction_to() = the normalised vector from us to the target (length 1).
	velocity = global_position.direction_to(target.global_position) * speed
	# Enemies collide with walls and with each other (see the collision mask),
	# so they slide around hedges and push each other apart instead of stacking up.
	move_and_slide()


## Called by the snowman's attack (player.gd → _attack()).
func take_damage(amount: int) -> void:
	health -= amount
	_flash()
	if health <= 0:
		queue_free()  # removes the enemy from the game at the end of this frame


## A short white flash so you can see the hit landed.
func _flash() -> void:
	# A Tween animates a property over time. Colours above 1.0 make the sprite
	# brighter than its texture, then it fades back to normal (white = unchanged).
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15).from(Color(2.5, 2.5, 2.5))
