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
var _spin: Node3D
var _pivot: Node3D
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
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.size = Vector2i(640, 520)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(_vp)
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0, 0, 0, 0)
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
	cam.fov = 30
	# Shift the subject down so the felt sits in the lower part of the taller view and hops rise above the rim.
	cam.v_offset = 0.55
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
	_shadow.rotation = Vector3(-PI * 0.5, 0, 0)
	_shadow.position = Vector3(0.05, 0.02, 0)
	_vp.add_child(_shadow)
	_die = Node3D.new()
	_vp.add_child(_die)
	_spin = Node3D.new()
	_die.add_child(_spin)
	_pivot = Node3D.new()
	_spin.add_child(_pivot)
	_build_die()
	_apply_face(1)
	resized.connect(_sync_viewport)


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
	_pivot.add_child(inst)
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
		_die.basis = Basis.IDENTITY
		_die.position = Vector3(0.02, 0.36, 0.0)
		_die.scale = Vector3(0.5, 0.5, 0.5)
		_spin.basis = Basis.IDENTITY
		_pivot.basis = _remap_basis_idle(face)


func _process(delta: float) -> void:
	if armed and not _spinning:
		_cue += delta
		queue_redraw()


func _draw() -> void:
	if not armed or _spinning:
		return
	var pulse := 0.28 + 0.22 * sin(_cue * 4.5)
	var glow := Color(turn_color.r, turn_color.g, turn_color.b, pulse)
	# The control extends above the felt. Keep the cue on the die, not over the name tags.
	var felt_h := size.y / 1.7
	var at := Vector2(size.x * 0.5, size.y - felt_h * 0.5)
	draw_circle(at, felt_h * 0.42, glow)


func _gui_input(event: InputEvent) -> void:
	if _tap(event) and armed and not _spinning:
		roll_requested.emit()
		accept_event()


func _tap(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.pressed:
		return true
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func animate_to(value: int, prefer_seed: int = -1) -> void:
	_spinning = true
	armed = false
	queue_redraw()
	if Session != null and Session.audio != null:
		Session.audio.play("roll")
	var recording := record_clip and ("--review" in OS.get_cmdline_user_args() or "--dice" in OS.get_cmdline_user_args())
	var take := _pick_take(prefer_seed)
	var frames: Array = take["frames"]
	var quats := _continuous_quats(frames)
	var bounce_at: Array = take["bounces"]
	var settle_at := int(take.get("settle", frames.size() - 1))
	var fps := float(_takes.get("fps", 60))
	var scale := 0.5
	# Constant local offset for the whole take. Set before the first frame and never changed.
	var remap := _remap_basis(frames, value)
	_pivot.basis = remap
	var next_bounce := 0
	var settled := false
	var t := 0.0
	var duration := float(frames.size() - 1) / fps
	var faces := PackedInt32Array()
	while t < duration - 0.0001:
		var step := 1.0 / 30.0 if recording else clampf(get_process_delta_time(), 0.001, 0.05)
		var prev := t
		t = minf(t + step, duration)
		var sample := t * fps
		_apply_sample(frames, quats, sample, scale)
		var shown := _top_face(_spin.basis * _pivot.basis)
		faces.append(shown)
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
	_apply_sample(frames, quats, float(frames.size() - 1), scale)
	var tail := ""
	var start := maxi(faces.size() - 10, 0)
	for i in range(start, faces.size()):
		tail += str(faces[i])
		if i < faces.size() - 1:
			tail += ","
	face = clampi(value, 1, 6)
	var xs: Array = take.get("frames", [])
	var x0 := float(xs[0][0])
	var x1 := x0
	for sample in xs:
		x0 = minf(x0, float(sample[0]))
		x1 = maxf(x1, float(sample[0]))
	print("dice-roll face=", face, " seed=", take.get("seed", -1), " bounces=", bounce_at.size(), " tumble_turns=", take.get("turns", 0), " seconds=", snapped(duration, 0.01), " x-travel=", snapped(x1 - x0, 0.01), " last-faces=", tail)
	if recording:
		for _i in 10:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_frame()
	_spinning = false
	queue_redraw()


func _pick_take(prefer_seed: int) -> Dictionary:
	_ensure_takes()
	var bank: Array = _takes["takes"]
	if prefer_seed >= 0:
		for take in bank:
			if int(take.get("seed", -1)) == prefer_seed:
				return take
	# Prefer throws that cross the tray and open with a real hop.
	var good: Array = []
	for take in bank:
		var span := _x_span(take)
		var peaks: Array = take.get("peaks", [])
		if span >= 0.8 and not peaks.is_empty() and float(peaks[0]) >= 0.15 and float(take.get("turns", 0)) <= 5.5:
			good.append(take)
	if good.is_empty():
		return bank[randi() % bank.size()]
	return good[randi() % good.size()]


func _x_span(take: Dictionary) -> float:
	var frames: Array = take["frames"]
	var lo := float(frames[0][0])
	var hi := lo
	for sample in frames:
		lo = minf(lo, float(sample[0]))
		hi = maxf(hi, float(sample[0]))
	return hi - lo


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


func _remap_basis_idle(value: int) -> Basis:
	return _basis_for(value)


## Local rotation, constant for every frame, that makes the take's final up-face the rolled value.
func _remap_basis(frames: Array, value: int) -> Basis:
	var last: Array = frames[frames.size() - 1]
	var end_basis := Basis(Quaternion(float(last[3]), float(last[4]), float(last[5]), float(last[6]))).orthonormalized()
	var local_up := (end_basis.inverse() * Vector3.UP).normalized()
	var want := _face_normal(value)
	if want.dot(local_up) > 0.999:
		return Basis.IDENTITY
	if want.dot(local_up) < -0.999:
		var axis := want.cross(Vector3.RIGHT)
		if axis.length() < 0.001:
			axis = Vector3.FORWARD
		return Basis(axis.normalized(), PI)
	return Basis(Quaternion(want, local_up))


func _face_normal(value: int) -> Vector3:
	match clampi(value, 1, 6):
		1:
			return Vector3.UP
		6:
			return Vector3.DOWN
		2:
			return Vector3.RIGHT
		5:
			return Vector3.LEFT
		3:
			return Vector3.FORWARD
		_:
			return Vector3.BACK


func _continuous_quats(frames: Array) -> Array:
	var out: Array = []
	var prev := Quaternion.IDENTITY
	for i in frames.size():
		var sample: Array = frames[i]
		var q := Quaternion(float(sample[3]), float(sample[4]), float(sample[5]), float(sample[6])).normalized()
		if i > 0 and prev.dot(q) < 0.0:
			q = Quaternion(-q.x, -q.y, -q.z, -q.w)
		out.append(q)
		prev = q
	return out


func _apply_sample(frames: Array, quats: Array, sample: float, scale: float) -> void:
	var i := clampi(int(sample), 0, frames.size() - 1)
	var j := mini(i + 1, frames.size() - 1)
	var u := clampf(sample - float(i), 0.0, 1.0)
	var a: Array = frames[i]
	var b: Array = frames[j]
	var baked := Vector3(float(a[0]), float(a[1]), float(a[2])).lerp(Vector3(float(b[0]), float(b[1]), float(b[2])), u)
	var lift := maxf(baked.y - 0.36, 0.0)
	# Keep a full-size hop. Only the very tallest throws are capped so they stay in the taller view.
	# Keep the whole die inside the felt. Half the mesh is about 0.24 at this scale.
	var pos := Vector3(clampf(baked.x, -0.42, 0.42), 0.36 + minf(lift, 0.7), clampf(baked.z, -0.06, 0.06))
	var qa: Quaternion = quats[i]
	var qb: Quaternion = quats[j]
	_die.position = pos
	_die.basis = Basis.IDENTITY
	_die.scale = Vector3(scale, scale, scale)
	_spin.basis = Basis(qa.slerp(qb, u))
	_place_shadow(pos.x, pos.z, lift)


func _top_face(world_basis: Basis) -> int:
	var best := 1
	var best_d := -2.0
	for value in [1, 2, 3, 4, 5, 6]:
		var d := (world_basis * _face_normal(value)).dot(Vector3.UP)
		if d > best_d:
			best_d = d
			best = value
	return best


func _place_shadow(x: float, z: float, height: float) -> void:
	if _shadow == null:
		return
	# Flat on the felt. Rotation is rewritten every frame so it cannot tilt with the die.
	var spread := 0.72 + height * 0.85
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	flat = flat.scaled(Vector3(spread, spread * 0.72, 1.0))
	_shadow.transform = Transform3D(flat, Vector3(x, 0.015, z))
	var shade := _shadow.material_override as StandardMaterial3D
	if shade != null:
		shade.albedo_color = Color(0, 0, 0, clampf(0.5 - height * 0.55, 0.05, 0.5))


func _sync_viewport() -> void:
	if _vp == null or size.y < 8.0:
		return
	var h := int(clampf(640.0 * size.y / size.x, 64.0, 900.0))
	_vp.size = Vector2i(640, h)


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
