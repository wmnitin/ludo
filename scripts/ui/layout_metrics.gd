class_name LayoutMetrics
extends RefCounted

## Portrait layout for the match screen. Works for 16:9 and taller 19.5:9
## phones, and shrinks the board before it collides with the dice.


static func compute(vp: Vector2, inset: Vector4) -> Dictionary:
	var left := maxf(inset.x, 16.0)
	var top := maxf(inset.y, 12.0)
	var right := maxf(inset.z, 16.0)
	var bottom := maxf(inset.w, 18.0)
	var width := maxf(120.0, vp.x - left - right)
	var header_h := clampf(vp.y * 0.052, 60.0, 88.0)
	var top_h := clampf(vp.y * 0.085, 104.0, 148.0)
	var bottom_h := clampf(vp.y * 0.155, 160.0, 230.0)
	var gap := 10.0
	var y := top
	var header := Rect2(left, y, width, header_h)
	y += header_h + 6.0
	var top_cards := Rect2(left, y, width, top_h)
	y += top_h + gap
	var limit := vp.y - bottom - bottom_h - gap
	var avail := limit - y
	if avail < width * 0.7:
		header_h = 56.0
		top_h = 96.0
		bottom_h = 148.0
		y = top
		header = Rect2(left, y, width, header_h)
		y += header_h + 4.0
		top_cards = Rect2(left, y, width, top_h)
		y += top_h + gap
		limit = vp.y - bottom - bottom_h - gap
		avail = limit - y
	var board_size := minf(width, maxf(avail, 200.0))
	var slack := maxf(0.0, avail - board_size)
	var board := Rect2(left + (width - board_size) * 0.5, y + slack * 0.25, board_size, board_size)
	var bottom_rect := Rect2(left, board.end.y + gap, width, bottom_h)
	if bottom_rect.end.y > vp.y - bottom:
		bottom_rect.position.y = maxf(board.end.y + 4.0, vp.y - bottom - bottom_h)
	var dice := Vector2(vp.x * 0.5, bottom_rect.position.y + bottom_rect.size.y * 0.46)
	return {
		"header": header,
		"top_cards": top_cards,
		"board": board,
		"bottom": bottom_rect,
		"dice": dice,
	}
