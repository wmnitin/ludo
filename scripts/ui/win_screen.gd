class_name WinScreen
extends Control

signal home
signal replay
signal change_players

var state: MatchState
var _bits: Array[Dictionary] = []
var _crown_tex: Texture2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	for i in 64:
		_bits.append({
			"p": Vector2(randf_range(12.0, 1068.0), randf_range(-200.0, 1920.0)),
			"v": Vector2(randf_range(-40.0, 40.0), randf_range(70.0, 180.0)),
			"c": i % 5,
			"s": randf_range(6.0, 13.0),
			"spin": randf() * TAU,
		})
	resized.connect(_layout)
	call_deferred("_layout")


func show_result(match_state: MatchState) -> void:
	state = match_state
	var heading: Label = get_node("Heading")
	if state == null or state.ranks.is_empty():
		heading.text = "Game over"
		return
	var winner: MatchState.Seat = state.players[state.ranks[0]]
	heading.text = "%s wins" % winner.name
	get_node("Places").queue_redraw()
	get_node("Hero").queue_redraw()


func _build() -> void:
	WoodDraw.add_background(self)
	var confetti := Control.new()
	confetti.name = "Confetti"
	confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti.z_index = 4
	confetti.draw.connect(_draw_confetti)
	add_child(confetti)
	if ResourceLoader.exists("res://assets/brand/trophy.png"):
		_crown_tex = load("res://assets/brand/trophy.png")
	var hero := Control.new()
	hero.name = "Hero"
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.draw.connect(_draw_hero)
	add_child(hero)
	var heading := Label.new()
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 60)
	if Session.theme != null:
		heading.add_theme_color_override("font_color", Session.theme.text_cream)
	add_child(heading)
	var places := Control.new()
	places.name = "Places"
	places.mouse_filter = Control.MOUSE_FILTER_IGNORE
	places.draw.connect(_draw_places)
	add_child(places)
	var again := WoodButton.new()
	again.name = "Again"
	again.text = "Play again"
	again.primary = true
	again.z_index = 6
	again.pressed.connect(func() -> void: replay.emit())
	add_child(again)
	var change := WoodButton.new()
	change.name = "Change"
	change.z_index = 6
	change.text = "Change players"
	change.pressed.connect(func() -> void: change_players.emit())
	add_child(change)
	var home_button := WoodButton.new()
	home_button.name = "Home"
	home_button.z_index = 6
	home_button.text = "Home"
	home_button.pressed.connect(func() -> void: home.emit())
	add_child(home_button)
	Session.apply_font(self)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var confetti := get_node("Confetti") as Control
	confetti.position = Vector2.ZERO
	confetti.size = vp
	var inset := SafeArea.insets(self)
	var width := minf(860.0, vp.x - 56.0)
	var top := inset.y + 16.0
	var bottom := vp.y - inset.w - 12.0
	var avail := bottom - top
	var button_h := maxf(48.0 * vp.x / 411.43, clampf(avail * 0.07, 96.0, 118.0))
	var gap := 16.0
	var row_h := 92.0
	var places_h := row_h * 4.0 + gap * 3.0
	var hero_h := minf(520.0, avail - places_h - button_h * 2.0 - gap * 3.0)
	if hero_h < 340.0:
		row_h = 78.0
		places_h = row_h * 4.0 + gap * 3.0
		hero_h = maxf(300.0, avail - places_h - button_h * 2.0 - gap * 3.0)
	var block := hero_h + places_h + button_h * 3.0 + gap * 4.0
	top += maxf(0.0, (avail - block) * 0.28)
	var hero: Control = get_node("Hero")
	hero.position = Vector2((vp.x - width) * 0.5, top)
	hero.size = Vector2(width, hero_h)
	var heading: Control = get_node("Heading")
	heading.visible = false
	var places: Control = get_node("Places")
	places.position = Vector2(hero.position.x, hero.position.y + hero_h + gap)
	places.size = Vector2(width, places_h)
	places.queue_redraw()
	hero.queue_redraw()
	var again: Control = get_node("Again")
	again.position = Vector2((vp.x - width) * 0.5, places.position.y + places.size.y + gap)
	again.size = Vector2(width, button_h)
	var change: Control = get_node("Change")
	change.position = Vector2(again.position.x, again.position.y + button_h + 12.0)
	change.size = again.size
	var home_button: Control = get_node("Home")
	home_button.position = Vector2(again.position.x, change.position.y + button_h + 12.0)
	home_button.size = again.size


func _draw_hero() -> void:
	var hero: Control = get_node("Hero")
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.plaque(hero, Rect2(Vector2.ZERO, hero.size), theme)
	if state == null or state.ranks.is_empty():
		return
	var winner: MatchState.Seat = state.players[state.ranks[0]]
	var font := Session.ui_font()
	var title := "%s wins!" % ["Red", "Green", "Yellow", "Blue"][clampi(winner.color, 0, 3)]
	var font_size := 64
	var text_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var trophy_h := 0.0
	if _crown_tex != null:
		var trophy_w := minf(hero.size.x * 0.46, hero.size.y * 0.42)
		trophy_h = trophy_w * _crown_tex.get_height() / _crown_tex.get_width()
		var trophy_at := Vector2((hero.size.x - trophy_w) * 0.5, 10.0)
		if trophy_at.y + trophy_h > hero.size.y - 80.0:
			trophy_h = hero.size.y * 0.42
			trophy_w = trophy_h * _crown_tex.get_width() / _crown_tex.get_height()
			trophy_at = Vector2((hero.size.x - trophy_w) * 0.5, 10.0)
		hero.draw_texture_rect(_crown_tex, Rect2(trophy_at, Vector2(trophy_w, trophy_h)), false)
	var title_band := Rect2(0, 12.0 + trophy_h, hero.size.x, font_size * 1.2)
	var pos := Vector2((hero.size.x - text_size.x) * 0.5, WoodDraw.baseline(font, font_size, title_band))
	if theme.pawn_textures.size() > winner.color and theme.pawn_textures[winner.color] != null:
		var ph := minf(hero.size.y * 0.34, 160.0)
		var pawn_at := Vector2(pos.x - ph * 0.62, pos.y - ph * 0.82)
		hero.draw_circle(pawn_at + Vector2(ph * 0.22, ph * 0.7), ph * 0.28, Color(1.0, 0.82, 0.35, 0.35))
		hero.draw_texture_rect(theme.pawn_textures[winner.color], Rect2(pawn_at, Vector2(ph * 0.48, ph)), false)
	WoodDraw.carved(hero, font, pos, title, font_size, theme.text_cream, Color(theme.walnut_deep, 0.95))


func _draw_places() -> void:
	var places: Control = get_node("Places")
	var theme := Session.theme
	if theme == null or state == null:
		return
	var count := maxi(state.ranks.size(), 1)
	var gap := 12.0
	var row_h := (places.size.y - gap * float(count - 1)) / float(count)
	var font := Session.ui_font()
	var font_size := int(clampf(row_h * 0.42, 28, 40))
	for place in state.ranks.size():
		var seat: MatchState.Seat = state.players[state.ranks[place]]
		var rect := Rect2(0, float(place) * (row_h + gap), places.size.x, row_h)
		WoodDraw.panel(places, rect, minf(18.0, row_h * 0.35), theme, false)
		var tag := "Computer" if seat.controller == "bot" else ""
		var line := "%d    %s" % [place + 1, ["Red", "Green", "Yellow", "Blue"][clampi(seat.color, 0, 3)]]
		var baseline := WoodDraw.baseline(font, font_size, rect)
		WoodDraw.carved(places, font, Vector2(28, baseline), line, font_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
		if tag != "":
			var tag_width := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4).x
			WoodDraw.carved(places, font, Vector2(rect.size.x - tag_width - 28, baseline), tag, font_size - 4, theme.text_cream, Color(theme.walnut_deep, 0.95))


func _process(delta: float) -> void:
	if size.y < 100.0:
		return
	for bit in _bits:
		bit.p += bit.v * delta
		bit.v.y += 160.0 * delta
		bit.spin += delta * 2.0
		if bit.p.y > size.y + 40.0:
			bit.p = Vector2(randf_range(20.0, size.x - 20.0), randf_range(-280.0, -40.0))
			bit.v = Vector2(randf_range(-30.0, 30.0), randf_range(80.0, 170.0))
	var confetti := get_node_or_null("Confetti") as Control
	if confetti != null:
		confetti.queue_redraw()


func _crown(ci: CanvasItem, center: Vector2, w: float) -> void:
	var gold := Color("f0c14a")
	var dark := Color("b8860b")
	var band := Rect2(center + Vector2(-w * 0.95, w * 0.15), Vector2(w * 1.9, w * 0.38))
	ci.draw_colored_polygon(WoodDraw.rounded(band, w * 0.08), dark)
	var peaks := PackedVector2Array([
		center + Vector2(-w * 0.9, w * 0.2),
		center + Vector2(-w * 0.62, -w * 0.55),
		center + Vector2(-w * 0.28, w * 0.05),
		center + Vector2(0, -w * 0.85),
		center + Vector2(w * 0.28, w * 0.05),
		center + Vector2(w * 0.62, -w * 0.55),
		center + Vector2(w * 0.9, w * 0.2),
	])
	ci.draw_colored_polygon(peaks, gold)
	for tip in [Vector2(-w * 0.62, -w * 0.55), Vector2(0, -w * 0.85), Vector2(w * 0.62, -w * 0.55)]:
		ci.draw_circle(center + tip, w * 0.12, Color("fff1b8"))
		ci.draw_circle(center + tip, w * 0.07, Color("c9a227"))
	ci.draw_colored_polygon(WoodDraw.rounded(band, w * 0.08), Color(gold.r, gold.g, gold.b, 0.35))


func _draw_confetti() -> void:
	var theme := Session.theme
	var confetti := get_node_or_null("Confetti") as CanvasItem
	if theme == null or confetti == null:
		return
	var colors: Array[Color] = [theme.pawn_red, theme.pawn_green, theme.pawn_yellow, theme.pawn_blue, theme.walnut_light]
	for bit in _bits:
		var p: Vector2 = bit.p
		if p.y < -8.0:
			continue
		var col: Color = colors[int(bit.c) % colors.size()]
		confetti.draw_circle(p, float(bit.s), col)
