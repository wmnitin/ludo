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
	var shadow := Rect2(10, 14, size.x - 8, size.y - 8)
	draw_colored_polygon(WoodDraw.rounded(shadow, 28), Color(theme.walnut_deep, 0.25))
	WoodDraw.panel(self, Rect2(Vector2.ZERO, size), 26, theme, false)
	for color in 4:
		_yard(theme, color)
	for index in BoardGeometry.TRACK.size():
		var cell: Vector2i = BoardGeometry.TRACK[index]
		var fill := theme.cream if index % 2 == 0 else theme.inlay
		var start := BoardGeometry.START_INDEX.find(index)
		if start >= 0:
			fill = theme.color_of(start).lerp(theme.cream, 0.25)
		_tile(cell, fill, theme.cream_shadow)
		if _highlight.has(cell):
			_ring(cell, theme.walnut_highlight)
		if BoardGeometry.is_star(index):
			var c := _center_of(cell)
			draw_colored_polygon(WoodDraw.star(c, cell_size * 0.28, cell_size * 0.12), theme.star)
		if start >= 0:
			_arrow(cell, start, theme)
	for color in 4:
		for step in 5:
			var home: Vector2i = BoardGeometry.HOME[color][step]
			var tint: Color = theme.color_of(color).lerp(theme.cream, 0.35)
			_tile(home, tint, theme.color_of(color).darkened(0.15))
			if _highlight.has(home):
				_ring(home, theme.cream)
	_center(theme)


func _yard(theme: LudoTheme, color: int) -> void:
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]
	var origin: Vector2 = spots[color]
	var rect := Rect2(_origin + (origin + Vector2(0.45, 0.45)) * cell_size, Vector2.ONE * cell_size * 5.1)
	var col: Color = theme.color_of(color)
	draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.45), col.darkened(0.08))
	var inner := rect.grow(-cell_size * 0.12)
	draw_colored_polygon(WoodDraw.rounded(inner, cell_size * 0.38), col)
	for slot in 4:
		var at := pixel_for(color, -1, slot)
		draw_circle(at, cell_size * 0.42, Color(col.darkened(0.28), 0.55))


func _center(theme: LudoTheme) -> void:
	var tl := _origin + Vector2(6.15, 6.15) * cell_size
	var tr := _origin + Vector2(8.85, 6.15) * cell_size
	var br := _origin + Vector2(8.85, 8.85) * cell_size
	var bl := _origin + Vector2(6.15, 8.85) * cell_size
	var c := _origin + Vector2(7.5, 7.5) * cell_size
	draw_colored_polygon(PackedVector2Array([tl, tr, c]), theme.pawn_green)
	draw_colored_polygon(PackedVector2Array([tr, br, c]), theme.pawn_yellow)
	draw_colored_polygon(PackedVector2Array([br, bl, c]), theme.pawn_blue)
	draw_colored_polygon(PackedVector2Array([bl, tl, c]), theme.pawn_red)


func _tile(cell: Vector2i, fill: Color, edge: Color) -> void:
	var gap := cell_size * 0.1
	var rect := Rect2(_origin + Vector2(cell) * cell_size + Vector2(gap, gap) * 0.5, Vector2.ONE * (cell_size - gap))
	var back := rect.grow(1.0)
	draw_colored_polygon(WoodDraw.rounded(back, cell_size * 0.12), edge)
	draw_colored_polygon(WoodDraw.rounded(rect, cell_size * 0.1), fill)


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
	var frame := size.x * 0.03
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
