class_name RulesConfig
extends Resource

## Every house rule lives here. The rules engine reads this object and nothing else.

const SIX_ONLY := 0
const ONE_OR_SIX := 1
const FIRST_WINS := 0
const FULL_PLACEMENT := 1

## SIX_ONLY (default): a token leaves base only on a 6.
## ONE_OR_SIX: a token leaves base on a 1 or a 6.
@export var leave_base: int = SIX_ONLY

## FULL_PLACEMENT (default): after someone gets all four tokens home, play
## continues for 2nd and 3rd. The last player still out is placed last.
## FIRST_WINS: the match ends as soon as one player gets all four home.
@export var finish_mode: int = FULL_PLACEMENT

@export var extra_roll_on_six: bool = true
@export var extra_roll_on_capture: bool = true
@export var extra_roll_on_home: bool = true

## Off by default. The owner did not want three sixes in a row to cancel the turn.
@export var three_sixes_forfeit: bool = false

@export var safe_starts: bool = true
@export var safe_stars: bool = true

## A token needs the exact roll to enter the centre. A larger roll is not a move.
@export var exact_to_home: bool = true

## Landing on an opponent on a non-safe square sends every opposing token on
## that square back to base. Own tokens may share a square (no blocking).
@export var capture_all_on_square: bool = true
@export var allow_stacking: bool = true


func can_leave(roll: int) -> bool:
	if leave_base == ONE_OR_SIX:
		return roll == 1 or roll == 6
	return roll == 6


func duplicate_rules() -> RulesConfig:
	var copy := RulesConfig.new()
	copy.leave_base = leave_base
	copy.finish_mode = finish_mode
	copy.extra_roll_on_six = extra_roll_on_six
	copy.extra_roll_on_capture = extra_roll_on_capture
	copy.extra_roll_on_home = extra_roll_on_home
	copy.three_sixes_forfeit = three_sixes_forfeit
	copy.safe_starts = safe_starts
	copy.safe_stars = safe_stars
	copy.exact_to_home = exact_to_home
	copy.capture_all_on_square = capture_all_on_square
	copy.allow_stacking = allow_stacking
	return copy


func to_dict() -> Dictionary:
	return {
		"leave_base": leave_base,
		"finish_mode": finish_mode,
		"extra_roll_on_six": extra_roll_on_six,
		"extra_roll_on_capture": extra_roll_on_capture,
		"extra_roll_on_home": extra_roll_on_home,
		"three_sixes_forfeit": three_sixes_forfeit,
		"safe_starts": safe_starts,
		"safe_stars": safe_stars,
		"exact_to_home": exact_to_home,
		"capture_all_on_square": capture_all_on_square,
		"allow_stacking": allow_stacking,
	}


static func from_dict(d: Dictionary) -> RulesConfig:
	var rules := RulesConfig.new()
	rules.leave_base = int(d.get("leave_base", SIX_ONLY))
	rules.finish_mode = int(d.get("finish_mode", FULL_PLACEMENT))
	rules.extra_roll_on_six = bool(d.get("extra_roll_on_six", true))
	rules.extra_roll_on_capture = bool(d.get("extra_roll_on_capture", true))
	rules.extra_roll_on_home = bool(d.get("extra_roll_on_home", true))
	rules.three_sixes_forfeit = bool(d.get("three_sixes_forfeit", false))
	rules.safe_starts = bool(d.get("safe_starts", true))
	rules.safe_stars = bool(d.get("safe_stars", true))
	rules.exact_to_home = bool(d.get("exact_to_home", true))
	rules.capture_all_on_square = bool(d.get("capture_all_on_square", true))
	rules.allow_stacking = bool(d.get("allow_stacking", true))
	return rules
