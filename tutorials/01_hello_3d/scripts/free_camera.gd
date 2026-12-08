extends Camera3D
## A simple "fly camera" (like an editor/spectator camera).
##
## Hold RIGHT MOUSE BUTTON and move the mouse to look around.
## WASD = move, E/Space = up, Q/Ctrl = down, Shift = faster, Esc = quit.
##
## Note: this is a classic yaw/pitch camera (like a first-person shooter).
## It can't roll and stops at straight up/down. A true 6DoF ship works
## differently; that is what tutorial 02 is about.

@export var move_speed: float = 6.0          # meters per second
@export var boost_multiplier: float = 3.0
@export var mouse_sensitivity: float = 0.003 # radians per pixel of mouse movement

var _yaw: float = 0.0   # rotation around the world's vertical (Y) axis
var _pitch: float = 0.0 # rotation around the camera's sideways (X) axis
var original_position
var init_yaw: float
var init_pitch: float
var move_speed_i: float

func _ready() -> void:
	_yaw = rotation.y
	_pitch = rotation.x
	original_position = transform
	move_speed_i = move_speed
	init_yaw = _yaw
	init_pitch = _pitch

# Called for input events (key presses, mouse moves, ...) that the UI didn't consume.
# This is event-driven, like a listener in Java: it runs only when something happens.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		# Captured = cursor hidden and locked, so the mouse can turn forever.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE

	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch -= event.relative.y * mouse_sensitivity
		_pitch = clamp(_pitch, deg_to_rad(-89.0), deg_to_rad(89.0))
		rotation = Vector3(_pitch, _yaw, 0.0)

	elif event.is_action_pressed("quit"):
		get_tree().quit()
		
	elif event.is_action_pressed("resetview"):
		_yaw = init_yaw
		_pitch = init_pitch
		transform = original_position
		
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		move_speed_i = move_speed_i * 1.2
		
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		move_speed_i = move_speed_i / 1.2

# In contrast, movement is *polled* every frame: "is the key held down right now?"
func _process(delta: float) -> void:
	# get_vector returns a 2D vector from four actions: x = left/right, y = forward/back.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var vertical := Input.get_axis("move_down", "move_up")

	# transform.basis holds the camera's local axes. Multiplying turns the
	# "local" direction (relative to where the camera looks) into a world direction.
	# In Godot, -Z is "forward", +X is "right", +Y is "up".
	var direction := transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction += Vector3.UP * vertical

	var speed := move_speed_i * (boost_multiplier if Input.is_action_pressed("boost") else 1.0)
	position += direction.normalized() * speed * delta
