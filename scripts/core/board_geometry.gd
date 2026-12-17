class_name BoardGeometry
extends RefCounted

## Standard 15×15 Ludo board.
## Coordinates are Vector2i(column, row). Row 0 is the top, column 0 is the left.
## Colours sit clockwise: red top-left, green top-right, yellow bottom-right, blue bottom-left.
##
## The main ring is 52 squares, clockwise, in the same order as layout.json.
## Index 0 is red's painted start star. Each colour walks 51 of those squares,
## counting the start star as the first: progress 0 is that star, and progress
## 50 is the cream square directly in front of its home lane. The ring square
## immediately before its own start is left for the other colours; this colour
## turns into the lane instead. Then five lane squares and the centre.
## Progress values used by the rules engine:
##   -1        base
##   0..50     this colour's track (0 is the painted start star)
##   51..55    home column, outside toward the centre
##   56        centre (home)

const TRACK_LEN := 52
const HOME_LEN := 5
const LAST_TRACK := 50
const HOME_ENTER := 51
const FINISH := 56

const COLOR_COUNT := 4
const RED := 0
const GREEN := 1
const YELLOW := 2
const BLUE := 3

const START_INDEX: Array[int] = [0, 13, 26, 39]
const STAR_INDEX: Array[int] = [8, 21, 34, 47]

## Clockwise track. Four inner corners meet diagonally; that is how a 15×15
## Ludo cross turns. Every other step is orthogonal.
const TRACK: Array[Vector2i] = [
	Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
	Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0),
	Vector2i(7, 0), Vector2i(8, 0),
	Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(8, 5),
	Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6),
	Vector2i(14, 7), Vector2i(14, 8),
	Vector2i(13, 8), Vector2i(12, 8), Vector2i(11, 8), Vector2i(10, 8), Vector2i(9, 8),
	Vector2i(8, 9), Vector2i(8, 10), Vector2i(8, 11), Vector2i(8, 12), Vector2i(8, 13), Vector2i(8, 14),
	Vector2i(7, 14), Vector2i(6, 14),
	Vector2i(6, 13), Vector2i(6, 12), Vector2i(6, 11), Vector2i(6, 10), Vector2i(6, 9),
	Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8), Vector2i(2, 8), Vector2i(1, 8), Vector2i(0, 8),
	Vector2i(0, 7), Vector2i(0, 6),
]

## Five home-column squares per colour, from the outside toward the centre.
const HOME: Array = [
	[Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7)],
	[Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4), Vector2i(7, 5)],
	[Vector2i(13, 7), Vector2i(12, 7), Vector2i(11, 7), Vector2i(10, 7), Vector2i(9, 7)],
	[Vector2i(7, 13), Vector2i(7, 12), Vector2i(7, 11), Vector2i(7, 10), Vector2i(7, 9)],
]

## Where a finished token rests inside its centre triangle.
const FINISH_ANCHOR: Array[Vector2] = [
	Vector2(6.32, 7.0),
	Vector2(7.0, 6.32),
	Vector2(7.68, 7.0),
	Vector2(7.0, 7.68),
]

## 2×2 slots inside each 6×6 yard, in cell coordinates (x = column, y = row).
const YARD: Array = [
	[Vector2(1.85, 1.85), Vector2(3.85, 1.85), Vector2(1.85, 3.85), Vector2(3.85, 3.85)],
	[Vector2(10.15, 1.85), Vector2(12.15, 1.85), Vector2(10.15, 3.85), Vector2(12.15, 3.85)],
	[Vector2(10.15, 10.15), Vector2(12.15, 10.15), Vector2(10.15, 12.15), Vector2(12.15, 12.15)],
	[Vector2(1.85, 10.15), Vector2(3.85, 10.15), Vector2(1.85, 12.15), Vector2(3.85, 12.15)],
]


static func global_index(color: int, progress: int) -> int:
	return posmod(START_INDEX[color] + progress, TRACK_LEN)


static func is_start(global_i: int) -> bool:
	return START_INDEX.has(global_i)


static func is_star(global_i: int) -> bool:
	return STAR_INDEX.has(global_i)


static func is_safe(global_i: int, safe_starts: bool, safe_stars: bool) -> bool:
	if safe_starts and is_start(global_i):
		return true
	if safe_stars and is_star(global_i):
		return true
	return false


static func is_yard_cell(cell: Vector2i) -> bool:
	var left := cell.x <= 5
	var right := cell.x >= 9
	var top := cell.y <= 5
	var bottom := cell.y >= 9
	return (left or right) and (top or bottom)


static func chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func track_cell(color: int, progress: int) -> Vector2i:
	return TRACK[global_index(color, progress)]


static func home_cell(color: int, progress: int) -> Vector2i:
	return HOME[color][progress - HOME_ENTER]


## Cell-space anchor for a token. Slot is 0..3 and only affects the yard and the centre cluster.
static func anchor(color: int, progress: int, slot: int) -> Vector2:
	if progress < 0:
		return YARD[color][slot]
	if progress <= LAST_TRACK:
		var cell := track_cell(color, progress)
		return Vector2(cell.x, cell.y)
	if progress < FINISH:
		var home := home_cell(color, progress)
		return Vector2(home.x, home.y)
	var cluster := FINISH_ANCHOR[color]
	var nudge := Vector2(float(slot % 2) - 0.5, float(slot / 2) - 0.5) * 0.42
	return cluster + nudge
