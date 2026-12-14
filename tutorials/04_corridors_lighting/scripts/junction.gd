@tool
class_name Junction
extends Node3D
## A cube-shaped room, 10 m on each side, where corridors meet. Each of its six walls can have
## an opening for a corridor: tick the boxes in the Inspector.
##
## @tool (first line) means: this script ALSO RUNS INSIDE THE EDITOR, not only in the game.
## That's why ticking "Open North" in the Inspector cuts the hole right away in the viewport.
## Without @tool the script would only run after F5, and the editor would show a closed box.
##
## How the hole is made: the room is CSG (like the room in tutorial 02). Shell is a big box
## minus a smaller box (the inside). Each Hole* child is an octagon that is also subtracted,
## exactly where a corridor meets the wall. A CSG child that is hidden takes no part in the
## operation, so "opening a wall" just means making its hole visible.

## The corridor openings. A setter runs every time the value changes (in the Inspector, too).
@export var open_north := false:   # -Z
	set(value):
		open_north = value
		_update()
@export var open_south := false:   # +Z
	set(value):
		open_south = value
		_update()
@export var open_east := false:    # +X
	set(value):
		open_east = value
		_update()
@export var open_west := false:    # -X
	set(value):
		open_west = value
		_update()
@export var open_up := false:      # +Y
	set(value):
		open_up = value
		_update()
@export var open_down := false:    # -Y
	set(value):
		open_down = value
		_update()

@export_group("Lamp")
@export var lamp_color := Color(1.0, 0.85, 0.6):
	set(value):
		lamp_color = value
		_update()
@export var lamp_energy := 2.0:
	set(value):
		lamp_energy = value
		_update()
@export var light_flicker := false


func _ready() -> void:
	_update()


func _update() -> void:
	# The setters also run while the scene is being loaded, BEFORE the children exist.
	# Then we do nothing; _ready() calls _update() again once everything is there.
	if not is_node_ready():
		return
	$Shell/HoleNorth.visible = open_north
	$Shell/HoleSouth.visible = open_south
	$Shell/HoleEast.visible = open_east
	$Shell/HoleWest.visible = open_west
	$Shell/HoleUp.visible = open_up
	$Shell/HoleDown.visible = open_down
	$Lamp.light_color = lamp_color
	$Lamp.light_energy = lamp_energy
