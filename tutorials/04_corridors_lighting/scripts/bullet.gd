class_name Bullet
extends Node3D
## A bullet: flies straight, and disappears when it hits something or when its time is up.
##
## It is NOT a physics body and has no collision shape. Each physics step it asks the physics
## engine: "if I fly from here to where I'll be next step, what is the first thing in the way?"
## That question is a RAY CAST. See the README ("Why the bullet uses a ray") for why a fast
## bullet must not simply check what it overlaps.
##
## Its Lifetime timer's "timeout" signal is connected in the editor, not in code: select
## Lifetime in bullet.tscn and open the "Node" tab (next to the Inspector) to see it.
##   timeout (from Lifetime) -> queue_free()

## Which physics layers the bullet can hit. The @export_flags_3d_physics annotation shows the
## layer checkboxes in the Inspector, with the names from Project Settings > Layer Names.
## Default: world (layer 1) + targets (layer 3) = 1 + 4 = 5. Not "player": we can't shoot
## ourselves.
@export_flags_3d_physics var collision_mask: int = 5

## World-space velocity in m/s. The ship sets this right after creating the bullet.
var velocity := Vector3.ZERO


func _physics_process(delta: float) -> void:
	var from := global_position
	var to := from + velocity * delta

	# Ask the physics world. direct_space_state is only safe to use in _physics_process.
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		# Nothing in the way: fly on.
		global_position = to
		return

	# hit is a Dictionary: "collider" is the node we hit, "position" the exact hit point,
	# "normal" the direction pointing out of the surface there.
	var collider: Object = hit["collider"]
	# "is" checks the type, like instanceof in Java. Target is a type because target.gd
	# declares "class_name Target".
	if collider is Target:
		collider.hit()

	# queue_free() = "delete this node (and its children) safely at the end of the frame".
	queue_free()
