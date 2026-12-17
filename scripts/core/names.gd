class_name Names
extends RefCounted

## Human first names for seats. Computer players use these too, and the UI
## always adds a visible "Computer" label so they are not presented as people
## you are playing online.

const DEFAULTS: Array[String] = ["Red", "Green", "Yellow", "Blue"]

const POOL: Array[String] = [
	"Mia", "Leo", "Finn", "Zoe",
	"Aria", "Noah", "Luna", "Owen",
	"Ivy", "Theo", "Maya", "Eli",
	"Nora", "Sam", "Ruby", "Jack",
	"Cora", "Ben", "Iris", "Cole",
]


static func default_for(seat: int) -> String:
	return DEFAULTS[posmod(seat, DEFAULTS.size())]


static func cycle(current: String, step: int) -> String:
	var idx := POOL.find(current)
	if idx < 0:
		idx = 0
	return POOL[posmod(idx + step, POOL.size())]
