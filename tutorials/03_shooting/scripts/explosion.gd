class_name Explosion
extends Node3D
## A one-shot explosion: a burst of sparks and a short flash of light. Removes itself when done.
##
## Whoever creates it (target.gd) only has to add it to the tree at the right place;
## everything else happens on its own. Same "fire and forget" idea as the bullet.
##
## Settings worth playing with in explosion.tscn (select GPUParticles3D):
##   Explosiveness 1.0 = all particles start at once (a burst). 0 = spread over the lifetime.
##   Process Material > Spread 180 = all directions, Initial Velocity = how fast,
##   Damping = how quickly they slow down, Scale Curve = they shrink from 1 to 0.

## How long the flash takes to fade out, in seconds.
@export var flash_time: float = 0.35


func _ready() -> void:
	# Start the burst here, not with "Emitting" in the editor: a one-shot emitter switches
	# itself off when it is done, so the saved value depends on when you pressed Ctrl+S.
	$GPUParticles3D.emitting = true

	# A tween animates a property over time: here the light's energy, from its current
	# value down to 0. It runs on its own; we don't have to touch it again.
	var tween := create_tween()
	tween.tween_property($Flash, "light_energy", 0.0, flash_time)


# The emitter's "finished" signal (connected in explosion.tscn): the last spark is gone.
func _on_gpu_particles_3d_finished() -> void:
	queue_free()
