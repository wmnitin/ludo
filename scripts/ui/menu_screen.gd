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
	gear.position = Vector2(vp.x - inset.z - 92, inset.y + 8)
	gear.size = Vector2(76, 76)
	var width := minf(880.0, vp.x - inset.x - inset.z - 72.0)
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
	footer.position = Vector2(0, vp.y - inset.w - 56)
	footer.size = Vector2(vp.x, 40)


func _draw_plaque() -> void:
	var plaque: Control = get_node("Plaque")
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.plaque(plaque, Rect2(Vector2.ZERO, plaque.size), theme)
	var font := Session.ui_font()
	var title := "LUDO"
	var font_size := maxi(int(plaque.size.y * 0.4), 28)
	var text_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var x := (plaque.size.x - text_size.x) * 0.5
	var baseline := plaque.size.y * 0.66
	plaque.draw_string(font, Vector2(x, baseline + 3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(theme.walnut_deep, 0.45))
	plaque.draw_string(font, Vector2(x, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.text_cream)
	if theme.pawn_textures.size() >= 4:
		var pawn := Vector2(plaque.size.y * 0.34, plaque.size.y * 0.62)
		var spots := [Vector2(36, 28), Vector2(36 + pawn.x * 0.7, 28), Vector2(plaque.size.x - 36 - pawn.x * 1.7, 28), Vector2(plaque.size.x - 36 - pawn.x, 28)]
		for i in 4:
			plaque.draw_texture_rect(theme.pawn_textures[i], Rect2(spots[i], pawn), false)
