class_name BoardView
extends Control

signal token_pressed(seat_i: int, token_i: int)

## board-empty.png is 2048². The 15×15 grid starts at (154, 154) with 116px cells.
const IMAGE_PX := 2048.0
const GRID_ORIGIN := Vector2(154, 154)
const CELL_PX := 116.0
const BODY_PX := 585.0
const PAWN_WIDTH_CELLS := 0.68
const TRACK_DY := -0.06
const HOME_DY := -0.06
const YARD_DY := 0.18
const STACK_SCALE := 0.8
const DX_2: Array[float] = [-0.21, 0.21]
const DX_3: Array[float] = [-0.315, 0.0, 0.315]
const HOME_POINTS: Array[Vector2] = [
	Vector2(937, 1024),
	Vector2(1024, 937),
	Vector2(1111, 1024),
	Vector2(1024, 1111),
]
## Painted socket centres from layout.json. They sit a little inside the
## yard from the engine's fractional cell anchors, so the picture wins.
const YARD_PX: Array = [
	[Vector2(368.6, 368.6), Vector2(635.4, 368.6), Vector2(368.6, 635.4), Vector2(635.4, 635.4)],
	[Vector2(1412.6, 368.6), Vector2(1679.4, 368.6), Vector2(1412.6, 635.4), Vector2(1679.4, 635.4)],
	[Vector2(1412.6, 1412.6), Vector2(1679.4, 1412.6), Vector2(1412.6, 1679.4), Vector2(1679.4, 1679.4)],
	[Vector2(368.6, 1412.6), Vector2(635.4, 1412.6), Vector2(368.6, 1679.4), Vector2(635.4, 1679.4)],
]

var cell_size := 48.0
var _origin := Vector2.ZERO
var _board_rect := Rect2()
var _highlight: Array[Vector2i] = []
var _selectable := {}
var _targets := {}
var _tags := {}
var pawns: Array[PawnToken] = []
var _board_tex: Texture2D
var _shadow_tex: Texture2D
var _pawn_tex: Array[Texture2D] = []
var _pawn_shadow: Array[Texture2D] = []
var _hi: Control
var _table := false
var _places := {}
var _meta := {}
var _map_origin := Vector2.ZERO
var _map_scale := 1.0
var glow_color := -1
var _off_colors: Array[int] = []


func _process(_delta: float) -> void:
	if not _highlight.is_empty() or glow_color >= 0:
		queue_redraw()
		if _hi != null:
			_hi.queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = false
	_load_table()
	if _board_tex == null:
		_board_tex = load("res://assets/board3d/board-empty.png")
	_shadow_tex = load("res://assets/board3d/pawn-shadow.png")
	for color_name in ["red", "green", "yellow", "blue"]:
		var tilted := "res://assets/table/pawn-%s.png" % color_name
		if ResourceLoader.exists(tilted):
			_pawn_tex.append(load(tilted))
		else:
			_pawn_tex.append(load("res://assets/board3d/pawn-%s.png" % color_name))
		var shade := "res://assets/table/pawn-shadow-%s.png" % color_name
		if ResourceLoader.exists(shade):
			_pawn_shadow.append(load(shade))
		else:
			_pawn_shadow.append(_shadow_tex)
	for seat_i in 4:
		for token_i in 4:
			var pawn := PawnToken.new()
			pawn.seat_i = seat_i
			pawn.token_i = token_i
			pawn.shadow_tex = null
			pawn.pressed.connect(_on_pawn)
			add_child(pawn)
			pawns.append(pawn)
	_hi = Control.new()
	_hi.name = "Highlights"
	_hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hi.z_index = 60
	_hi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hi.draw.connect(_draw_highlights)
	add_child(_hi)
	resized.connect(queue_redraw)


func pawn(seat_i: int, token_i: int) -> PawnToken:
	return pawns[seat_i * 4 + token_i]


func solo_scale() -> float:
	_layout_geometry()
	if _table:
		return 1.05 * cell_size / 500.0
	return PAWN_WIDTH_CELLS * cell_size / BODY_PX


func tray_bottom() -> float:
	_layout_geometry()
	if _table and _meta.has("tray"):
		var br: Array = (_meta["tray"] as Dictionary)["br"]
		return _map(Vector2(float(br[0]), float(br[1]) + TRAY_SHIFT)).y
	return felt_rect().end.y


func felt_rect() -> Rect2:
	_layout_geometry()
	if not _table or not _meta.has("felt"):
		return Rect2(size * 0.3, size * 0.2)
	var felt: Dictionary = _meta["felt"]
	var tl: Array = felt["tl"]
	var br: Array = felt["br"]
	var shift := Vector2(0.0, TRAY_SHIFT * _map_scale)
	var a := _map(Vector2(float(tl[0]), float(tl[1]))) + shift
	var b := _map(Vector2(float(br[0]), float(br[1]))) + shift
	return Rect2(a, b - a)


func corner(which: String) -> Vector2:
	_layout_geometry()
	if _table and _meta.has("board_corners"):
		var pts: Dictionary = _meta["board_corners"]
		if pts.has(which):
			var p: Array = pts[which]
			return _map(Vector2(float(p[0]), float(p[1])))
	return size * 0.5


func _load_table() -> void:
	if not ResourceLoader.exists("res://assets/table/table.png"):
		return
	_board_tex = load("res://assets/table/table.png")
	var file := FileAccess.open("res://assets/table/places.json", FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and (parsed as Dictionary).has("cells"):
		_meta = parsed
		_places = (parsed as Dictionary)["cells"]
		_table = true
		if _meta.has("cell_span"):
			_cell_span_design = float(_meta["cell_span"])


var _cell_span_design := 48.0


func sync(state: MatchState, selectable: Dictionary) -> void:
	_selectable = selectable
	_layout_geometry()
	var groups := {}
	_off_colors.clear()
	for seat_i in 4:
		var seat: MatchState.Seat = state.players[seat_i]
		if not seat.active:
			_off_colors.append(int(seat.color))
		for token_i in 4:
			var token := pawn(seat_i, token_i)
			token.tex = _pawn_tex[seat.color]
			if seat.color < _pawn_shadow.size():
				token.shadow_tex = _pawn_shadow[seat.color]
			var show := seat.active
			token.visible = show
			if not show:
				continue
			var progress := int(seat.progress[token_i])
			var key := "yard:%d:%d" % [seat.color, token_i] if progress < 0 else _cell_key(seat.color, progress)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(token)
	for key in groups.keys():
		var group: Array = groups[key]
		group.sort_custom(func(a: PawnToken, b: PawnToken) -> bool:
			return a.seat_i * 4 + a.token_i < b.seat_i * 4 + b.token_i
		)
		var shown := _shown_tokens(group, selectable)
		var spread := _spread_for(shown.size(), group.size())
		var mul := STACK_SCALE if group.size() >= 2 else 1.0
		var hidden := {}
		for token in group:
			hidden[token] = true
		for token in shown:
			hidden[token] = false
		for index in shown.size():
			var token: PawnToken = shown[index]
			var seat: MatchState.Seat = state.players[token.seat_i]
			var anchor := _anchor_point(seat.color, int(seat.progress[token.token_i]), token.token_i, spread[index])
			token.apply_scale(solo_scale() * mul)
			token.badge_radius = cell_size * 0.4
			token.place_at(anchor)
			token.stack_count = group.size() if group.size() >= 4 and index == shown.size() - 1 else 0
			token.visible = true
			var id := "%d:%d" % [token.seat_i, token.token_i]
			token.selected = selectable.has(id)
			token.mouse_filter = Control.MOUSE_FILTER_STOP if token.selected else Control.MOUSE_FILTER_IGNORE
			token.queue_redraw()
		for token in group:
			if not bool(hidden[token]):
				continue
			var seat: MatchState.Seat = state.players[token.seat_i]
			var anchor := _anchor_point(seat.color, int(seat.progress[token.token_i]), token.token_i, 0.0)
			token.apply_scale(solo_scale())
			token.place_at(anchor)
			token.stack_count = 0
			token.selected = false
			token.visible = false
			token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sort_draw_order()
	queue_redraw()


func show_moves(state: MatchState, moves: Array) -> void:
	var selectable := {}
	var cells: Array[Vector2i] = []
	_targets = {}
	_tags = {}
	for move in moves:
		var seat_i := int(move.seat)
		var token_i := int(move.token)
		selectable["%d:%d" % [seat_i, token_i]] = true
		var cell := _cell_for(state, move)
		cells.append(cell)
		var cell_key := "%d,%d" % [cell.x, cell.y]
		if not _targets.has(cell_key):
			_targets[cell_key] = {"seat": seat_i, "token": token_i}
		var info := RulesEngine.describe(state, move)
		if int(info.get("capture_count", 0)) > 0:
			_tags[cell_key] = "CAPTURE"
		elif bool(info.get("lands_safe", false)):
			_tags[cell_key] = "SAFE"
	_highlight = cells
	sync(state, selectable)


func clear_moves(state: MatchState) -> void:
	_highlight = []
	_targets = {}
	_tags = {}
	sync(state, {})


func _cell_for(state: MatchState, move: Dictionary) -> Vector2i:
	var color := int(state.players[int(move.seat)].color)
	var dest := int(move.to)
	if dest < 0:
		return Vector2i(0, 0)
	if dest <= BoardGeometry.LAST_TRACK:
		return BoardGeometry.track_cell(color, dest)
	if dest < BoardGeometry.FINISH:
		return BoardGeometry.home_cell(color, dest)
	var anchor := BoardGeometry.FINISH_ANCHOR[color]
	return Vector2i(int(anchor.x), int(anchor.y))


func pixel_for(color: int, progress: int, slot: int) -> Vector2:
	_layout_geometry()
	return _anchor_point(color, progress, slot, 0.0)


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
	if _board_tex == null or size.x < 20.0:
		return
	_layout_geometry()
	if _table:
		_paint_table()
		_draw_off_bases()
		_draw_turn_glow()
	else:
		var drop := Rect2(_board_rect.position + Vector2(0, _board_rect.size.y * 0.012), _board_rect.size)
		draw_texture_rect(_board_tex, drop, false, Color(0, 0, 0, 0.35))
		draw_texture_rect(_board_tex, _board_rect, false)
	if not _highlight.is_empty() and _hi != null:
		_hi.queue_redraw()


## Wood behind the whole viewport, then the table, then the lower half shifted so the tray clears the tags.
func _paint_table() -> void:
	var wood := Rect2(0.0, 220.0, 1080.0, 64.0)
	var tile_h := wood.size.y * _map_scale
	var span_x := minf(_board_rect.position.x, 0.0)
	var span_w := maxf(size.x, _board_rect.end.x) - span_x
	var y := 0.0
	while y < size.y - 0.5:
		var h := minf(tile_h, size.y - y)
		var src_h := h / _map_scale
		draw_texture_rect_region(_board_tex, Rect2(span_x, y, span_w, h), Rect2(wood.position.x, wood.position.y, wood.size.x, src_h))
		y += tile_h
	draw_texture_rect(_board_tex, _board_rect, false)
	# Cover the old tray, then draw the lower wood shifted down so the tags clear the frame shadow.
	var src_y := 1348.0
	var cover_wood := Rect2(0.0, 1362.0, 1080.0, 16.0)
	var cover_tile := cover_wood.size.y * _map_scale
	var cover_top := _map(Vector2(0.0, src_y)).y
	var yy := cover_top
	while yy < size.y - 0.5:
		var hh := minf(cover_tile, size.y - yy)
		var src_hh := hh / _map_scale
		draw_texture_rect_region(_board_tex, Rect2(_board_rect.position.x, yy, _board_rect.size.x, hh), Rect2(cover_wood.position.x, cover_wood.position.y, cover_wood.size.x, src_hh))
		yy += cover_tile
	var src := Rect2(0.0, src_y, 1080.0, 1920.0 - src_y)
	var dest := _map(Vector2(0.0, src_y + TRAY_SHIFT))
	draw_texture_rect_region(_board_tex, Rect2(dest, src.size * _map_scale), src)


func _draw_off_bases() -> void:
	for color in _off_colors:
		var box := _yard_box(color)
		if box.size.x < 4.0:
			continue
		draw_colored_polygon(WoodDraw.rounded(box, 16), Color(0.46, 0.44, 0.41, 0.62))


func _draw_turn_glow() -> void:
	if glow_color < 0 or _off_colors.has(glow_color):
		return
	var box := _yard_box(glow_color)
	if box.size.x < 4.0:
		return
	var pulse := 0.62 + 0.38 * sin(float(Time.get_ticks_msec()) / 260.0)
	var cols := [Color("cc2b23"), Color("2b913d"), Color("f2b719"), Color("2860c6")]
	var tint: Color = cols[clampi(glow_color, 0, 3)]
	var outer := WoodDraw.rounded(box.grow(26.0), 22.0)
	draw_colored_polygon(outer, Color(tint.r, tint.g, tint.b, 0.22 * pulse))
	var rim := WoodDraw.rounded(box.grow(8.0), 16.0)
	draw_polyline(rim + PackedVector2Array([rim[0]]), Color(tint.r, tint.g, tint.b, 0.95), 10.0 + 4.0 * pulse, true)
	draw_colored_polygon(WoodDraw.rounded(box, 12.0), Color(tint.r, tint.g, tint.b, 0.18 + 0.1 * pulse))
	var ah := clampf(box.size.y * 0.46, 64.0, 120.0)
	var bob := sin(float(Time.get_ticks_msec()) / 170.0) * ah * 0.22
	var tip := Vector2(box.position.x + box.size.x * 0.5, box.position.y + box.size.y * 0.16 + bob)
	var wing := ah * 0.34
	var shaft := ah * 0.16
	var arrow := PackedVector2Array([
		tip + Vector2(0, ah),
		tip + Vector2(-wing, ah * 0.28),
		tip + Vector2(-shaft, ah * 0.28),
		tip + Vector2(-shaft, -ah * 0.08),
		tip + Vector2(shaft, -ah * 0.08),
		tip + Vector2(shaft, ah * 0.28),
		tip + Vector2(wing, ah * 0.28),
	])
	draw_colored_polygon(arrow, tint)
	draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(1, 1, 1, 0.85), 2.0, true)


func _draw_highlights() -> void:
	if _hi == null or _highlight.is_empty():
		return
	var font := Session.ui_font() if Session != null else ThemeDB.fallback_font
	for cell in _highlight:
		var center := _center_of(cell)
		var key := "%d,%d" % [cell.x, cell.y]
		if not _tags.has(key):
			continue
		var label := str(_tags[key])
		var font_size := maxi(18, int(cell_size * 0.34))
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pad := Vector2(10, 6)
		var box := Rect2(center + Vector2(-text_size.x * 0.5 - pad.x, -cell_size * 0.95), text_size + pad * 2.0)
		var bg := Color(0.55, 0.12, 0.08, 0.94) if label == "CAPTURE" else Color(0.08, 0.38, 0.18, 0.94)
		_hi.draw_colored_polygon(WoodDraw.rounded(box, 8), bg)
		var baseline := Vector2(box.position.x + pad.x, WoodDraw.baseline(font, font_size, box))
		_hi.draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.99, 0.96, 0.90))


## About 10% larger than the painted table, limited so the frame stays on screen.
const BOARD_ZOOM := 1.10
const SCREEN_MARGIN := 8.0
## Outermost visible pixels of the wooden frame in the table image, including the
## front face and the drop shadow under the near edge. Measured where the shadow
## returns to the table wood (top ~416, bottom shadow ~1334).
const FRAME_TOP := 419.0
const FRAME_BOTTOM := 1322.0
## Moves the baked tray down so the name tags fit between the shadow and the rim.
const TRAY_SHIFT := 110.0


func zoom() -> float:
	_layout_geometry()
	var fit := minf(size.x / 1080.0, size.y / 1920.0)
	if fit <= 0.001:
		return 1.0
	return _map_scale / fit


func base_center(color: int) -> Vector2:
	_layout_geometry()
	var sum := Vector2.ZERO
	var count := 0
	var names := ["red", "green", "yellow", "blue"]
	for slot in 4:
		var key := "yard:%s:%d" % [names[color], slot]
		if not _places.has(key):
			continue
		var p: Array = _places[key]
		sum += _map(Vector2(float(p[0]), float(p[1])))
		count += 1
	if count == 0:
		return size * 0.5
	return sum / float(count)


func relayout() -> void:
	_layout_geometry()
	queue_redraw()


func frame_y(top: bool) -> float:
	_layout_geometry()
	return _map(Vector2(0.0, FRAME_TOP if top else FRAME_BOTTOM)).y


func _layout_geometry() -> void:
	if _table:
		var left_x := 37.577293664217
		var right_x := 1042.4227023124695
		var fit := minf(size.x / 1080.0, size.y / 1920.0)
		var max_scale := (size.x - SCREEN_MARGIN * 2.0) / (right_x - left_x)
		_map_scale = minf(fit * BOARD_ZOOM, max_scale)
		var center_x := (left_x + right_x) * 0.5
		_map_origin = Vector2(size.x * 0.5 - center_x * _map_scale, (size.y - 1920.0 * _map_scale) * 0.5)
		if size.y > 1920.0 * (size.x / 1080.0) + 8.0:
			_center_group_below_header()
		else:
			_keep_tags_and_tray_on_screen()
		_board_rect = Rect2(_map_origin, Vector2(1080.0, 1920.0) * _map_scale)
		cell_size = _cell_span_design * _map_scale
		return
	var side := minf(size.x, size.y)
	_board_rect = Rect2((size.x - side) * 0.5, (size.y - side) * 0.5, side, side)
	var scale := side / IMAGE_PX
	_origin = _board_rect.position + GRID_ORIGIN * scale
	cell_size = CELL_PX * scale


var _header_bottom := -1.0
var _hint_block := 42.0


## Header bottom and hint-block height, in viewport pixels. Tall screens center the group between them.
func set_vertical_frame(header_bottom: float, hint_block: float) -> void:
	_header_bottom = header_bottom
	_hint_block = hint_block


func _center_group_below_header() -> void:
	var dp := size.x / 411.43
	var tag_h := 40.0 * dp
	var gap := 24.0 * size.x / 1080.0
	var header_bottom := _header_bottom if _header_bottom >= 0.0 else (8.0 * dp + 48.0 * dp)
	var content_top := FRAME_TOP * _map_scale - gap - tag_h
	var content_bottom := (1657.4875259399414 + TRAY_SHIFT) * _map_scale + 18.0 + _hint_block
	var slack := (size.y - header_bottom) - (content_bottom - content_top)
	var tag_top := header_bottom + maxf(slack, 0.0) * 0.5
	_map_origin.y = tag_top - content_top
	if tag_top < header_bottom:
		_map_origin.y += header_bottom - tag_top
	var hint_bottom := _map_origin.y + content_bottom
	if hint_bottom > size.y - 8.0:
		_map_origin.y -= hint_bottom - (size.y - 8.0)


func _keep_tags_and_tray_on_screen() -> void:
	var dp := size.x / 411.43
	var tag_h := 40.0 * dp
	var gap := 24.0 * size.x / 1080.0
	var header := 56.0 * dp
	var hint := 40.0 * dp
	var board_top := FRAME_TOP
	var tray_bottom := 1657.4875259399414 + TRAY_SHIFT
	var tag_top := _map_origin.y + board_top * _map_scale - gap - tag_h
	if tag_top < header:
		_map_origin.y += header - tag_top
	var tray_y := _map_origin.y + tray_bottom * _map_scale
	if tray_y + hint > size.y - 8.0:
		_map_origin.y -= tray_y + hint - (size.y - 8.0)


func _map(design: Vector2) -> Vector2:
	return _map_origin + design * _map_scale


func _place_key(color: int, progress: int, slot: int) -> String:
	if progress < 0:
		var names := ["red", "green", "yellow", "blue"]
		return "yard:%s:%d" % [names[color], slot]
	if progress <= BoardGeometry.LAST_TRACK:
		var cell := BoardGeometry.track_cell(color, progress)
		return "%d,%d" % [cell.x, cell.y]
	if progress < BoardGeometry.FINISH:
		var home := BoardGeometry.home_cell(color, progress)
		return "%d,%d" % [home.x, home.y]
	return ["c6.3,7", "c7,6.3", "c7.7,7", "c7,7.7"][color]


func _yard_box(color: int) -> Rect2:
	var min_p := Vector2(99999, 99999)
	var max_p := Vector2(-99999, -99999)
	var found := false
	for slot in 4:
		var key := "yard:%s:%d" % [["red", "green", "yellow", "blue"][color], slot]
		if not _places.has(key):
			continue
		var p: Array = _places[key]
		var at := _map(Vector2(float(p[0]), float(p[1])))
		min_p = min_p.min(at)
		max_p = max_p.max(at)
		found = true
	if not found:
		return Rect2()
	return Rect2(min_p, max_p - min_p).grow(cell_size * 0.9)


func _anchor_point(color: int, progress: int, slot: int, dx_cells: float) -> Vector2:
	if _table:
		var key := _place_key(color, progress, slot)
		if _places.has(key):
			var p: Array = _places[key]
			return _map(Vector2(float(p[0]), float(p[1]))) + Vector2(dx_cells, 0.0) * cell_size
	var center: Vector2
	var dy: float
	if progress < 0:
		var yard: Vector2 = YARD_PX[color][slot]
		center = _board_rect.position + yard * (_board_rect.size.x / IMAGE_PX)
		dy = YARD_DY
	elif progress <= BoardGeometry.LAST_TRACK:
		var cell := BoardGeometry.track_cell(color, progress)
		center = _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size
		dy = TRACK_DY
	elif progress < BoardGeometry.FINISH:
		var home := BoardGeometry.home_cell(color, progress)
		center = _origin + (Vector2(home) + Vector2(0.5, 0.5)) * cell_size
		dy = HOME_DY
	else:
		center = _board_rect.position + HOME_POINTS[color] * (_board_rect.size.x / IMAGE_PX)
		dy = HOME_DY
	return center + Vector2(dx_cells, dy) * cell_size


func _spread_for(shown: int, total: int) -> Array[float]:
	if total < 2 or shown <= 1:
		return [0.0]
	if shown == 2:
		return [DX_2[0], DX_2[1]]
	return [DX_3[0], DX_3[1], DX_3[2]]


func _shown_tokens(group: Array, selectable: Dictionary) -> Array:
	if group.size() < 4:
		return group
	var picked: Array = []
	for token in group:
		var id := "%d:%d" % [token.seat_i, token.token_i]
		if selectable.has(id):
			picked.append(token)
		if picked.size() == 2:
			break
	for token in group:
		if picked.size() == 2:
			break
		var already := false
		for have in picked:
			if have == token:
				already = true
		if not already:
			picked.append(token)
	picked.sort_custom(func(a: PawnToken, b: PawnToken) -> bool:
		return a.seat_i * 4 + a.token_i < b.seat_i * 4 + b.token_i
	)
	return picked


func _sort_draw_order() -> void:
	var ordered: Array[PawnToken] = []
	for token in pawns:
		if token.visible:
			ordered.append(token)
	ordered.sort_custom(func(a: PawnToken, b: PawnToken) -> bool:
		var pa := a.anchor_point()
		var pb := b.anchor_point()
		if absf(pa.y - pb.y) > 0.5:
			return pa.y < pb.y
		return pa.x < pb.x
	)
	for index in ordered.size():
		ordered[index].z_index = index + 1


func _cell_key(color: int, progress: int) -> String:
	var anchor := BoardGeometry.anchor(color, progress, 0)
	return "%d,%d" % [int(anchor.x), int(anchor.y)]


func _center_of(cell: Vector2i) -> Vector2:
	if _table:
		var key := "%d,%d" % [cell.x, cell.y]
		if _places.has(key):
			var p: Array = _places[key]
			return _map(Vector2(float(p[0]), float(p[1])))
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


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
