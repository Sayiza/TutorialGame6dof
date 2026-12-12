class_name Ship
extends CharacterBody3D
## The 6DoF ship from tutorial 02, now with a gun.
##
## New in this tutorial: the "Weapons" group below and _shoot(). The flight code is the same
## as in tutorial 02 (with the headlight and the bounce from its exercises built in).
##
## Left mouse = fire, F = headlight. Everything else as in tutorial 02.

@export_group("Movement")
## Acceleration from the thrusters, in m/s².
@export var thrust: float = 25.0
## Top speed in m/s (multiplied by boost_multiplier while boosting).
@export var max_speed: float = 18.0
## How quickly the ship slows down on its own. 0 = real space physics: you drift forever.
@export var linear_damping: float = 1.5
@export var boost_multiplier: float = 2.0
## How much speed is kept when bouncing off a wall. 0 = stop dead, 1 = perfect bounce.
@export var bounciness: float = 0.5

@export_group("Rotation")
## Radians of rotation per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.0025
## Turn rate (radians per second) for the keyboard: arrows and Q/E.
@export var turn_speed: float = 2.0
## How quickly keyboard turning reaches full speed and stops again. Higher = snappier.
@export var turn_response: float = 8.0

@export_group("Weapons")
## The bullet SCENE (bullet.tscn), not a bullet node. A PackedScene is a blueprint:
## instantiate() builds a fresh copy of it, as often as we like. Think "class", not "object".
@export var bullet_scene: PackedScene
## Where new bullets are added to the tree. NOT the ship itself: children move with their
## parent, so bullets added to the ship would follow every turn of the ship.
@export var bullet_parent: Node3D
## Seconds between two shots while the fire button is held.
@export var fire_interval: float = 0.12
## Bullet speed in m/s, relative to the ship.
@export var bullet_speed: float = 40.0
## Bullets when full. The ship starts full, and a pickup fills it up again.
@export var max_ammo: int = 30

@export_group("HUD")
@export var speed_label: Label

var _mouse_delta := Vector2.ZERO  # mouse movement collected since the last physics step
var _turn_rate := Vector3.ZERO    # current keyboard turn rate: x = pitch, y = yaw, z = roll
var _fire_cooldown := 0.0         # seconds until the gun may fire again
var _muzzle_l_r := true           # true = next shot from Muzzle, false = from Muzzle2
var _ammo := 0                    # bullets left; filled in _ready()


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Not "var _ammo := max_ammo" up there: initializers run when the object is created,
	# BEFORE the values from the Inspector are applied. So it would always get the default 30,
	# even if you set max_ammo to 50 in main.tscn. In _ready() the exports are set.
	_ammo = max_ammo


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_delta += event.relative

	elif event.is_action_pressed("toggle_mouse"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	elif event.is_action_pressed("toggle_light"):
		$Headlight.visible = not $Headlight.visible

	elif event.is_action_pressed("quit"):
		get_tree().quit()


func _physics_process(delta: float) -> void:
	_rotate_ship(delta)
	_move_ship(delta)
	_shoot(delta)

	if speed_label:
		# %.1f = float with 1 decimal, %d = whole number (an int has no decimals to show).
		speed_label.text = "Speed: %.1f m/s   Ammo: %d / %d" % [velocity.length(), _ammo, max_ammo]


func _shoot(delta: float) -> void:
	# A cooldown counter instead of a Timer node: it counts down in the fixed physics step,
	# so the fire rate is exactly the same on every PC (that will matter for multiplayer).
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	if not Input.is_action_pressed("fire") or _fire_cooldown > 0.0:
		return
	if bullet_scene == null or bullet_parent == null:
		push_warning("Ship: set bullet_scene and bullet_parent in the Inspector.")
		return
	# Check first, then spend: the ammo can never go below 0, so there is nothing to repair.
	if _ammo <= 0:
		return

	_ammo -= 1
	_fire_cooldown = fire_interval

	# 1. Build a new bullet from the blueprint. It exists now, but is not in the tree yet:
	#    it is not drawn, has no physics and its _ready() has not run.
	var bullet := bullet_scene.instantiate() as Bullet

	# 2. Add it to the tree. From now on it is part of the game: _ready() runs,
	#    and it gets _physics_process calls every step.
	bullet_parent.add_child(bullet)

	# 3. Put it at the muzzle, pointing where the ship points. global_transform is the
	#    position and rotation in WORLD space, no matter who the parent is. The Muzzle sits
	#    inside the ship's collision sphere, so it is never inside a wall (see the README).
	#    Twin guns: the bool picks the muzzle and flips after every shot.
	if _muzzle_l_r:
		bullet.global_transform = $Muzzle.global_transform
	else:
		bullet.global_transform = $Muzzle2.global_transform
	_muzzle_l_r = not _muzzle_l_r

	# 4. The bullet flies forward (-Z of the ship) and also keeps the ship's own velocity.
	#    Without "+ velocity", flying forward fast and shooting would let you catch up with
	#    your own bullets.
	bullet.velocity = -global_transform.basis.z * bullet_speed + velocity


func _rotate_ship(delta: float) -> void:
	# Turns around the ship's OWN axes (see tutorial 02).
	rotate_object_local(Vector3.UP, -_mouse_delta.x * mouse_sensitivity)
	rotate_object_local(Vector3.RIGHT, -_mouse_delta.y * mouse_sensitivity)
	_mouse_delta = Vector2.ZERO

	var target_rate := Vector3(
		Input.get_axis("pitch_down", "pitch_up"),
		Input.get_axis("yaw_right", "yaw_left"),
		Input.get_axis("roll_right", "roll_left")
	) * turn_speed
	_turn_rate = _turn_rate.lerp(target_rate, 1.0 - exp(-turn_response * delta))

	rotate_object_local(Vector3.RIGHT, _turn_rate.x * delta)
	rotate_object_local(Vector3.UP, _turn_rate.y * delta)
	rotate_object_local(Vector3.BACK, _turn_rate.z * delta)

	transform.basis = transform.basis.orthonormalized()


func _move_ship(delta: float) -> void:
	var input := Vector3(
		Input.get_axis("strafe_left", "strafe_right"),
		Input.get_axis("strafe_down", "strafe_up"),
		Input.get_axis("thrust_forward", "thrust_back")
	).limit_length(1.0)

	var boost := boost_multiplier if Input.is_action_pressed("boost") else 1.0
	var acceleration := transform.basis * input * thrust * boost

	velocity += acceleration * delta
	velocity *= exp(-linear_damping * delta)
	velocity = velocity.limit_length(max_speed * boost)

	move_and_slide()

	# Bounce: mirror the velocity on the surface we hit, but only if it still points into it.
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		if velocity.dot(normal) < 0.0:
			velocity = velocity.bounce(normal) * bounciness


# Called by a Pickup that the ship flew through.
func refill_ammo() -> void:
	_ammo = max_ammo
