class_name Target
extends StaticBody3D
## A floating target. It takes a few hits, then explodes.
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
## Each hit takes HIT_DAMAGE. 100 = 3 hits (100, 60, 20, gone). Target6 has 190 = 5 hits.
@export var life: int = 100
## Created where the target was, when it is destroyed.
@export var explosion_scene: PackedScene

## Damage of one bullet. A const, because nothing changes it yet. Once there are different
## weapons, the bullet should bring its own damage: hit(damage).
const HIT_DAMAGE := 40


func _physics_process(delta: float) -> void:
	# Spin the visible model only. The collision shape is a sphere, it doesn't need to turn.
	$Model.rotate_y(spin_speed * delta)


# Called by a bullet that flew into us.
func hit() -> void:
	# Two bullets could arrive in the same physics step. queue_free() only deletes us at the
	# end of the frame, so without this check we would be destroyed (and scored) twice.
	if is_queued_for_deletion():
		return

	life -= HIT_DAMAGE
	if life > 0:
		# Still alive: visible feedback, a jolt of the model.
		$Model.rotate_z(1.0)
		return

	destroyed.emit(points)
	_explode()
	queue_free()


func _explode() -> void:
	if explosion_scene == null:
		return
	var explosion := explosion_scene.instantiate() as Explosion
	# Not a child of the target: we are about to be deleted, and our children with us.
	# Our parent (Targets) stays, so the explosion goes there.
	# The same parent also means the same coordinate system, so our local position is
	# also the right local position for the explosion. That's why "position" (local) can
	# be set BEFORE add_child; "global_position" only works once the node is in the tree.
	explosion.position = position
	get_parent().add_child(explosion)
