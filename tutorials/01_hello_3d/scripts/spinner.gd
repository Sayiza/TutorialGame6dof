extends Node3D
## Rotates this node continuously.
##
## Attach to any 3D node. Because children inherit their parent's transform,
## spinning a node also spins (and carries along) everything below it in the tree.

## Degrees per second around each axis (X = pitch, Y = yaw, Z = roll).
## @export makes the variable show up in the editor's Inspector panel.
@export var rotation_speed_deg: Vector3 = Vector3(0, 45, 0)


# _process runs once per rendered frame. "delta" = seconds since the last frame
# (e.g. ~0.0167 at 60 FPS). Multiplying by delta makes movement frame-rate independent:
# 45 deg/s stays 45 deg/s whether the game runs at 30 or 240 FPS.
func _process(delta: float) -> void:
	rotation_degrees += rotation_speed_deg * delta
