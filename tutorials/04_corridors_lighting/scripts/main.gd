extends Node3D
## The game rules: keeps the score and notices when all targets are gone.
##
## It finds every target through the GROUP "targets" and connects to their "destroyed"
## signal in code. Compare with the bullet, whose signals are connected in the editor:
## both ways do the same thing.

@export var score_label: Label
## Shown in the middle of the screen when every target is destroyed.
@export var message_label: Label

var _score := 0
var _targets_left := 0


# A parent's _ready() runs AFTER the _ready() of all its children, so every target in the
# scene already exists here.
func _ready() -> void:
	# A group is a tag on nodes (Node tab > Groups). target.tscn puts itself in "targets",
	# so every instance of it is in this list, however many we place in main.tscn.
	for target: Target in get_tree().get_nodes_in_group("targets"):
		# connect(callable): "when destroyed is emitted, call _on_target_destroyed".
		# _on_target_destroyed without () is the function itself, not a call of it,
		# similar to a method reference (this::onTargetDestroyed) in Java.
		target.destroyed.connect(_on_target_destroyed)
		_targets_left += 1

	message_label.visible = false
	_update_hud()


# Receives the "points" parameter that the target passed to emit().
func _on_target_destroyed(points: int) -> void:
	_score += points
	_targets_left -= 1
	_update_hud()

	if _targets_left == 0:
		message_label.visible = true


func _update_hud() -> void:
	score_label.text = "Score: %d   Targets left: %d" % [_score, _targets_left]


# R restarts at any time, not only after the last target: handy while testing.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_game"):
		# Throws the whole scene away and loads main.tscn again from disk: score, targets,
		# pickups and ship all start fresh. Nothing to reset by hand.
		get_tree().reload_current_scene()
