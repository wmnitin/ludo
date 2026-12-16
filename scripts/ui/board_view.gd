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
			var progress := int(seat.progress[token_i])
			var key := "yard:%d:%d" % [seat.color, token_i] if progress < 0 else _cell_key(seat.color, progress)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(pawn)
	for key in groups.keys():
		var group: Array = groups[key]
		var same_color := true
		var first_color := int(state.players[group[0].seat_i].color)
		for pawn in group:
			if int(state.players[pawn.seat_i].color) != first_color:
				same_color = false
		var stacked := same_color and group.size() >= 2 and not str(key).begins_with("yard")
		var shown: PawnToken = group[0]
		if stacked:
			for pawn in group:
				var id := "%d:%d" % [pawn.seat_i, pawn.token_i]
				if selectable.has(id):
					shown = pawn
		for index in group.size():
			var pawn: PawnToken = group[index]
			var seat: MatchState.Seat = state.players[pawn.seat_i]
			var center := pixel_for(seat.color, int(seat.progress[pawn.token_i]), pawn.token_i)
			if stacked:
				pawn.visible = pawn == shown
				pawn.stack_count = group.size() if pawn == shown else 0
			else:
				pawn.visible = true
				pawn.stack_count = 0
				center += _stack_nudge(index, group.size())
			_place(pawn, center)
			var id := "%d:%d" % [pawn.seat_i, pawn.token_i]
			pawn.selected = selectable.has(id)
			pawn.mouse_filter = Control.MOUSE_FILTER_STOP if pawn.selected and pawn.visible else Control.MOUSE_FILTER_IGNORE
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
		var cell_key := "%d,%d" % [cell.x, cell.y]
		if not _targets.has(cell_key):
			_targets[cell_key] = {"seat": seat_i, "token": token_i}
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
	for i in 6:
		var spread := 4.0 + float(i) * 5.0
		var shadow := Rect2(spread * 0.35, 14.0 + float(i) * 3.0, size.x - spread * 0.2, size.y - 4.0)
		draw_colored_polygon(WoodDraw.rounded(shadow, 36), Color(0.15, 0.08, 0.04, 0.07))
	var board := Rect2(Vector2.ZERO, size)
	WoodDraw.panel(self, board, 28, theme, false, Color(0.28, 0.15, 0.08, 0.62))
	for color in 4:
		_yard(theme, color)
	for index in BoardGeometry.TRACK.size():
		var cell: Vector2i = BoardGeometry.TRACK[index]
		var start := BoardGeometry.START_INDEX.find(index)
		var fill := theme.cream if index % 2 == 0 else Color("f3ead8")
		if start >= 0:
			fill = theme.color_of(start).lerp(theme.cream, 0.18)
		_tile(cell, fill, theme.walnut_deep)
		if start >= 0:
			_mark_star(_center_of(cell), cell_size * 0.22, Color("fff8ee"), Color(1, 1, 1, 0.0))
		elif BoardGeometry.is_star(index):
			_mark_star(_center_of(cell), cell_size * 0.16, theme.walnut_deep, Color(theme.cream, 0.35))
		if _highlight.has(cell):
			_ring(cell, theme.cream)
	for color in 4:
		for step in 5:
			var home: Vector2i = BoardGeometry.HOME[color][step]
			var tint: Color = theme.color_of(color).lerp(theme.cream, 0.12)
			_tile(home, tint, theme.color_of(color).darkened(0.35))
			if _highlight.has(home):
				_ring(home, theme.cream)
	_center(theme)


func _yard(theme: LudoTheme, color: int) -> void:
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]
	var origin: Vector2 = spots[color]
	var rect := Rect2(_origin + (origin + Vector2(0.42, 0.42)) * cell_size, Vector2.ONE * cell_size * 5.16)
	var col: Color = theme.color_of(color)
	WoodDraw.panel(self, rect, cell_size * 0.38, theme, false, Color(col.r, col.g, col.b, 0.78))
	var inner := rect.grow(-cell_size * 0.42)
	draw_colored_polygon(WoodDraw.rounded(inner.grow(cell_size * 0.06), cell_size * 0.28), Color(0, 0, 0, 0.28))
	WoodDraw.panel(self, inner, cell_size * 0.26, theme, false, Color(1.05, 0.96, 0.84, 0.22))
	for slot in 4:
		var at := pixel_for(color, -1, slot)
		var hole := cell_size * 0.34
		draw_circle(at + Vector2(0, hole * 0.12), hole * 1.05, Color(0, 0, 0, 0.28))
		draw_circle(at, hole, Color(col.darkened(0.55), 1.0))
		draw_circle(at + Vector2(0, hole * 0.08), hole * 0.72, Color(0.22, 0.12, 0.06, 0.55))
		draw_arc(at + Vector2(-hole * 0.05, -hole * 0.22), hole * 0.42, PI * 1.1, PI * 1.9, 12, Color(1, 1, 1, 0.28), 2.0, true)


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
	var gap := cell_size * 0.16
	var rect := Rect2(_origin + Vector2(cell) * cell_size + Vector2(gap, gap) * 0.5, Vector2.ONE * (cell_size - gap))
	draw_colored_polygon(WoodDraw.rounded(rect.grow(1.2), cell_size * 0.12), edge)
	draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.1), fill)
	var lip := Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, rect.size.y * 0.22))
	draw_colored_polygon(WoodDraw.rounded(lip, 3.0), Color(1, 1, 1, 0.22))
	var foot := Rect2(rect.position + Vector2(3, rect.size.y - 4), Vector2(rect.size.x - 6, 3))
	draw_colored_polygon(WoodDraw.rounded(foot, 2.0), Color(0, 0, 0, 0.12))


func _mark_star(center: Vector2, radius: float, fill: Color, edge: Color) -> void:
	if edge.a > 0.0:
		draw_colored_polygon(WoodDraw.star(center + Vector2(0.6, 1.0), radius * 1.05, radius * 0.42), edge)
	draw_colored_polygon(WoodDraw.star(center, radius, radius * 0.4), fill)


func _ring(cell: Vector2i, color: Color) -> void:
	draw_arc(_center_of(cell), cell_size * 0.28, 0.0, TAU, 24, color, 2.0, true)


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
	var pawn_w := cell_size * 0.58
	var pawn_h := cell_size * 0.86
	for pawn in pawns:
		if pawn.size != Vector2(pawn_w, pawn_h):
			pawn.size = Vector2(pawn_w, pawn_h)
			pawn.pivot_offset = Vector2(pawn_w * 0.5, pawn_h * 0.92)


func _place(pawn: PawnToken, center: Vector2) -> void:
	pawn.place_at(center)


func _stack_nudge(index: int, count: int) -> Vector2:
	if count <= 1:
		return Vector2.ZERO
	var span := cell_size * 0.16
	return Vector2((float(index) - float(count - 1) * 0.5) * span, (float(index % 2) - 0.5) * span * 0.35)


func _cell_key(color: int, progress: int) -> String:
	var anchor := BoardGeometry.anchor(color, progress, 0)
	return "%d,%d" % [int(anchor.x), int(anchor.y)]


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
