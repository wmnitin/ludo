class_name GameSave
extends RefCounted

const MATCH_PATH := "user://ludo_match.json"
const SETTINGS_PATH := "user://ludo_settings.json"


static func write_match(state: MatchState) -> void:
	var file := FileAccess.open(MATCH_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the match: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(state.to_dict()))


static func read_match() -> MatchState:
	if not FileAccess.file_exists(MATCH_PATH):
		return null
	var text := FileAccess.get_file_as_string(MATCH_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		clear_match()
		return null
	var state := MatchState.from_dict(parsed)
	if state == null or state.players.size() != 4:
		clear_match()
		return null
	if RulesEngine.check_invariants(state) != "":
		clear_match()
		return null
	return state


static func has_match() -> bool:
	return FileAccess.file_exists(MATCH_PATH)


static func clear_match() -> void:
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("ludo_match.json"):
		dir.remove("ludo_match.json")


static func write_settings(data: Dictionary) -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))


static func read_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
