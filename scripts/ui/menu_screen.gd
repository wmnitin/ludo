class_name MenuScreen
extends Control

signal play_vs
signal pass_play
signal settings
signal continue_game


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)
	_build()
	call_deferred("_layout")


func _build() -> void:
	WoodDraw.add_background(self)

	var gear := WoodButton.new()
	gear.name = "Gear"
	gear.glyph = "gear"
	gear.pressed.connect(func() -> void: settings.emit())
	add_child(gear)

	var plaque := Control.new()
	plaque.name = "Plaque"
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.draw.connect(_draw_plaque)
	add_child(plaque)

	for caption in ["Continue", "Play vs Computer", "Pass & Play", "Settings"]:
		var button := WoodButton.new()
		button.name = caption
		button.text = caption
		button.visible = caption != "Continue" or Session.has_match()
		button.pressed.connect(_go.bind(caption))
		add_child(button)

	var decor := Control.new()
	decor.name = "Decor"
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decor.draw.connect(_draw_decor)
	add_child(decor)
	var footer := Label.new()
	footer.name = "Footer"
	footer.text = "ThinkPuff Games"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Session.theme != null:
		footer.add_theme_color_override("font_color", Session.theme.walnut_dark)
	footer.add_theme_font_size_override("font_size", 28)
	add_child(footer)
	Session.apply_font(self)
	footer.add_theme_constant_override("outline_size", 0)
	if Session.theme != null:
		footer.add_theme_color_override("font_color", Session.theme.ink)


func _go(caption: String) -> void:
	match caption:
		"Continue":
			continue_game.emit()
		"Play vs Computer":
			play_vs.emit()
		"Pass & Play":
			pass_play.emit()
		"Settings":
			settings.emit()


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var gear: Control = get_node("Gear")
	var touch := 48.0 * vp.x / 411.43
	var margin := 24.0 * vp.x / 411.43
	gear.position = Vector2(vp.x - inset.z - touch - margin, inset.y + margin)
	gear.size = Vector2(touch, touch)
	var width := minf(880.0, vp.x - inset.x - inset.z - margin * 2.0)
	var buttons: Array[String] = ["Continue", "Play vs Computer", "Pass & Play", "Settings"]
	var shown := 0
	for name in buttons:
		if get_node(name).visible:
			shown += 1
	var plaque_h := 230.0
	var button_h := 210.0
	var gap := 36.0
	var block := plaque_h + gap + float(shown) * button_h + float(maxi(shown - 1, 0)) * gap
	var y := inset.y + maxf(78.0, (vp.y - inset.y - inset.w - block) * 0.36)
	var plaque: Control = get_node("Plaque")
	plaque.position = Vector2((vp.x - width) * 0.5, y)
	plaque.size = Vector2(width, plaque_h)
	y += plaque_h + gap
	for name in buttons:
		var button: Control = get_node(name)
		if not button.visible:
			continue
		button.position = Vector2((vp.x - width) * 0.5, y)
		button.size = Vector2(width, button_h)
		y += button_h + gap
	var footer: Control = get_node("Footer")
	footer.position = Vector2(0, vp.y - inset.w - margin)
	footer.size = Vector2(vp.x, 36)
	var decor: Control = get_node("Decor")
	decor.position = Vector2((vp.x - width) * 0.5, y + 8.0)
	decor.size = Vector2(width, maxf(80.0, footer.position.y - decor.position.y - 12.0))
	decor.queue_redraw()


func _draw_plaque() -> void:
	var plaque: Control = get_node("Plaque")
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.plaque(plaque, Rect2(Vector2.ZERO, plaque.size), theme)
	var font := Session.ui_font()
	var title := "LUDO"
	var font_size := maxi(int(plaque.size.y * 0.46), 36)
	var text_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var x := (plaque.size.x - text_size.x) * 0.5
	var baseline := WoodDraw.baseline(font, font_size, Rect2(Vector2.ZERO, plaque.size))
	WoodDraw.carved(plaque, font, Vector2(x, baseline), title, font_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
	if theme.pawn_textures.size() >= 4:
		var pawn := Vector2(plaque.size.y * 0.34, plaque.size.y * 0.62)
		var spots := [Vector2(36, 28), Vector2(36 + pawn.x * 0.7, 28), Vector2(plaque.size.x - 36 - pawn.x * 1.7, 28), Vector2(plaque.size.x - 36 - pawn.x, 28)]
		for i in 4:
			plaque.draw_texture_rect(theme.pawn_textures[i], Rect2(spots[i], pawn), false)


func _draw_decor() -> void:
	var decor: Control = get_node("Decor")
	var theme := Session.theme
	if theme == null or decor.size.y < 40.0:
		return
	var h := minf(decor.size.y * 0.78, 170.0)
	var die := minf(110.0, decor.size.y * 0.62)
	var die_rect := Rect2((decor.size.x - die) * 0.5, decor.size.y - die - 8.0, die, die)
	if theme.pawn_textures.size() >= 4:
		var pw := h * 0.46
		var slots := [
			Vector2(24, decor.size.y - h),
			Vector2(24 + pw * 1.15, decor.size.y - h * 0.82),
			Vector2(decor.size.x - 24 - pw * 2.15, decor.size.y - h * 0.82),
			Vector2(decor.size.x - 24 - pw, decor.size.y - h),
		]
		for i in 4:
			decor.draw_texture_rect(theme.pawn_textures[i], Rect2(slots[i], Vector2(pw, h)), false)
	decor.draw_colored_polygon(WoodDraw.rounded(die_rect.grow(6), 16), Color(theme.walnut_deep, 0.25))
	WoodDraw.panel(decor, die_rect.grow(10), 14, theme, false)
	decor.draw_colored_polygon(WoodDraw.rounded(die_rect, 12), Color("f4e6cc"))
	var pip := die * 0.09
	for spot in [Vector2(0.32, 0.32), Vector2(0.68, 0.68)]:
		decor.draw_circle(die_rect.position + Vector2(spot.x * die, spot.y * die), pip, theme.walnut_deep)
