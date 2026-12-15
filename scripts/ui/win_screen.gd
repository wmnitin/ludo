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
	for i in 36:
		_bits.append({
			"p": Vector2(randf() * 1080.0, randf() * -400.0),
			"v": Vector2(randf_range(-40, 40), randf_range(80, 220)),
			"c": i % 4,
			"s": randf_range(8, 16),
		})
	resized.connect(_layout)
	call_deferred("_layout")


func show_result(match_state: MatchState) -> void:
	state = match_state
	var heading: Label = get_node("Heading")
	if state.ranks.is_empty():
		heading.text = "Game over"
		return
	var winner: MatchState.Seat = state.players[state.ranks[0]]
	heading.text = "%s wins" % winner.name
	var lines := ""
	for place in state.ranks.size():
		var seat: MatchState.Seat = state.players[state.ranks[place]]
		var tag := "  ·  Computer" if seat.controller == "bot" else ""
		lines += "%d    %s%s\n" % [place + 1, seat.name, tag]
	get_node("Places").text = lines.strip_edges()


func _build() -> void:
	var bg := TextureRect.new()
	bg.name = "Linen"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Session.theme != null:
		bg.texture = Session.theme.linen_texture
		bg.stretch_mode = TextureRect.STRETCH_TILE
	add_child(bg)
	var confetti := Control.new()
	confetti.name = "Confetti"
	confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	confetti.draw.connect(_draw_confetti)
	add_child(confetti)
	var heading := Label.new()
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 64)
	if Session.theme != null:
		heading.add_theme_color_override("font_color", Session.theme.ink)
	add_child(heading)
	var places := Label.new()
	places.name = "Places"
	places.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	places.add_theme_font_size_override("font_size", 36)
	if Session.theme != null:
		places.add_theme_color_override("font_color", Session.theme.walnut_dark)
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


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var width := minf(760.0, vp.x - 80.0)
	var heading: Control = get_node("Heading")
	heading.position = Vector2(0, inset.y + vp.y * 0.12)
	heading.size = Vector2(vp.x, 80)
	var places: Control = get_node("Places")
	places.position = Vector2((vp.x - width) * 0.5, heading.position.y + 110)
	places.size = Vector2(width, 320)
	var again: Control = get_node("Again")
	again.position = Vector2((vp.x - width) * 0.5, vp.y - inset.w - 250)
	again.size = Vector2(width, 100)
	var home_button: Control = get_node("Home")
	home_button.position = Vector2(again.position.x, again.position.y + 120)
	home_button.size = again.size


func _process(delta: float) -> void:
	var theme := Session.theme
	if theme == null:
		return
	for bit in _bits:
		bit.p += bit.v * delta
		bit.v.y += 220.0 * delta
		if bit.p.y > size.y + 30.0:
			bit.p = Vector2(randf() * size.x, -20.0)
			bit.v = Vector2(randf_range(-30, 30), randf_range(60, 160))
	var confetti := get_node_or_null("Confetti")
	if confetti != null:
		confetti.queue_redraw()


func _draw_confetti() -> void:
	var theme := Session.theme
	var confetti := get_node_or_null("Confetti")
	if theme == null or confetti == null:
		return
	for bit in _bits:
		confetti.draw_circle(bit.p, float(bit.s), theme.color_of(int(bit.c)))
