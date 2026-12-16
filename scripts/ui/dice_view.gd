class_name DiceView
extends Control

## Lacquer die in the player's colour. The mesh is a bevelled cube with inset
## ivory pips (assets/dice/die.glb). Face 1 is local +Y, 6 is -Y, 2 is +X,
## 5 is -X, 3 is -Z, 4 is +Z, matching the Blender Z-up mesh after glTF export.

signal roll_requested

var face := 1
var armed := false
var turn_color := Color("cc2b23")
var _spinning := false
var _die: Node3D
var _body_mat: StandardMaterial3D
var _vp: SubViewport
var _cue: float = 0.0
var _frame_i := 0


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
	_vp.size = Vector2i(512, 512)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(_vp)
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0, 0, 0, 0)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(1, 0.96, 0.9)
	world.ambient_light_energy = 0.42
	env.environment = world
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 24, 0)
	key.light_energy = 1.7
	key.light_color = Color(1, 0.98, 0.94)
	_vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, 150, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.82, 0.88, 1)
	_vp.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-55, -140, 0)
	rim.light_energy = 0.35
	rim.light_color = Color(1, 0.95, 0.85)
	_vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 28
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.72, 2.15, 1.9), Vector3(0, 0.0, 0))
	_die = Node3D.new()
	_vp.add_child(_die)
	_build_die()
	_apply_face(1)


func show_face(value: int) -> void:
	_apply_face(value)


func set_turn_color(color: Color) -> void:
	turn_color = color
	if _body_mat != null:
		_body_mat.albedo_color = color


func _build_die() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = turn_color
	_body_mat.roughness = 0.3
	_body_mat.metallic = 0.06
	_body_mat.metallic_specular = 0.95
	_body_mat.clearcoat_enabled = true
	_body_mat.clearcoat = 1.0
	_body_mat.clearcoat_roughness = 0.04
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color(0.94, 0.89, 0.78)
	ivory.roughness = 0.34
	ivory.metallic_specular = 0.4
	var packed: PackedScene = load("res://assets/dice/die.glb")
	var inst := packed.instantiate()
	_die.add_child(inst)
	var meshes: Array[MeshInstance3D] = []
	if inst is MeshInstance3D:
		meshes.append(inst)
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node as MeshInstance3D)
	var painted := false
	for mesh_node in meshes:
		for s in mesh_node.mesh.get_surface_count():
			var src := mesh_node.mesh.surface_get_material(s)
			var mat_name := src.resource_name if src != null else ""
			var is_pip := "Pip" in mat_name or (mat_name == "" and s == 1)
			mesh_node.set_surface_override_material(s, ivory if is_pip else _body_mat)
			painted = true
	if not painted:
		push_warning("Lacquer die mesh had no surfaces")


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
	return Basis(Vector3.UP, deg_to_rad(32.0)) * _align_up(normal)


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
		_die.position = Vector3.ZERO
		_die.scale = Vector3.ONE


func _process(_delta: float) -> void:
	if armed and not _spinning:
		_cue += _delta
		queue_redraw()
	elif not _spinning:
		scale = Vector2.ONE


func _draw() -> void:
	if not armed or _spinning:
		return
	var pulse := 0.45 + 0.35 * sin(_cue * 5.5)
	draw_arc(size * 0.5, size.x * 0.46, 0, TAU, 48, Color(turn_color, pulse), maxf(5.0, size.x * 0.045), true)
	var font := Session.ui_font() if Session != null else ThemeDB.fallback_font
	var label := "TAP TO ROLL"
	var font_size := maxi(16, int(size.y * 0.11))
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var at := Vector2((size.x - text_size.x) * 0.5, size.y - 4.0)
	draw_string(font, at + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.2, 0.08, 0.04, 0.65))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.99, 0.96, 0.90))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if armed and not _spinning:
			roll_requested.emit()
			accept_event()


func animate_to(value: int) -> void:
	_spinning = true
	armed = false
	scale = Vector2.ONE
	queue_redraw()
	if Session != null and Session.audio != null:
		Session.audio.play("roll")
	var recording := "--review" in OS.get_cmdline_user_args()
	var final_basis := _basis_for(value)
	var axis := Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)).normalized()
	var extra := Basis(axis, TAU * randf_range(1.7, 2.5))
	var start := extra * final_basis
	var dur := 0.92
	var t := 0.0
	while t < dur:
		var u := clampf(t / dur, 0.0, 1.0)
		var rot_u := clampf(u / 0.86, 0.0, 1.0)
		rot_u = 1.0 - pow(1.0 - rot_u, 2.6)
		_die.basis = start.slerp(final_basis, rot_u).orthonormalized()
		var bu := clampf(u / 0.84, 0.0, 1.0)
		var bounce := absf(sin(bu * PI * 4.0)) * pow(1.0 - bu, 1.1) * 0.62
		_die.position = Vector3(0, bounce, 0)
		var squash := 1.0
		if bounce < 0.04 and u > 0.1 and u < 0.9:
			squash = 0.8
		_die.scale = Vector3(1.0 + (1.0 - squash) * 0.6, squash, 1.0 + (1.0 - squash) * 0.6)
		if recording:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_die_frame()
			t += 1.0 / 30.0
		else:
			await get_tree().process_frame
			if not is_instance_valid(self):
				return
			t += get_process_delta_time()
	_apply_face(value)
	if Session != null:
		Session.pulse("settle")
	if recording:
		for _i in 18:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_save_die_frame()
	_spinning = false
	queue_redraw()


func _save_die_frame() -> void:
	var img := _vp.get_texture().get_image()
	if img == null:
		return
	var wood := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	wood.fill(Color(0.40, 0.24, 0.13, 1))
	wood.blend_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i.ZERO)
	var dir := "/tmp/dieframes"
	DirAccess.make_dir_recursive_absolute(dir)
	wood.save_png("%s/%04d.png" % [dir, _frame_i])
	_frame_i += 1
