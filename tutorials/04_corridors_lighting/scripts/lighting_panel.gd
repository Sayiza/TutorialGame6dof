extends Node
## Switches the lighting effects on and off at runtime (keys 1 to 5) and shows the frame rate,
## so you can SEE what each effect adds and what it COSTS.
##
## All of these effects are settings of one resource: the Environment inside WorldEnvironment.
## A Resource is a plain data object (like a Java bean): changing a property here changes the
## picture in the very next frame. Select WorldEnvironment in main.tscn and open its
## Environment in the Inspector to see the same settings with all their details.

@export var world_environment: WorldEnvironment
@export var label: Label


func _unhandled_input(event: InputEvent) -> void:
	var env := world_environment.environment
	if event.is_action_pressed("toggle_gi"):
		env.sdfgi_enabled = not env.sdfgi_enabled
	elif event.is_action_pressed("toggle_fog"):
		env.volumetric_fog_enabled = not env.volumetric_fog_enabled
	elif event.is_action_pressed("toggle_glow"):
		env.glow_enabled = not env.glow_enabled
	elif event.is_action_pressed("toggle_ssao"):
		env.ssao_enabled = not env.ssao_enabled
	elif event.is_action_pressed("toggle_ssr"):
		env.ssr_enabled = not env.ssr_enabled


# _process, not _physics_process: this only updates text on screen, nothing that moves.
# It runs once per drawn frame, which is exactly what an FPS counter is about.
func _process(_delta: float) -> void:
	var env := world_environment.environment
	label.text = "FPS: %d\n[1] GI (SDFGI): %s\n[2] Volumetric fog: %s\n[3] Glow: %s\n[4] SSAO: %s\n[5] Reflections (SSR): %s" % [
		Engine.get_frames_per_second(),
		_on_off(env.sdfgi_enabled),
		_on_off(env.volumetric_fog_enabled),
		_on_off(env.glow_enabled),
		_on_off(env.ssao_enabled),
		_on_off(env.ssr_enabled),
	]


func _on_off(value: bool) -> String:
	return "on" if value else "off"
