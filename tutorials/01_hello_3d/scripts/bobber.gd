extends Node3D
## Moves this node smoothly up and down along a sine wave.

## How far (in meters) the node moves above/below its start height.
@export var amplitude: float = 0.5
## Full up-and-down cycles per second.
@export var frequency: float = 0.5

var _start_y: float
var _time: float = 0.0


# _ready runs once, when the node (and all its children) have entered the scene tree.
# Think of it as the constructor/init hook for game objects.
func _ready() -> void:
	_start_y = position.y


func _process(delta: float) -> void:
	_time += delta
	position.y = _start_y + sin(_time * TAU * frequency) * amplitude
