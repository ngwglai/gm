extends RefCounted

const RUG := preload("res://assets/illustrated/rug.webp")
const BED := preload("res://assets/illustrated/bed.webp")
const CLOTHES := preload("res://assets/illustrated/clothes.webp")
const SHELF := preload("res://assets/illustrated/bookcase.webp")
const LAMP := preload("res://assets/illustrated/lantern.webp")
const SPRITES := {
	"roland": preload("res://assets/illustrated/roland.webp"),
	"marco": preload("res://assets/illustrated/marco.webp"),
	"gareth": preload("res://assets/illustrated/gareth.webp"),
	"ailin": preload("res://assets/illustrated/ailin.webp"),
	"guard": preload("res://assets/illustrated/guard.webp"),
	"marshal": preload("res://assets/illustrated/marshal.webp"),
	"water": preload("res://assets/illustrated/water.webp"),
	"linen": preload("res://assets/illustrated/linen.webp"),
	"cook": preload("res://assets/illustrated/cook.webp"),
	"guest": preload("res://assets/illustrated/guest.webp"),
	"visitor": preload("res://assets/illustrated/visitor.webp"),
	"clerk": preload("res://assets/illustrated/clerk.webp"),
	"caretaker": preload("res://assets/illustrated/caretaker.webp"),
	"courier": preload("res://assets/illustrated/courier.webp"),
	"merchant": preload("res://assets/illustrated/merchant.webp"),
	"stranger": preload("res://assets/illustrated/stranger.webp"),
	"orphan": preload("res://assets/illustrated/orphan.webp"),
	"dog": preload("res://assets/illustrated/dog.webp"),
}

static func draw_room(c: Node2D, palace: bool) -> void:
	var texture := preload("res://assets/illustrated/quarters.webp") if palace else preload("res://assets/illustrated/house.webp")
	c.draw_texture_rect(texture, Rect2(0,0,1536,720),false)
