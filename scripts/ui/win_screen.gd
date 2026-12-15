class_name WinScreen
extends Control

signal home
signal replay

var state: MatchState
var _bits: Array[Dictionary] = []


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
	confetti.draw.connect(_draw_confetti)
	add_child(confetti)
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
	again.pressed.connect(func() -> void: replay.emit())
	add_child(again)
	var home_button := WoodButton.new()
	home_button.name = "Home"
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
	var button_h := clampf(avail * 0.09, 92.0, 120.0)
	var hero_h := clampf(avail * 0.30, 220.0, 420.0)
	var gap := 18.0
	var places_h := avail - hero_h - button_h * 2.0 - gap * 3.0
	var hero: Control = get_node("Hero")
	hero.position = Vector2((vp.x - width) * 0.5, top)
	hero.size = Vector2(width, hero_h)
	var heading: Control = get_node("Heading")
	heading.position = Vector2(hero.position.x, hero.position.y + hero_h * 0.48)
	heading.size = Vector2(width, 84)
	heading.add_theme_font_size_override("font_size", 64)
	var places: Control = get_node("Places")
	places.position = Vector2(hero.position.x, hero.position.y + hero_h + gap)
	places.size = Vector2(width, maxf(180.0, places_h))
	places.queue_redraw()
	hero.queue_redraw()
	var again: Control = get_node("Again")
	again.position = Vector2((vp.x - width) * 0.5, places.position.y + places.size.y + gap)
	again.size = Vector2(width, button_h)
	var home_button: Control = get_node("Home")
	home_button.position = Vector2(again.position.x, again.position.y + button_h + 12.0)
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
	var avatar := hero.size.y * 0.46
	if theme.avatar_textures.size() > winner.avatar and theme.avatar_textures[winner.avatar] != null:
		hero.draw_texture_rect(theme.avatar_textures[winner.avatar], Rect2(28, 18, avatar, avatar), false)
	if theme.pawn_textures.size() > winner.color and theme.pawn_textures[winner.color] != null:
		var ph := hero.size.y * 0.62
		hero.draw_texture_rect(theme.pawn_textures[winner.color], Rect2(hero.size.x - ph * 0.55 - 28, 12, ph * 0.48, ph), false)


func _draw_places() -> void:
	var places: Control = get_node("Places")
	var theme := Session.theme
	if theme == null or state == null:
		return
	var count := maxi(state.ranks.size(), 1)
	var gap := 10.0
	var row_h := (places.size.y - gap * float(count - 1)) / float(count)
	var font := Session.ui_font()
	for place in state.ranks.size():
		var seat: MatchState.Seat = state.players[state.ranks[place]]
		var rect := Rect2(0, float(place) * (row_h + gap), places.size.x, row_h)
		WoodDraw.panel(places, rect, 16, theme, false)
		var tag := "Computer" if seat.controller == "bot" else ""
		var line := "%d   %s" % [place + 1, seat.name]
		var font_size := int(clampf(row_h * 0.38, 20, 34))
		WoodDraw.carved(places, font, Vector2(24, rect.position.y + row_h * 0.7), line, font_size, theme.text_cream, Color(theme.walnut_deep, 0.9))
		if tag != "":
			var tag_size := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4)
			WoodDraw.carved(places, font, Vector2(rect.size.x - tag_size.x - 24, rect.position.y + row_h * 0.68), tag, font_size - 2, theme.text_cream, Color(theme.walnut_deep, 0.95))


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
