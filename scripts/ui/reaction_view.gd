class_name ReactionView
extends Control

## Cartoon reaction on the classic pawn, played from Blender frame strips
## in the dice spot. Tap skips it. A cut shows the attacker slapping and
## the victim crying together.

signal finished

const COLORS: Array[String] = ["red", "green", "yellow", "blue"]
const FRAME_COUNT := {
	"slap": 8,
	"cry": 8,
	"dance": 8,
	"safe": 6,
	"hop": 6,
	"win": 8,
}

var _kind := ""
var _color_i := 0
var _other_i := -1
var _t := 0.0
var _playing := false
var _generation := 0
var _strips := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func play(kind: String, color_i: int, other_i: int = -1) -> void:
	_generation += 1
	var gen := _generation
	_kind = kind
	_color_i = clampi(color_i, 0, 3)
	_other_i = other_i
	_t = 0.0
	_playing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var limit := 2.25
	while _playing and _t < limit and gen == _generation:
		_t += get_process_delta_time()
		queue_redraw()
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
	if gen == _generation and _playing:
		_end()


func skip() -> void:
	if _playing:
		_end()


func _end() -> void:
	_playing = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		skip()
		accept_event()


func _strip(color_i: int, kind: String) -> Texture2D:
	var key := "%d:%s" % [color_i, kind]
	if _strips.has(key):
		return _strips[key]
	var path := "res://assets/reactions/%s-%s.webp" % [COLORS[clampi(color_i, 0, 3)], kind]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_strips[key] = tex
	return tex


func _draw() -> void:
	if not _playing:
		return
	if _kind == "cut":
		var gap := size.x * 0.02
		var half := (size.x - gap) * 0.5
		_blit(_strip(_color_i, "slap"), "slap", Rect2(0, 0, half, size.y))
		var victim := _other_i if _other_i >= 0 else _color_i
		_blit(_strip(victim, "cry"), "cry", Rect2(half + gap, 0, half, size.y))
		return
	var strip_kind := _kind
	if not FRAME_COUNT.has(strip_kind):
		strip_kind = "dance"
	_blit(_strip(_color_i, strip_kind), strip_kind, Rect2(Vector2.ZERO, size))


func _blit(tex: Texture2D, kind: String, dest: Rect2) -> void:
	if tex == null:
		return
	var count := int(FRAME_COUNT.get(kind, 8))
	var fw := float(tex.get_width()) / float(count)
	var frame := clampi(int(_t / 2.25 * float(count)), 0, count - 1)
	var src := Rect2(frame * fw, 0, fw, tex.get_height())
	draw_texture_rect_region(tex, dest, src, Color.WHITE, false)
