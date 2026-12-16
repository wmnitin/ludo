extends Node

## Settings, theme, audio, and the in-progress match. Presentation is skipped
## when the rules tests run headless.

var theme: LudoTheme
var audio: AudioBank
var settings := {}
var last_specs: Array = []
var shots := false
var _last_haptic := 0


func _ready() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	settings = {
		"sfx": true,
		"music": true,
		"speed": 1,
		"leave_base": RulesConfig.SIX_ONLY,
		"finish_mode": RulesConfig.FULL_PLACEMENT,
		"three_sixes": false,
		"emoji": true,
		"vibrate": true,
		"pass_phone": false,
		"colorblind": false,
		"seen_help": false,
	}
	_last_haptic = 0
	var saved := GameSave.read_settings()
	for key in saved.keys():
		if key == "last_specs" and typeof(saved[key]) == TYPE_ARRAY:
			last_specs = saved[key]
		elif settings.has(key):
			settings[key] = saved[key]
	if DisplayServer.get_name() == "headless":
		return
	theme = LudoTheme.cozy()
	TextureFactory.fill(theme)
	audio = AudioBank.new()
	audio.sfx_on = bool(settings.sfx)
	audio.music_on = bool(settings.music) and not shots
	add_child(audio)


func save_settings() -> void:
	var data := settings.duplicate(true)
	data["last_specs"] = last_specs.duplicate(true)
	GameSave.write_settings(data)


func rules_from_settings() -> RulesConfig:
	var rules := RulesConfig.new()
	rules.leave_base = int(settings.get("leave_base", RulesConfig.SIX_ONLY))
	rules.finish_mode = int(settings.get("finish_mode", RulesConfig.FULL_PLACEMENT))
	rules.three_sixes_forfeit = bool(settings.get("three_sixes", false))
	return rules


func pulse(kind: String) -> void:
	if not bool(settings.get("vibrate", true)):
		return
	var now := Time.get_ticks_msec()
	if kind == "bounce" and now - _last_haptic < 160:
		return
	_last_haptic = now
	match kind:
		"bounce":
			Input.vibrate_handheld(8, 0.35)
		"settle":
			Input.vibrate_handheld(20, 0.5)
		"slap":
			Input.vibrate_handheld(35, 1.0)
		"safe":
			Input.vibrate_handheld(18, 0.5)
		"hop":
			Input.vibrate_handheld(12, 0.5)
		"home":
			Input.vibrate_handheld(15, 0.6)
		"win":
			Input.vibrate_handheld(40, 0.8)
		_:
			Input.vibrate_handheld(12, 0.4)


func step_time() -> float:
	match int(settings.get("speed", 1)):
		0:
			return 0.2
		2:
			return 0.065
		_:
			return 0.115


func save_match(state: MatchState) -> void:
	if shots:
		return
	if state == null or state.phase == MatchState.PHASE_OVER:
		GameSave.clear_match()
		return
	GameSave.write_match(state)


func load_match() -> MatchState:
	return GameSave.read_match()


func has_match() -> bool:
	return GameSave.has_match()


func clear_match() -> void:
	GameSave.clear_match()


func ui_font() -> Font:
	if theme != null and theme.ui_font != null:
		return theme.ui_font
	return ThemeDB.fallback_font


func apply_font(node: Node) -> void:
	var face := ui_font()
	if node is Label:
		var label := node as Label
		label.add_theme_font_override("font", face)
		label.add_theme_constant_override("outline_size", 12)
		label.add_theme_color_override("font_outline_color", Color(0.28, 0.14, 0.07, 0.9))
	elif node is Button:
		(node as Button).add_theme_font_override("font", face)
	for child in node.get_children():
		apply_font(child)


func remember_setup(specs: Array) -> void:
	last_specs = specs.duplicate(true)
	save_settings()
