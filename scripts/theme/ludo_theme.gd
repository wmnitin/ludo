class_name LudoTheme
extends Resource

## Cozy Wooden palette. Names match the approved reference (walnut board,
## cream inlay, linen cloth, warm pawns) so a later pass can set these to
## sampled values, or drop textures into the slots below.
## Generated textures are used only while a slot is empty.

@export var linen: Color = Color("f1e4d2")
@export var linen_deep: Color = Color("dcc7ad")
@export var linen_shadow: Color = Color("c8b092")

@export var walnut: Color = Color("b0703e")
@export var walnut_light: Color = Color("d09a62")
@export var walnut_highlight: Color = Color("e8c090")
@export var walnut_dark: Color = Color("8a4e2a")
@export var walnut_deep: Color = Color("5c3218")

@export var cream: Color = Color("f6f1e6")
@export var cream_shadow: Color = Color("e4d3bc")
@export var inlay: Color = Color("fbf7f0")
@export var ink: Color = Color("4a2c1a")
@export var text_cream: Color = Color("f8f3ea")

## Stained-wood yard colours from the Cozy Wooden reference, not flat primaries.
@export var pawn_red: Color = Color("c4544a")
@export var pawn_green: Color = Color("3a8c4e")
@export var pawn_yellow: Color = Color("d4a431")
@export var pawn_blue: Color = Color("3d84bc")
@export var star: Color = Color("c9923a")

## Optional art. TextureFactory fills any slot that is left empty.
@export var linen_texture: Texture2D
@export var shade_texture: Texture2D
@export var walnut_texture: Texture2D
@export var pawn_textures: Array[Texture2D] = []
@export var avatar_textures: Array[Texture2D] = []
@export var ui_font: Font


func color_of(color_index: int) -> Color:
	match color_index:
		0:
			return pawn_red
		1:
			return pawn_green
		2:
			return pawn_yellow
		_:
			return pawn_blue


static func cozy() -> LudoTheme:
	return LudoTheme.new()
