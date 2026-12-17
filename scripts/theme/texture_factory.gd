class_name TextureFactory
extends RefCounted

## Original procedural art for the Cozy Wooden theme. Replace any LudoTheme
## texture slot with a authored image and this factory leaves it alone.


static func fill(theme: LudoTheme) -> void:
	theme.linen_texture = _file("res://assets/theme/linen.png")
	theme.shade_texture = _file("res://assets/theme/linen_shade.png")
	theme.walnut_texture = _file("res://assets/theme/walnut.png")
	theme.pawn_textures.clear()
	for name in ["red", "green", "yellow", "blue"]:
		var table_pawn := "res://assets/table/pawn-%s.png" % name
		theme.pawn_textures.append(_file(table_pawn if ResourceLoader.exists(table_pawn) else "res://assets/board3d/pawn-%s.png" % name))
	theme.avatar_textures.clear()
	for name in ["mia", "leo", "finn", "zoe"]:
		theme.avatar_textures.append(_file("res://assets/theme/avatar_%s.png" % name))
	# Fredoka.ttf is the Light master (weight 300). Variation coordinates were not
	# sticking, so the UI loads a static Bold instance (weight 700) instead.
	var face := _file_font("res://assets/fonts/Fredoka-Bold.ttf")
	if face == null:
		face = _file_font("res://assets/fonts/Fredoka.ttf")
	if face != null:
		theme.ui_font = face
	if theme.linen_texture == null:
		theme.linen_texture = _linen(theme)
	if theme.walnut_texture == null:
		theme.walnut_texture = _walnut(theme)
	if theme.pawn_textures.is_empty() or theme.pawn_textures[0] == null:
		theme.pawn_textures.clear()
		for i in 4:
			theme.pawn_textures.append(_pawn(theme.color_of(i)))
	if theme.avatar_textures.is_empty() or theme.avatar_textures[0] == null:
		theme.avatar_textures.clear()
		for i in 4:
			theme.avatar_textures.append(_avatar(i, theme))


static func _file(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func _file_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func _linen(theme: LudoTheme) -> Texture2D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var nx := float(x) / float(size)
			var ny := float(y) / float(size)
			var warp := 0.5 + 0.5 * sin(TAU * (nx * 9.0 + 0.15 * sin(TAU * ny * 3.0)))
			var weft := 0.5 + 0.5 * sin(TAU * (ny * 9.0 + 0.15 * sin(TAU * nx * 4.0)))
			var cross := 0.5 + 0.5 * sin(TAU * (nx + ny) * 18.0)
			var shade := 0.96 + 0.03 * warp + 0.025 * weft + 0.015 * cross
			img.set_pixel(x, y, _scale(theme.linen, shade))
	return ImageTexture.create_from_image(img)


static func _walnut(theme: LudoTheme) -> Texture2D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var nx := float(x)
			var ny := float(y)
			var grain := sin(nx * 0.11 + sin(ny * 0.045) * 6.0)
			var pore := sin(ny * 0.55 + sin(nx * 0.03) * 4.0)
			var shade := 0.78 + 0.16 * grain + 0.08 * pore
			img.set_pixel(x, y, _scale(theme.walnut, shade))
	return ImageTexture.create_from_image(img)


static func _pawn(color: Color) -> Texture2D:
	var w := 128
	var h := 176
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := 64.0
	for y in h:
		for x in w:
			var dx := float(x) - cx
			var py := float(y)
			var alpha := 0.0
			var light := 1.0
			# Head.
			var head := Vector2(dx, py - 46.0)
			var head_d := head.length()
			if head_d <= 30.0:
				alpha = 1.0
				light = 1.18 - (head.x * 0.012 + head.y * 0.008)
			# Neck and body.
			var body_half := 16.0
			if py > 68.0 and py < 132.0:
				var t := (py - 68.0) / 64.0
				body_half = lerpf(15.0, 22.0, t)
				if absf(dx) <= body_half:
					alpha = 1.0
					light = 1.05 - dx * 0.012
			# Foot.
			if py >= 128.0 and py <= 158.0:
				var nx := dx / 34.0
				var ny := (py - 142.0) / 16.0
				if nx * nx + ny * ny <= 1.0:
					alpha = 1.0
					light = 0.92 - dx * 0.008
			if alpha <= 0.0:
				continue
			# Soft edge.
			if head_d > 27.0 and head_d <= 30.0:
				alpha = minf(alpha, (30.0 - head_d) / 3.0)
			var rgb := Color(color.r * light, color.g * light, color.b * light, alpha)
			# Highlight on the head.
			if head_d < 14.0 and head.y < -2.0:
				rgb = rgb.lerp(Color(1, 0.95, 0.88, alpha), 0.35 * (1.0 - head_d / 14.0))
			img.set_pixel(x, y, rgb)
	return ImageTexture.create_from_image(img)


static func _avatar(index: int, theme: LudoTheme) -> Texture2D:
	var size := 192
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var hair: Color
	var shirt: Color
	match index:
		0:
			hair = Color("c4473c")
			shirt = Color("f0d2c4")
		1:
			hair = Color("2f8f49")
			shirt = Color("d7efd4")
		2:
			hair = Color("e2b15a")
			shirt = Color("f6e3b0")
		_:
			hair = Color("3a78c4")
			shirt = Color("d5e4f6")
	var skin := Color("f3c7a4")
	var center := Vector2(96, 100)
	for y in size:
		for x in size:
			var p := Vector2(float(x), float(y))
			var d := p.distance_to(center)
			if d > 90.0:
				continue
			var col := theme.cream
			# Shirt.
			if p.y > 128.0:
				col = shirt
			# Face.
			if p.distance_to(Vector2(96, 108)) < 46.0 and p.y < 150.0:
				col = skin
			# Hair mass sits above and around the face. Styles differ by index.
			var hair_on := false
			if index == 0 and p.distance_to(Vector2(96, 78)) < 58.0 and p.y < 118.0:
				hair_on = true
			elif index == 1 and p.distance_to(Vector2(96, 86)) < 50.0 and p.y < 112.0:
				hair_on = true
			elif index == 2 and (p.distance_to(Vector2(78, 90)) < 36.0 or p.distance_to(Vector2(110, 82)) < 40.0) and p.y < 120.0:
				hair_on = true
			elif index == 3 and (p.distance_to(Vector2(96, 78)) < 52.0 and p.y < 112.0 or (p.y > 96.0 and p.y < 138.0 and absf(p.x - 96.0) > 30.0 and absf(p.x - 96.0) < 50.0)):
				hair_on = true
			if hair_on:
				col = hair
			# Eyes.
			if p.distance_to(Vector2(80, 108)) < 4.2 or p.distance_to(Vector2(112, 108)) < 4.2:
				col = theme.ink
			# Smile.
			var smile := Vector2(p.x - 96.0, p.y - 124.0)
			if absf(smile.x) < 16.0 and absf(smile.y - (8.0 - smile.x * smile.x * 0.03)) < 2.2 and smile.y > 0.0:
				col = Color("a85a48")
			# Cheek.
			if p.distance_to(Vector2(70, 120)) < 8.0 or p.distance_to(Vector2(122, 120)) < 8.0:
				col = col.lerp(Color("e7a090"), 0.35)
			var edge := clampf((90.0 - d) / 3.0, 0.0, 1.0)
			col.a = edge
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _scale(base: Color, shade: float) -> Color:
	return Color(
		clampf(base.r * shade, 0.0, 1.0),
		clampf(base.g * shade, 0.0, 1.0),
		clampf(base.b * shade, 0.0, 1.0),
		1.0
	)
