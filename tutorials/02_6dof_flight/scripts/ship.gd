extends CharacterBody3D
## A 6DoF ship: it moves and turns freely around its OWN axes, and it drifts (inertia).
##
## Mouse = pitch/yaw, Q/E = roll, arrow keys = pitch/yaw by keyboard.
## WASD = thrust/strafe, Space / Ctrl or C = up/down, Shift = boost.
## Tab = free/capture the mouse, Esc = quit.

@export_group("Movement")
## Acceleration from the thrusters, in m/s².
@export var thrust: float = 25.0
## Top speed in m/s (multiplied by boost_multiplier while boosting).
@export var max_speed: float = 18.0
## How quickly the ship slows down on its own. 0 = real space physics: you drift forever.
@export var linear_damping: float = 1.5
@export var boost_multiplier: float = 2.0
## bouncing speed result
@export var bounciness: float = 0.5

@export_group("Rotation")
## Radians of rotation per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.0025
## Turn rate (radians per second) for the keyboard: arrows and Q/E.
@export var turn_speed: float = 2.0
## How quickly keyboard turning reaches full speed and stops again. Higher = snappier.
@export var turn_response: float = 8.0

@export_group("HUD")
## A reference to another node, set in the Inspector (drag the node onto the field).
@export var speed_label: Label
@export var boost_counter: Label

var _mouse_delta := Vector2.ZERO  # mouse movement collected since the last physics step
var _turn_rate := Vector3.ZERO    # current keyboard turn rate: x = pitch, y = yaw, z = roll
var _headlight_status := true
var _boost_energy := 100.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Input events can arrive many times per frame. We only *collect* the mouse movement here
	# and apply it once per physics step in _physics_process.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_delta += event.relative

	elif event.is_action_pressed("toggle_mouse"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	elif event.is_action_pressed("quit"):
		get_tree().quit()
	
	elif event.is_action_pressed("headlight_toggle"):
		_headlight_status = !_headlight_status
		$Headlight.visible = _headlight_status


# _physics_process runs at a FIXED rate (60 times per second by default), in step with the
# physics engine. Anything that moves a physics body belongs here, not in _process.
func _physics_process(delta: float) -> void:
	_rotate_ship(delta)
	_move_ship(delta)

	if boost_counter:
		boost_counter.text = "Boost: %.1f" % _boost_energy

	if speed_label:
		speed_label.text = "Speed: %.1f m/s" % velocity.length()


func _rotate_ship(delta: float) -> void:
	# rotate_object_local turns the ship around one of its OWN axes, from wherever it is
	# pointing right now. This is the key difference to tutorial 01's camera, which rebuilt
	# its rotation from two stored angles (yaw around the WORLD's up axis, then pitch).
	#   Vector3.RIGHT (+X) = pitch axis, Vector3.UP (+Y) = yaw axis, Vector3.BACK (+Z) = roll axis

	# 1. Mouse: applied directly, so aiming feels precise.
	rotate_object_local(Vector3.UP, -_mouse_delta.x * mouse_sensitivity)
	rotate_object_local(Vector3.RIGHT, -_mouse_delta.y * mouse_sensitivity)
	_mouse_delta = Vector2.ZERO

	# 2. Keyboard: a turn rate that smoothly speeds up and slows down.
	# Input.get_axis(negative, positive) gives -1, 0 or +1 for two opposite keys.
	var target_rate := Vector3(
		Input.get_axis("pitch_down", "pitch_up"),
		Input.get_axis("yaw_right", "yaw_left"),
		Input.get_axis("roll_right", "roll_left")
	) * turn_speed
	# Move a fraction of the way towards the target each step. The exp() makes the result
	# the same at any frame rate (see the README, "Inertia and damping").
	_turn_rate = _turn_rate.lerp(target_rate, 1.0 - exp(-turn_response * delta))

	rotate_object_local(Vector3.RIGHT, _turn_rate.x * delta)
	rotate_object_local(Vector3.UP, _turn_rate.y * delta)
	rotate_object_local(Vector3.BACK, _turn_rate.z * delta)

	# Thousands of small rotations add up tiny rounding errors, and the three axes would slowly
	# stop being exactly 90 degrees apart. orthonormalized() squares them up again.
	transform.basis = transform.basis.orthonormalized()


func _move_ship(delta: float) -> void:
	# The wanted direction in the ship's LOCAL space. Remember: -Z is forward in Godot.
	var input := Vector3(
		Input.get_axis("strafe_left", "strafe_right"),
		Input.get_axis("strafe_down", "strafe_up"),
		Input.get_axis("thrust_forward", "thrust_back")
	).limit_length(1.0)  # so diagonal flight is not faster

	var boosting := Input.is_action_pressed("boost")
	if boosting: 
		_boost_energy = _boost_energy - delta * 20
	else:
		_boost_energy = _boost_energy + delta * 0.2
	
	if _boost_energy < 0:
		boosting = false
	
	_boost_energy = clamp(_boost_energy, 0, 100);
	
	var boost := boost_multiplier if boosting else 1.0

	# basis * local vector = the same vector in WORLD space ("forward" for the ship right now).
	var acceleration := transform.basis * input * thrust * boost

	# velocity is a built-in property of CharacterBody3D, in world space.
	velocity += acceleration * delta
	velocity *= exp(-linear_damping * delta)
	velocity = velocity.limit_length(max_speed * boost)

	# Moves the body by velocity * delta. When it hits something, it stops there and slides
	# along the surface instead of going through.
	move_and_slide()

	# move_and_slide moved us correctly, but our velocity may still point INTO the wall
	# (try pressing into a corner). Remove that part, keep the part along the surface.
	# get_normal() is the direction pointing straight out of the surface we touched.
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		var normal_velocity := velocity.bounce(normal)
		if normal_velocity.dot(normal) > 0:
			velocity = normal_velocity * bounciness
