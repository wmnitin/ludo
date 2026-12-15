class_name BoardView
extends Control

signal token_pressed(seat_i: int, token_i: int)

var cell_size := 48.0
var _origin := Vector2.ZERO
var _highlight: Array[Vector2i] = []
var _selectable := {}
var _targets := {}
var pawns: Array[PawnToken] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for seat_i in 4:
		for token_i in 4:
			var pawn := PawnToken.new()
			pawn.seat_i = seat_i
			pawn.token_i = token_i
			pawn.pressed.connect(_on_pawn)
			add_child(pawn)
			pawns.append(pawn)
	resized.connect(queue_redraw)


func pawn(seat_i: int, token_i: int) -> PawnToken:
	return pawns[seat_i * 4 + token_i]


func sync(state: MatchState, selectable: Dictionary) -> void:
	_selectable = selectable
	_layout_geometry()
	var groups := {}
	for seat_i in 4:
		var seat: MatchState.Seat = state.players[seat_i]
		for token_i in 4:
			var pawn := pawn(seat_i, token_i)
			var show := seat.active
			pawn.visible = show
			if not show:
				continue
			var key := _key(seat.color, int(seat.progress[token_i]))
			if not groups.has(key):
				groups[key] = []
			groups[key].append(pawn)
	for key in groups.keys():
		var group: Array = groups[key]
		for index in group.size():
			var pawn: PawnToken = group[index]
			var seat: MatchState.Seat = state.players[pawn.seat_i]
			var center := pixel_for(seat.color, int(seat.progress[pawn.token_i]), pawn.token_i)
			center += _stack_nudge(index, group.size())
			_place(pawn, center)
			var id := "%d:%d" % [pawn.seat_i, pawn.token_i]
			pawn.selected = selectable.has(id)
			pawn.mouse_filter = Control.MOUSE_FILTER_STOP if pawn.selected else Control.MOUSE_FILTER_IGNORE
			pawn.queue_redraw()
	queue_redraw()


func show_moves(state: MatchState, moves: Array) -> void:
	var selectable := {}
	var cells: Array[Vector2i] = []
	_targets = {}
	for move in moves:
		var seat_i := int(move.seat)
		var token_i := int(move.token)
		selectable["%d:%d" % [seat_i, token_i]] = true
		var cell := _cell_for(state, move)
		cells.append(cell)
		_targets["%d,%d" % [cell.x, cell.y]] = {"seat": seat_i, "token": token_i}
	_highlight = cells
	sync(state, selectable)


func clear_moves(state: MatchState) -> void:
	_highlight = []
	_targets = {}
	sync(state, {})


func _cell_for(state: MatchState, move: Dictionary) -> Vector2i:
	var color := int(state.players[int(move.seat)].color)
	var dest := int(move.to)
	if dest < 0:
		return Vector2i(0, 0)
	if dest <= 51:
		return BoardGeometry.track_cell(color, dest)
	if dest < BoardGeometry.FINISH:
		return BoardGeometry.home_cell(color, dest)
	var anchor := BoardGeometry.FINISH_ANCHOR[color]
	return Vector2i(int(anchor.x), int(anchor.y))


func pixel_for(color: int, progress: int, slot: int) -> Vector2:
	_layout_geometry()
	var anchor := BoardGeometry.anchor(color, progress, slot)
	return _origin + Vector2(anchor.x + 0.5, anchor.y + 0.5) * cell_size


func route_pixels(color: int, from_p: int, to_p: int, slot: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if from_p < 0:
		pts.append(pixel_for(color, -1, slot))
		pts.append(pixel_for(color, 0, slot))
		return pts
	var step := from_p
	pts.append(pixel_for(color, step, slot))
	while step < to_p:
		step += 1
		pts.append(pixel_for(color, step, slot))
	return pts


func _draw() -> void:
	var theme := Session.theme
	if theme == null or size.x < 20.0:
		return
	_layout_geometry()
	# Soft contact shadow on the linen.
	for i in 5:
		var spread := 8.0 + float(i) * 5.0
		var shadow := Rect2(spread * 0.3, 16.0 + float(i) * 2.0, size.x - spread * 0.2, size.y - 8.0)
		draw_colored_polygon(WoodDraw.rounded(shadow, 36), Color(theme.walnut_deep, 0.05))
	# Thick bevelled walnut frame. The 15×15 grid sits inside it.
	var board := Rect2(Vector2.ZERO, size)
	draw_colored_polygon(WoodDraw.rounded(board.grow(3), 34), theme.walnut_deep)
	draw_colored_polygon(WoodDraw.rounded(board, 30), theme.walnut)
	var top_lip := Rect2(8, 6, size.x - 16, size.y * 0.22)
	draw_colored_polygon(WoodDraw.rounded(top_lip, 24), Color(theme.walnut_light, 0.28))
	var bottom_lip := Rect2(10, size.y - 18, size.x - 20, 12)
	draw_colored_polygon(WoodDraw.rounded(bottom_lip, 6), Color(theme.walnut_deep, 0.45))
	WoodDraw._grain(self, board, theme)
	for color in 4:
		_yard(theme, color)
	for index in BoardGeometry.TRACK.size():
		var cell: Vector2i = BoardGeometry.TRACK[index]
		var fill := theme.cream if index % 2 == 0 else theme.inlay
		var start := BoardGeometry.START_INDEX.find(index)
		if start >= 0:
			fill = theme.color_of(start).lerp(theme.cream, 0.42)
		_tile(cell, fill, theme.walnut.lerp(theme.cream_shadow, 0.35))
		if _highlight.has(cell):
			_ring(cell, theme.walnut_highlight)
		if BoardGeometry.is_star(index):
			var c := _center_of(cell)
			draw_colored_polygon(WoodDraw.star(c + Vector2(0.6, 1.0), cell_size * 0.26, cell_size * 0.11), theme.walnut_dark)
			draw_colored_polygon(WoodDraw.star(c, cell_size * 0.24, cell_size * 0.1), theme.star)
		if start >= 0:
			_arrow(cell, start, theme)
	for color in 4:
		for step in 5:
			var home: Vector2i = BoardGeometry.HOME[color][step]
			var tint: Color = theme.color_of(color).lerp(theme.cream, 0.28)
			_tile(home, tint, theme.color_of(color).darkened(0.22))
			if _highlight.has(home):
				_ring(home, theme.cream)
	_center(theme)


func _yard(theme: LudoTheme, color: int) -> void:
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]
	var origin: Vector2 = spots[color]
	var rect := Rect2(_origin + (origin + Vector2(0.55, 0.55)) * cell_size, Vector2.ONE * cell_size * 4.9)
	var col: Color = theme.color_of(color)
	draw_colored_polygon(WoodDraw.rounded(rect.grow(cell_size * 0.06), cell_size * 0.5), col.darkened(0.28))
	draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.42), col.darkened(0.08))
	var inner := rect.grow(-cell_size * 0.1)
	draw_colored_polygon(WoodDraw.rounded(inner, cell_size * 0.36), col)
	var sheen := Rect2(inner.position + Vector2(cell_size * 0.15, cell_size * 0.12), Vector2(inner.size.x * 0.7, inner.size.y * 0.28))
	draw_colored_polygon(WoodDraw.rounded(sheen, cell_size * 0.2), Color(1, 1, 1, 0.1))
	for slot in 4:
		var at := pixel_for(color, -1, slot)
		draw_circle(at + Vector2(0, cell_size * 0.04), cell_size * 0.4, Color(col.darkened(0.45), 0.95))
		draw_circle(at, cell_size * 0.36, Color(col.darkened(0.32), 1.0))
		draw_arc(at + Vector2(-cell_size * 0.06, -cell_size * 0.08), cell_size * 0.16, PI, TAU, 12, Color(1, 1, 1, 0.18), 2.0, true)


func _center(theme: LudoTheme) -> void:
	var tl := _origin + Vector2(6.2, 6.2) * cell_size
	var tr := _origin + Vector2(8.8, 6.2) * cell_size
	var br := _origin + Vector2(8.8, 8.8) * cell_size
	var bl := _origin + Vector2(6.2, 8.8) * cell_size
	var c := _origin + Vector2(7.5, 7.5) * cell_size
	_tri(tl, tr, c, theme.pawn_green)
	_tri(tr, br, c, theme.pawn_yellow)
	_tri(br, bl, c, theme.pawn_blue)
	_tri(bl, tl, c, theme.pawn_red)


func _tri(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var mid := (a + b + c) / 3.0
	var inset_a := a.lerp(mid, 0.06)
	var inset_b := b.lerp(mid, 0.06)
	var inset_c := c.lerp(mid, 0.06)
	draw_colored_polygon(PackedVector2Array([a, b, c]), color.darkened(0.28))
	draw_colored_polygon(PackedVector2Array([inset_a, inset_b, inset_c]), color)


func _tile(cell: Vector2i, fill: Color, edge: Color) -> void:
	var gap := cell_size * 0.14
	var rect := Rect2(_origin + Vector2(cell) * cell_size + Vector2(gap, gap) * 0.5, Vector2.ONE * (cell_size - gap))
	draw_colored_polygon(WoodDraw.rounded(rect.grow(1.5), cell_size * 0.16), edge)
	draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.14), fill)
	var inset := rect.grow(-1.5)
	inset.size.y *= 0.28
	draw_colored_polygon(WoodDraw.rounded(inset, cell_size * 0.08), Color(1, 1, 1, 0.18))


func _ring(cell: Vector2i, color: Color) -> void:
	draw_arc(_center_of(cell), cell_size * 0.34, 0.0, TAU, 24, color, 3.0, true)


func _arrow(cell: Vector2i, color: int, theme: LudoTheme) -> void:
	var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var dir: Vector2 = dirs[color]
	var c := _center_of(cell)
	var tip := c + dir * cell_size * 0.22
	var side := Vector2(-dir.y, dir.x) * cell_size * 0.12
	var base := c - dir * cell_size * 0.05
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(theme.cream, 0.9))


func _center_of(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


func _layout_geometry() -> void:
	var frame := size.x * 0.058
	_origin = Vector2(frame, frame)
	cell_size = (size.x - frame * 2.0) / 15.0
	var pawn_w := cell_size * 0.92
	var pawn_h := cell_size * 1.28
	for pawn in pawns:
		if pawn.size != Vector2(pawn_w, pawn_h):
			pawn.size = Vector2(pawn_w, pawn_h)
			pawn.pivot_offset = pawn.size * 0.5


func _place(pawn: PawnToken, center: Vector2) -> void:
	pawn.place_at(center)


func _stack_nudge(index: int, count: int) -> Vector2:
	if count <= 1:
		return Vector2.ZERO
	var span := cell_size * 0.22
	return Vector2((float(index) - float(count - 1) * 0.5) * span, (float(index % 2) - 0.5) * span * 0.45)


func _key(color: int, progress: int) -> String:
	return "%d:%d" % [color, progress]


func _on_pawn(seat_i: int, token_i: int) -> void:
	token_pressed.emit(seat_i, token_i)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for cell in _highlight:
			if event.position.distance_to(_center_of(cell)) <= cell_size * 0.48:
				var key := "%d,%d" % [cell.x, cell.y]
				if _targets.has(key):
					token_pressed.emit(int(_targets[key].seat), int(_targets[key].token))
					accept_event()
				return
