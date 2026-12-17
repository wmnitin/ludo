class_name ReactionView
extends Control

## Small emoji speech bubbles. They pop, hold, and fade without taking taps
## or waiting for the match to continue.

const LIFE := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 20


func show_at(kind: String, at: Vector2) -> void:
	var bubble := EmojiBubble.new()
	bubble.kind = kind
	bubble.position = at - Vector2(EmojiBubble.WIDTH * 0.5, EmojiBubble.HEIGHT)
	add_child(bubble)


class EmojiBubble:
	extends Control

	const WIDTH := 112.0
	const HEIGHT := 104.0

	var kind := "dice"
	var age := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(WIDTH, HEIGHT)
		pivot_offset = Vector2(WIDTH * 0.5, HEIGHT * 0.46)

	func _process(delta: float) -> void:
		age += delta
		queue_redraw()
		if age >= LIFE:
			queue_free()

	func _scale_now() -> float:
		if age < 0.16:
			return lerpf(0.6, 1.08, 1.0 - pow(1.0 - age / 0.16, 3.0))
		if age < 0.28:
			return lerpf(1.08, 1.0, (age - 0.16) / 0.12)
		return 1.0

	func _alpha_now() -> float:
		if age < 0.72:
			return 1.0
		return clampf(1.0 - (age - 0.72) / 0.28, 0.0, 1.0)

	func _draw() -> void:
		var alpha := _alpha_now()
		if alpha <= 0.01:
			return
		var s := _scale_now()
		draw_set_transform(pivot_offset, 0.0, Vector2(s, s))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Draw in bubble space, then the transform above doesn't stick across calls
		# unless we draw inside the transformed matrix. Godot applies the last set.
		draw_set_transform(pivot_offset * (1.0 - s), 0.0, Vector2(s, s))
		var tint := Color(1, 1, 1, alpha)
		_draw_bubble(tint)
		_draw_icon(kind, Rect2(22, 14, 68, 62), alpha)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_bubble(tint: Color) -> void:
		var body := Rect2(6, 4, WIDTH - 12, 74)
		var shadow := body
		shadow.position += Vector2(0, 3)
		draw_colored_polygon(WoodDraw.rounded(shadow, 28), Color(0.25, 0.16, 0.1, 0.18 * tint.a))
		draw_colored_polygon(WoodDraw.rounded(body, 28), Color(1, 1, 1, tint.a))
		draw_polyline(WoodDraw.rounded(body.grow(-1.2), 26), Color(0.85, 0.78, 0.7, tint.a), 2.0, true)
		var tip := Vector2(WIDTH * 0.5, HEIGHT - 4)
		var tail := PackedVector2Array([
			Vector2(WIDTH * 0.5 - 12, body.end.y - 2),
			Vector2(WIDTH * 0.5 + 12, body.end.y - 2),
			tip,
		])
		draw_colored_polygon(tail, Color(1, 1, 1, tint.a))

	func _draw_icon(which: String, rect: Rect2, alpha: float) -> void:
		var c := rect.get_center()
		match which:
			"dice":
				var die := Rect2(c - Vector2(22, 22), Vector2(44, 44))
				draw_colored_polygon(WoodDraw.rounded(die, 8), Color(0.98, 0.96, 0.92, alpha))
				draw_polyline(WoodDraw.rounded(die, 8), Color(0.35, 0.22, 0.14, alpha), 2.5, true)
				for spot in [Vector2(-10, -10), Vector2(10, -10), Vector2(0, 0), Vector2(-10, 10), Vector2(10, 10)]:
					draw_circle(c + spot, 3.4, Color(0.75, 0.18, 0.16, alpha))
			"rocket":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -26), c + Vector2(16, 8), c + Vector2(8, 8),
					c + Vector2(8, 18), c + Vector2(-8, 18), c + Vector2(-8, 8), c + Vector2(-16, 8),
				]), Color(0.9, 0.28, 0.22, alpha))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-8, 16), c + Vector2(0, 28), c + Vector2(8, 16),
				]), Color(0.98, 0.72, 0.2, alpha))
				draw_circle(c + Vector2(0, -4), 6, Color(0.45, 0.75, 0.95, alpha))
			"star":
				_star(c, 26, 11, Color(0.97, 0.78, 0.18, alpha))
			"home":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -24), c + Vector2(26, 0), c + Vector2(-26, 0),
				]), Color(0.84, 0.28, 0.22, alpha))
				draw_colored_polygon(WoodDraw.rounded(Rect2(c + Vector2(-16, -2), Vector2(32, 26)), 3), Color(0.98, 0.94, 0.86, alpha))
				draw_colored_polygon(WoodDraw.rounded(Rect2(c + Vector2(-6, 8), Vector2(12, 16)), 2), Color(0.55, 0.34, 0.2, alpha))
			"devil":
				draw_circle(c + Vector2(0, 4), 20, Color(0.62, 0.22, 0.72, alpha))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-16, -6), c + Vector2(-8, -22), c + Vector2(-2, -8),
				]), Color(0.45, 0.12, 0.5, alpha))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(16, -6), c + Vector2(8, -22), c + Vector2(2, -8),
				]), Color(0.45, 0.12, 0.5, alpha))
				draw_circle(c + Vector2(-7, 1), 3.2, Color(0.15, 0.05, 0.12, alpha))
				draw_circle(c + Vector2(7, 1), 3.2, Color(0.15, 0.05, 0.12, alpha))
				draw_arc(c + Vector2(0, 8), 8, 0.15, PI - 0.15, 12, Color(0.15, 0.05, 0.12, alpha), 2.4, true)
			"cry":
				draw_circle(c + Vector2(0, 2), 20, Color(0.98, 0.86, 0.35, alpha))
				draw_circle(c + Vector2(-7, -1), 3.0, Color(0.25, 0.16, 0.08, alpha))
				draw_circle(c + Vector2(7, -1), 3.0, Color(0.25, 0.16, 0.08, alpha))
				draw_arc(c + Vector2(0, 10), 7, PI + 0.4, TAU - 0.4, 10, Color(0.25, 0.16, 0.08, alpha), 2.2, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-12, 6), c + Vector2(-18, 22), c + Vector2(-6, 14),
				]), Color(0.35, 0.65, 0.95, alpha))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(12, 8), c + Vector2(20, 24), c + Vector2(6, 16),
				]), Color(0.35, 0.65, 0.95, alpha))
			"trophy":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(12, 6), c + Vector2(-12, 6),
				]), Color(0.93, 0.74, 0.22, alpha))
				draw_arc(c + Vector2(-16, -8), 8, PI * 0.5, PI * 1.5, 10, Color(0.93, 0.74, 0.22, alpha), 3.5, true)
				draw_arc(c + Vector2(16, -8), 8, -PI * 0.5, PI * 0.5, 10, Color(0.93, 0.74, 0.22, alpha), 3.5, true)
				draw_rect(Rect2(c + Vector2(-4, 6), Vector2(8, 10)), Color(0.72, 0.52, 0.14, alpha))
				draw_colored_polygon(WoodDraw.rounded(Rect2(c + Vector2(-14, 16), Vector2(28, 8)), 3), Color(0.85, 0.64, 0.18, alpha))
			_:
				draw_circle(c, 16, Color(0.9, 0.75, 0.3, alpha))

	func _star(c: Vector2, outer: float, inner: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var radius := outer if i % 2 == 0 else inner
			var a := -PI * 0.5 + float(i) * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * radius)
		draw_colored_polygon(pts, color)
