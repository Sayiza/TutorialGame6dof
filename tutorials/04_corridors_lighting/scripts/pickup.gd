class_name Pickup
extends Area3D
## An ammo pickup: fly through it to refill the ship's ammo. Then it disappears.
##
## An Area3D is not a solid body: nothing bounces off it. It only REPORTS what enters it.
## Which bodies it notices is decided by its collision MASK (Inspector > Collision):
##   Layer 4 "pickups": what the pickup IS (nothing looks for it yet, but it's tidy).
##   Mask 2 "player":   what the pickup LOOKS FOR. Without it, body_entered never fires.
##
## The signal body_entered is connected in pickup.tscn from the Pickup to itself, so
## queue_free() below means "remove this pickup". (Connected to Main, the same line would
## remove the whole level!)

## Spin speed in radians per second, so it catches the eye.
@export var spin_speed: float = 1.5


func _physics_process(delta: float) -> void:
	$Model.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	# Only the ship can collect it. "is Ship" works because ship.gd declares class_name Ship.
	# With the mask set to "player" nothing else can enter anyway, but checking is cheap and
	# keeps working if someone changes the mask later.
	if body is Ship:
		body.refill_ammo()
		queue_free()
