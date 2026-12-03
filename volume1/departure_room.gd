extends RefCounted

const FLOOR := preload("res://world/art/wood.svg")
const WALL := preload("res://world/art/wall.svg")
const RUG := preload("res://world/art/rug.svg")
const BED := preload("res://world/art/bed.svg")
const TABLE := preload("res://world/art/table.svg")
const CLOTHES := preload("res://world/art/clothes.svg")
const SHELF := preload("res://world/art/bookcase.svg")
const WASH := preload("res://world/art/wash.svg")
const LAMP := preload("res://world/art/lantern.svg")
const FLOWERS := preload("res://world/art/flowers.svg")
const SPRITES := {"merchant":preload("res://volume1/art/merchant.png"),"roland":preload("res://volume1/art/roland.svg"),"visitor":preload("res://volume1/art/visitor.svg"),"ailin":preload("res://volume1/art/ailin.svg"),"linen":preload("res://volume1/art/linen.svg"),"cook":preload("res://volume1/art/cook.svg"),"marco":preload("res://volume1/art/marco.svg")}

static func draw_room(c: Node2D, palace: bool) -> void:
	c.draw_rect(Rect2(0,0,1536,720),Color("#3d5056") if palace else Color("#4e3d3e"))
	for x in range(190,1340,128):
		for y in range(302,610,32):
			c.draw_texture(FLOOR,Vector2(x,y))
		c.draw_texture_rect(WALL,Rect2(x,210,128,95),false)
	c.draw_rect(Rect2(190,194,1152,19),Color("#a17d54"))
	c.draw_texture_rect(RUG,Rect2(470,360,480,176),false)
	c.draw_texture_rect(TABLE,Rect2(690,228,180,97),false)
	c.draw_texture_rect(LAMP,Rect2(385,208,58,99),false)
	c.draw_texture_rect(WASH,Rect2(205,239,85,80),false)
	if palace:
		for x in [995,1090,1185]: c.draw_texture_rect(BED,Rect2(x,218,75,106),false)
		c.draw_texture_rect(FLOWERS,Rect2(746,218,55,56),false)
	else:
		c.draw_texture_rect(SHELF,Rect2(942,205,130,121),false)
		c.draw_texture_rect(CLOTHES,Rect2(487,214,135,112),false)
	c.draw_texture_rect(RUG,Rect2(295,508,110,99),false)
