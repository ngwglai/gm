@tool
extends Sprite2D

## Keep the collision and use point attached to the artwork in the editor.
@export var local_footprint := Rect2()
@export var caption := ""
@export var action := ""
@export var detail := ""
@export var local_interaction := Vector2.ZERO

var footprint: Rect2:
	get: return transform * local_footprint

var interaction_point: Vector2:
	get: return transform * local_interaction
