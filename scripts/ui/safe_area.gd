class_name SafeArea
extends RefCounted

## Screen cutout and gesture insets, expressed in viewport coordinates.
## A small minimum keeps controls off the physical edge on devices that
## report no inset.


static func insets(node: Node) -> Vector4:
	var vp := node.get_viewport().get_visible_rect().size
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if screen.x > 1.0 and screen.y > 1.0 and safe.size.x > 0.0:
		var sx := vp.x / screen.x
		var sy := vp.y / screen.y
		left = float(safe.position.x) * sx
		top = float(safe.position.y) * sy
		right = maxf(0.0, screen.x - float(safe.end.x)) * sx
		bottom = maxf(0.0, screen.y - float(safe.end.y)) * sy
	return Vector4(maxf(left, 18.0), maxf(top, 14.0), maxf(right, 18.0), maxf(bottom, 22.0))
