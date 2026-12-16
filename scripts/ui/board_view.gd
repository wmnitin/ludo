class_name BoardView
extends Control

signal token_pressed(seat_i: int, token_i: int)

var cell_size := 48.0
var _origin := Vector2.ZERO
var _highlight: Array[Vector2i] = []
var _selectable := {}
var _targets := {}
var pawns: Array[PawnToken] = []


func _process(_delta: float) -> void:
	if not _highlight.is_empty():
		queue_redraw()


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
	for i in 7:
		var spread := 3.0 + float(i) * 4.0
		var shadow := Rect2(spread * 0.2, 10.0 + float(i) * 2.4, size.x - spread * 0.15, size.y - 2.0)
		draw_colored_polygon(WoodDraw.rounded(shadow, 28), Color(0.12, 0.06, 0.03, 0.08))
	var side := minf(size.x, size.y)
	var board := Rect2((size.x - side) * 0.5, (size.y - side) * 0.5, side, side)
	WoodDraw.panel(self, board, side * 0.035, theme, false, Color(0.42, 0.26, 0.14, 0.38), false)
	var edge := side * 0.012
	draw_colored_polygon(WoodDraw.rounded(Rect2(board.position + Vector2(edge, edge * 0.6), Vector2(board.size.x - edge * 2.0, edge)), 3.0), Color(1, 1, 1, 0.14))
	draw_colored_polygon(WoodDraw.rounded(Rect2(board.position + Vector2(edge, board.size.y - edge * 1.6), Vector2(board.size.x - edge * 2.0, edge)), 3.0), Color(0, 0, 0, 0.22))
	for color in 4:
		_yard(theme, color)
	_field(theme)
	_center(theme)
	if not _highlight.is_empty():
		_pulse_highlights(theme)


func _yard(theme: LudoTheme, color: int) -> void:
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]
	var origin: Vector2 = spots[color]
	var pad := cell_size * 0.12
	var rect := Rect2(_origin + origin * cell_size + Vector2(pad, pad), Vector2.ONE * (cell_size * 6.0 - pad * 2.0))
	var col: Color = theme.color_of(color)
	WoodDraw.panel(self, rect, cell_size * 0.28, theme, false, Color(col.r, col.g, col.b, 0.72), false)
	var inner := rect.grow(-cell_size * 0.38)
	draw_colored_polygon(WoodDraw.rounded(inner.grow(2.0), cell_size * 0.2), Color(0.25, 0.14, 0.06, 0.35))
	draw_colored_polygon(WoodDraw.rounded(inner, cell_size * 0.18), Color("f3e4cc"))
	for slot in 4:
		var at := pixel_for(color, -1, slot)
		var hole := cell_size * 0.38
		draw_circle(at + Vector2(0, 2), hole, Color(0.45, 0.3, 0.16, 0.45))
		draw_circle(at, hole * 0.86, Color("f4e6cf"))
		draw_circle(at + Vector2(0, hole * 0.16), hole * 0.62, Color(0.62, 0.45, 0.26, 0.28))
		draw_arc(at + Vector2(0, -hole * 0.12), hole * 0.48, PI * 1.15, PI * 1.85, 14, Color(1, 1, 1, 0.45), 2.0, true)


func _field(theme: LudoTheme) -> void:
	var colors := {}
	for color in 4:
		var start_cell: Vector2i = BoardGeometry.TRACK[BoardGeometry.START_INDEX[color]]
		colors["%d,%d" % [start_cell.x, start_cell.y]] = theme.color_of(color)
		for step in 5:
			var home: Vector2i = BoardGeometry.HOME[color][step]
			colors["%d,%d" % [home.x, home.y]] = theme.color_of(color).lerp(theme.cream, 0.08)
	var groove := maxf(1.6, cell_size * 0.07)
	var groove_col := Color(theme.walnut_deep, 0.85)
	for row in 15:
		for col in 15:
			var cell := Vector2i(col, row)
			if not _on_cross(cell):
				continue
			var rect := Rect2(_origin + Vector2(cell) * cell_size, Vector2.ONE * cell_size)
			var key := "%d,%d" % [col, row]
			var fill: Color = colors[key] if colors.has(key) else theme.cream
			draw_rect(rect, fill)
			draw_rect(Rect2(rect.position + Vector2(groove, groove), Vector2(rect.size.x - groove * 2.0, groove * 0.7)), Color(1, 1, 1, 0.28))
			draw_rect(Rect2(rect.position + Vector2(groove, rect.size.y - groove * 1.5), Vector2(rect.size.x - groove * 2.0, groove * 0.55)), Color(0, 0, 0, 0.1))
			if col < 14 and _on_cross(Vector2i(col + 1, row)):
				draw_rect(Rect2(rect.end.x - groove * 0.5, rect.position.y, groove, rect.size.y), groove_col)
			if row < 14 and _on_cross(Vector2i(col, row + 1)):
				draw_rect(Rect2(rect.position.x, rect.end.y - groove * 0.5, rect.size.x, groove), groove_col)
	for index in BoardGeometry.TRACK.size():
		var cell: Vector2i = BoardGeometry.TRACK[index]
		var start := BoardGeometry.START_INDEX.find(index)
		if start >= 0:
			_mark_star(_center_of(cell), cell_size * 0.34, Color("fffdf8"), Color(1, 1, 1, 0.0))
		elif BoardGeometry.is_star(index):
			_mark_star(_center_of(cell), cell_size * 0.32, Color(theme.walnut_deep, 0.72), Color(theme.cream, 0.55))


func _on_cross(cell: Vector2i) -> bool:
	var yard_x := cell.x < 6 or cell.x > 8
	var yard_y := cell.y < 6 or cell.y > 8
	return not (yard_x and yard_y)


func _pulse_highlights(theme: LudoTheme) -> void:
	var alpha := 0.16 + 0.1 * sin(float(Time.get_ticks_msec()) / 220.0)
	for cell in _highlight:
		var rect := Rect2(_origin + Vector2(cell) * cell_size, Vector2.ONE * cell_size).grow(-cell_size * 0.12)
		draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.18), Color(theme.cream, alpha))


func _center(theme: LudoTheme) -> void:
	var box := Rect2(_origin + Vector2(6, 6) * cell_size, Vector2.ONE * cell_size * 3.0)
	draw_rect(box.grow(2.0), Color(0.2, 0.1, 0.05, 0.35))
	var inset := cell_size * 0.08
	var tl := _origin + Vector2(6, 6) * cell_size + Vector2(inset, inset)
	var tr := _origin + Vector2(9, 6) * cell_size + Vector2(-inset, inset)
	var br := _origin + Vector2(9, 9) * cell_size + Vector2(-inset, -inset)
	var bl := _origin + Vector2(6, 9) * cell_size + Vector2(inset, -inset)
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
	var side := minf(size.x, size.y)
	var frame := side * 0.028
	_origin = Vector2((size.x - side) * 0.5 + frame, (size.y - side) * 0.5 + frame)
	cell_size = (side - frame * 2.0) / 15.0
	var pawn_w := cell_size * 0.64
	var pawn_h := cell_size * 0.92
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
