class_name LudoTheme
extends Resource

## Cozy Wooden palette. Names match the approved reference (walnut board,
## cream inlay, linen cloth, warm pawns) so a later pass can set these to
## sampled values, or drop textures into the slots below.
## Generated textures are used only while a slot is empty.

@export var linen: Color = Color("f1e4d2")
@export var linen_deep: Color = Color("dcc7ad")
@export var linen_shadow: Color = Color("c8b092")

@export var walnut: Color = Color("a86b3d")
@export var walnut_light: Color = Color("c48958")
@export var walnut_highlight: Color = Color("e2b07a")
@export var walnut_dark: Color = Color("6e4124")
@export var walnut_deep: Color = Color("4a2a16")

@export var cream: Color = Color("f7f1e6")
@export var cream_shadow: Color = Color("e4d5c2")
@export var inlay: Color = Color("fbf6ee")
@export var ink: Color = Color("4a2c1a")
@export var text_cream: Color = Color("f8f1e6")

@export var pawn_red: Color = Color("d94b3d")
@export var pawn_green: Color = Color("3aa24f")
@export var pawn_yellow: Color = Color("e6b423")
@export var pawn_blue: Color = Color("3b8fd0")
@export var star: Color = Color("e0a83a")

## Optional art. TextureFactory fills any slot that is left empty.
@export var linen_texture: Texture2D
@export var walnut_texture: Texture2D
@export var pawn_textures: Array[Texture2D] = []
@export var avatar_textures: Array[Texture2D] = []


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
