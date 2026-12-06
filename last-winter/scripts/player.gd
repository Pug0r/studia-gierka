extends CharacterBody2D
## The snowman: the character the player controls. He slowly melts:
## every time MeltTimer fires he loses 1 health and shrinks by 1%.
## Enemies touching his Hurtbox melt him faster.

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
## How far from the snowman (in px) the basic attack can land.
## Must match the radius of art/ui/attack_range.png (the ring).
@export var attack_range: float = 48.0
## Damage of one basic attack.
@export var attack_damage: int = 10

var health: int

## @onready: filled in right before _ready(), once the child nodes exist.
## $Sprite is shorthand for get_node("Sprite").
@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var melt_timer: Timer = $MeltTimer
@onready var attack_area: Area2D = $AttackArea
@onready var frost_burst: CPUParticles2D = $AttackArea/FrostBurst
@onready var attack_cooldown: Timer = $AttackCooldown
@onready var attack_range_ring: Sprite2D = $AttackRange
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var invulnerability_timer: Timer = $InvulnerabilityTimer
## Where the circles sit at full size; we scale these offsets with the snowman.
@onready var collision_base_position: Vector2 = collision.position
@onready var hurtbox_base_position: Vector2 = hurtbox_shape.position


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

	_aim_attack_area()
	_check_enemy_contact()


## Keeps the AttackArea (and its reticle) under the mouse, but never further
## than attack_range from the snowman: outside the ring it stays on the ring's
## edge, in the mouse's direction.
func _aim_attack_area() -> void:
	# The mouse position in WORLD coordinates (the camera is taken into account).
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	# limit_length() shortens a vector to at most this length, keeping its direction.
	attack_area.position = to_mouse.limit_length(attack_range)


## Called for input events nobody else used (e.g. not a click on a UI button).
func _unhandled_input(event: InputEvent) -> void:
	# is_action_pressed: true only on the press itself, not while the button is held.
	if event.is_action_pressed("attack") and attack_cooldown.is_stopped():
		_attack()


func _attack() -> void:
	attack_cooldown.start()  # one-shot timer: no new attack until it runs out
	frost_burst.restart()    # play the one-shot particle burst again from the start
	# The Area2D already knows which bodies overlap it: only bodies on the
	# layers in its mask ("enemies"), so walls and the player are ignored.
	for body in attack_area.get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(attack_damage)


## Each touch by an enemy costs that enemy's contact_damage. After a hit the snowman
## is invulnerable for a moment (InvulnerabilityTimer, 0.6 s): an enemy that keeps
## touching him hits again every 0.6 s, not 60 times per second.
func _check_enemy_contact() -> void:
	if not invulnerability_timer.is_stopped():
		return
	# The Hurtbox's mask is "enemies", so this list contains only enemies.
	var touching: Array[Node2D] = hurtbox.get_overlapping_bodies()
	if touching.is_empty():
		return
	invulnerability_timer.start()
	# Several enemies may touch at once; one hit per invulnerability window.
	var enemy: Enemy = touching[0]
	_lose_health(enemy.contact_damage)
	_flash_hurt()


## Connected to MeltTimer's "timeout" signal (see the Node tab → Signals in the editor).
## The timer fires every wait_time seconds (10 s) while the game runs.
func _on_melt_timer_timeout() -> void:
	_lose_health(1)


## The one place where health goes down: melting and enemy touches both end up here.
func _lose_health(amount: int) -> void:
	health = maxi(health - amount, 0)  # never below 0, so the bar shows 0 / 100 at the end
	_update_size()
	health_changed.emit(health, max_health)
	if health == 0:
		_die()


## Tint the snowman red, fading back to normal over the invulnerability time.
func _flash_hurt() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, invulnerability_timer.wait_time).from(Color(1.0, 0.35, 0.35))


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
	# The hurtbox shrinks with him too: a small snowman is harder to touch.
	hurtbox_shape.scale = Vector2(size, size)
	hurtbox_shape.position = hurtbox_base_position * size


func _die() -> void:
	melt_timer.stop()
	set_physics_process(false)  # no more _physics_process calls = no more movement or contact damage
	set_process_unhandled_input(false)  # and no more attacking
	attack_area.visible = false      # hide the reticle
	attack_range_ring.visible = false
	died.emit()
