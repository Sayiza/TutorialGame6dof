class_name Target
extends StaticBody3D
## A floating target. One hit destroys it.
##
## It does not know who keeps the score, and it does not need to: it just announces
## "I was destroyed" with its own signal. Whoever cares can connect to it (main.gd does).
## Java analogy: a signal is an event with a built-in listener list (the Observer pattern),
## emit() calls every connected listener.

## Our own signal. Its parameter travels to every connected function.
signal destroyed(points: int)

## Score for destroying this target. Each instance in main.tscn can have its own value.
@export var points: int = 10
## Spin speed in radians per second, just so the targets look alive.
@export var spin_speed: float = 0.8

@export var life: int = 100

@export var explosion_scene: PackedScene

func _physics_process(delta: float) -> void:
	# Spin the visible model only. The collision shape is a sphere, it doesn't need to turn.
	$Model.rotate_y(spin_speed * delta)


# Called by a bullet that flew into us.
func hit() -> void:
	# Two bullets could arrive in the same physics step. queue_free() only deletes us at the
	# end of the frame, so without this check we would be destroyed (and scored) twice.
	if is_queued_for_deletion():
		return

	life = life - 40
	
	if life < 0.0:
		destroyed.emit(points)
		var explosion_instance = explosion_scene.instantiate() as Explosion
		get_parent().add_child(explosion_instance)
		explosion_instance.global_position = self.global_position
		queue_free()
	
	$Model.rotate_z( 1 ) 
