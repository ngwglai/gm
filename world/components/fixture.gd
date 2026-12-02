@tool
extends Sprite2D

## Collision coordinates are relative to the map, in world pixels.
@export var footprint := Rect2()
@export var caption := ""
@export var action := ""
@export var detail := ""
@export var interaction_point := Vector2.ZERO
