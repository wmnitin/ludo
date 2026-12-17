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
var turn_color := Color("cc2b23")
var _spinning := false
var _die: Node3D
var _pip_mat: StandardMaterial3D
var _vp: SubViewport
var _cue := 0.0
var _frame_i := 0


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
	world.background_color = Color(0.045, 0.11, 0.07)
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
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.1, 3.1, 1.85), Vector3(0, 0.25, 0))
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
	ivory.roughness = 0.28
	ivory.metallic_specular = 0.55
	ivory.clearcoat_enabled = true
	ivory.clearcoat = 0.7
	ivory.clearcoat_roughness = 0.08
	_pip_mat = StandardMaterial3D.new()
	_pip_mat.albedo_color = turn_color
	_pip_mat.roughness = 0.22
	_pip_mat.emission_enabled = true
	_pip_mat.emission = turn_color
	_pip_mat.emission_energy_multiplier = 0.35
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
		_die.position = Vector3(0.05, 0.52, 0.0)
		_die.scale = Vector3.ONE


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
	var recording := "--review" in OS.get_cmdline_user_args()
	var final_basis := _basis_for(value)
	var pos := Vector3(randf_range(-1.15, -0.45), randf_range(1.35, 1.85), randf_range(-0.35, 0.35))
	var vel := Vector3(randf_range(1.6, 2.8), randf_range(1.5, 2.6), randf_range(-0.7, 0.7))
	var spin := Vector3(randf_range(-16, 16), randf_range(-9, 9), randf_range(-16, 16))
	var orient := Basis(Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)).normalized(), randf() * TAU)
	var bounce_keep := 0.55
	var bounces := 0
	var settle := -1.0
	var t := 0.0
	var rest_y := 0.52
	while t < 1.45 and settle < 0.34:
		var step := 1.0 / 30.0 if recording else clampf(get_process_delta_time(), 0.001, 0.05)
		if settle < 0.0:
			vel.y -= 11.5 * step
			pos += vel * step
			if spin.length() > 0.01:
				orient = Basis(spin.normalized(), spin.length() * step) * orient
			if absf(pos.x) > 1.15:
				pos.x = clampf(pos.x, -1.15, 1.15)
				vel.x = -vel.x * 0.45
			if absf(pos.z) > 0.55:
				pos.z = clampf(pos.z, -0.55, 0.55)
				vel.z = -vel.z * 0.45
			if pos.y <= rest_y and vel.y < 0.0:
				pos.y = rest_y
				vel.y = -vel.y * bounce_keep
				vel.x *= 0.78
				vel.z *= 0.78
				spin *= 0.66
				bounce_keep *= 0.58
				bounces += 1
				_thud()
				if bounces >= 3 and absf(vel.y) < 0.55:
					settle = 0.0
			if t > 1.05:
				settle = 0.0
			_die.scale = Vector3.ONE
		else:
			settle += step
			var u := clampf(settle / 0.32, 0.0, 1.0)
			var ease := u * u * (3.0 - 2.0 * u)
			pos = pos.lerp(Vector3(0.04, rest_y, 0.0), ease)
			orient = orient.slerp(final_basis, ease)
			_die.scale = Vector3.ONE.lerp(Vector3(1.04, 0.9, 1.04), sin(u * PI) * 0.35)
		_die.position = pos
		_die.basis = orient.orthonormalized()
		if recording:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_frame()
		else:
			await get_tree().process_frame
			if not is_instance_valid(self):
				return
		t += step
	_die.basis = final_basis
	_die.position = Vector3(0.04, rest_y, 0.0)
	_die.scale = Vector3.ONE
	face = clampi(value, 1, 6)
	if Session != null:
		Session.pulse("settle")
	if recording:
		for _i in 10:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_frame()
	_spinning = false
	queue_redraw()


func _thud() -> void:
	if Session != null:
		Session.pulse("bounce")
		if Session.audio != null:
			Session.audio.play("hop")
	bounced.emit()


func _save_frame() -> void:
	var img := _vp.get_texture().get_image()
	if img == null:
		return
	var dir := "/tmp/dieframes"
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%04d.png" % [dir, _frame_i])
	_frame_i += 1
