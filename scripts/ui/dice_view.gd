class_name DiceView
extends Control

## Ivory die with pips in the current player's colour. The tumble is a thrown
## rigid bounce across the felt: several hops, a slide, then a flat settle on
## the rolled face. The viewport is opaque felt so the phone renderer always
## shows the motion, and this control does not let the 3D viewport eat taps.

signal roll_requested
signal bounced

var face := 1
var armed := false
var record_clip := true
var turn_color := Color("cc2b23")
var _spinning := false
var _die: Node3D
var _shadow: MeshInstance3D
var _pip_mat: StandardMaterial3D
var _vp: SubViewport
var _cue := 0.0
var _frame_i := 0
var _takes := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SubViewportContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.stretch = true
	add_child(box)
	_vp = SubViewport.new()
	_vp.transparent_bg = false
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.size = Vector2i(640, 360)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(_vp)
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0.286, 0.408, 0.298)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.95, 0.92, 0.84)
	world.ambient_light_energy = 0.55
	env.environment = world
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 28, 0)
	key.light_energy = 1.6
	_vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, 160, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.8, 0.88, 1)
	_vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 20
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.08, 2.8, 1.4), Vector3(0, 0.28, 0))
	_shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.95, 0.62)
	_shadow.mesh = quad
	var shade := StandardMaterial3D.new()
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_color = Color(0, 0, 0, 0.42)
	shade.albedo_texture = _soft_shadow_tex()
	shade.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_shadow.material_override = shade
	_shadow.rotation_degrees = Vector3(-90, 0, 0)
	_shadow.position = Vector3(0.05, 0.02, 0)
	_vp.add_child(_shadow)
	_die = Node3D.new()
	_vp.add_child(_die)
	_build_die()
	_apply_face(1)


func show_face(value: int) -> void:
	_apply_face(value)


func set_turn_color(color: Color) -> void:
	turn_color = color
	if _pip_mat != null:
		_pip_mat.albedo_color = color
		_pip_mat.emission = color
	queue_redraw()


func _build_die() -> void:
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color(0.93, 0.88, 0.76)
	ivory.roughness = 0.48
	ivory.metallic_specular = 0.35
	ivory.clearcoat_enabled = true
	ivory.clearcoat = 0.22
	ivory.clearcoat_roughness = 0.35
	_pip_mat = StandardMaterial3D.new()
	_pip_mat.albedo_color = turn_color
	_pip_mat.roughness = 0.72
	_pip_mat.emission_enabled = false
	var packed: PackedScene = load("res://assets/dice/ivory.glb")
	if packed == null:
		packed = load("res://assets/dice/die.glb")
	var inst := packed.instantiate()
	_die.add_child(inst)
	var meshes: Array[MeshInstance3D] = []
	if inst is MeshInstance3D:
		meshes.append(inst)
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node as MeshInstance3D)
	for mesh_node in meshes:
		for s in mesh_node.mesh.get_surface_count():
			var src := mesh_node.mesh.surface_get_material(s)
			var mat_name := src.resource_name if src != null else ""
			var is_pip := "Pip" in mat_name or "pip" in mat_name or (mat_name == "" and s == 1)
			mesh_node.set_surface_override_material(s, _pip_mat if is_pip else ivory)


func _basis_for(value: int) -> Basis:
	var normal := Vector3.UP
	match clampi(value, 1, 6):
		1:
			normal = Vector3.UP
		6:
			normal = Vector3.DOWN
		2:
			normal = Vector3.RIGHT
		5:
			normal = Vector3.LEFT
		3:
			normal = Vector3.FORWARD
		4:
			normal = Vector3.BACK
	var yaw := randf_range(-0.4, 0.4)
	return Basis(Vector3.UP, yaw) * _align_up(normal)


func _align_up(normal: Vector3) -> Basis:
	var axis := normal.cross(Vector3.UP)
	if axis.length() < 0.001:
		if normal.dot(Vector3.UP) > 0.0:
			return Basis.IDENTITY
		return Basis(Vector3.RIGHT, PI)
	return Basis(axis.normalized(), normal.angle_to(Vector3.UP))


func _apply_face(value: int) -> void:
	face = clampi(value, 1, 6)
	if _die != null:
		_die.basis = _basis_for(face)
		_die.position = Vector3(0.02, 0.36, 0.0)
		_die.scale = Vector3(0.46, 0.46, 0.46)


func _process(delta: float) -> void:
	if armed and not _spinning:
		_cue += delta
		queue_redraw()


func _draw() -> void:
	if not armed or _spinning:
		return
	var pulse := 0.28 + 0.22 * sin(_cue * 4.5)
	var glow := Color(turn_color.r, turn_color.g, turn_color.b, pulse)
	draw_circle(size * 0.5, size.y * 0.42, glow)


func _gui_input(event: InputEvent) -> void:
	if _tap(event) and armed and not _spinning:
		roll_requested.emit()
		accept_event()


func _tap(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.pressed:
		return true
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func animate_to(value: int) -> void:
	_spinning = true
	armed = false
	queue_redraw()
	if Session != null and Session.audio != null:
		Session.audio.play("roll")
	var recording := record_clip and ("--review" in OS.get_cmdline_user_args() or "--dice" in OS.get_cmdline_user_args())
	var take := _pick_take()
	var frames: Array = take["frames"]
	var bounce_at: Array = take["bounces"]
	var settle_at := int(take.get("settle", frames.size() - 1))
	var fps := float(_takes.get("fps", 60))
	var scale := float(_takes.get("scale", 0.46))
	var pre := _face_pre_rotation(frames, value)
	var next_bounce := 0
	var settled := false
	var t := 0.0
	var duration := float(frames.size() - 1) / fps
	_die.scale = Vector3(scale, scale, scale)
	while t < duration - 0.0001:
		var step := 1.0 / 30.0 if recording else clampf(get_process_delta_time(), 0.001, 0.05)
		var prev := t
		t = minf(t + step, duration)
		var sample := t * fps
		_apply_sample(frames, sample, pre, scale)
		var frame_now := int(sample)
		while next_bounce < bounce_at.size() and int(bounce_at[next_bounce]) <= frame_now:
			_thud()
			next_bounce += 1
		if not settled and frame_now >= settle_at and prev * fps < float(settle_at):
			settled = true
			if Session != null:
				Session.pulse("settle")
		if recording:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_frame()
		else:
			await get_tree().process_frame
			if not is_instance_valid(self):
				return
	_apply_sample(frames, float(frames.size() - 1), pre, scale)
	face = clampi(value, 1, 6)
	print("dice-roll face=", face, " bounces=", bounce_at.size(), " tumble_turns=", take.get("turns", 0), " seconds=", snapped(duration, 0.01), " travel=", take.get("travel", 0))
	if recording:
		# A short rest on the settled face so the next throw reads as a new roll.
		for _i in 12:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_frame()
	_spinning = false
	queue_redraw()


func _pick_take() -> Dictionary:
	_ensure_takes()
	var bank: Array = _takes["takes"]
	return bank[randi() % bank.size()]


func _ensure_takes() -> void:
	if not _takes.is_empty():
		return
	var file := FileAccess.open("res://assets/dice/takes.json", FileAccess.READ)
	if file == null:
		push_error("Missing dice takes")
		_takes = {"fps": 60, "scale": 0.46, "takes": [{"frames": [[0, 0.36, 0, 0, 0, 0, 1]], "bounces": [], "settle": 0, "turns": 0, "travel": 0}]}
		return
	var parsed = JSON.parse_string(file.get_as_text())
	_takes = parsed if parsed is Dictionary else {}


func _face_pre_rotation(frames: Array, value: int) -> Basis:
	var last: Array = frames[frames.size() - 1]
	var end_basis := Basis(Quaternion(float(last[3]), float(last[4]), float(last[5]), float(last[6])))
	return end_basis.inverse() * _basis_for(value)


func _apply_sample(frames: Array, sample: float, pre: Basis, scale: float) -> void:
	var i := clampi(int(sample), 0, frames.size() - 1)
	var j := mini(i + 1, frames.size() - 1)
	var u := clampf(sample - float(i), 0.0, 1.0)
	var a: Array = frames[i]
	var b: Array = frames[j]
	var pos := Vector3(float(a[0]), float(a[1]), float(a[2])).lerp(Vector3(float(b[0]), float(b[1]), float(b[2])), u)
	# The baked hop is taller than the close-up tray. Keep the bounce shape, scaled so the die stays inside the felt.
	pos.y = 0.36 + (pos.y - 0.36) * 0.34
	var qa := Quaternion(float(a[3]), float(a[4]), float(a[5]), float(a[6]))
	var qb := Quaternion(float(b[3]), float(b[4]), float(b[5]), float(b[6]))
	_die.position = pos
	_die.basis = Basis(qa.slerp(qb, u)) * pre
	_die.scale = Vector3(scale, scale, scale)
	_place_shadow(pos, 0.36)


func _place_shadow(pos: Vector3, rest_y: float) -> void:
	if _shadow == null:
		return
	var height := maxf(pos.y - rest_y, 0.0)
	var spread := 1.0 + height * 0.45
	_shadow.position = Vector3(pos.x, 0.02, pos.z)
	_shadow.scale = Vector3(spread, spread, 1.0)
	var shade := _shadow.material_override as StandardMaterial3D
	if shade != null:
		shade.albedo_color = Color(0, 0, 0, clampf(0.5 - height * 0.22, 0.12, 0.5))


func _soft_shadow_tex() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(float(x) - 31.5, float(y) - 31.5).length() / 30.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _thud() -> void:
	if Session != null:
		Session.pulse("bounce")
		if Session.audio != null:
			Session.audio.play("hop")
	bounced.emit()


func _save_frame() -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := "/tmp/dieframes"
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%04d.png" % [dir, _frame_i])
	_frame_i += 1
