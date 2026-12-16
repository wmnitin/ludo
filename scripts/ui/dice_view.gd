class_name DiceView
extends Control

## Lacquer die in the player's colour. A real mesh tumbles and settles with the
## rolled face up. Face 1 is local +Y, 6 is -Y, 2 is +X, 5 is -X, 3 is +Z, 4 is -Z.

signal roll_requested

var face := 1
var armed := false
var turn_color := Color("cc2b23")
var _spinning := false
var _die: Node3D
var _body_mat: StandardMaterial3D
var _vp: SubViewport
var _cue: float = 0.0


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
	_vp.size = Vector2i(256, 256)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(_vp)
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0, 0, 0, 0)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(1, 0.96, 0.9)
	world.ambient_light_energy = 0.55
	env.environment = world
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -30, 0)
	key.light_energy = 1.35
	_vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 140, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.85, 0.9, 1)
	_vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 32
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.55, 1.95, 2.35), Vector3(0, 0, 0))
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
	_body_mat.roughness = 0.28
	_body_mat.metallic = 0.02
	_body_mat.clearcoat_enabled = true
	_body_mat.clearcoat = 1.0
	_body_mat.clearcoat_roughness = 0.08
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.82, 0.82, 0.82)
	body.mesh = box
	body.material_override = _body_mat
	_die.add_child(body)
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color(0.93, 0.88, 0.78)
	ivory.roughness = 0.42
	var pip_mesh := SphereMesh.new()
	pip_mesh.radius = 0.055
	pip_mesh.height = 0.11
	pip_mesh.radial_segments = 12
	pip_mesh.rings = 8
	for spec in _pip_layout():
		var pip := MeshInstance3D.new()
		pip.mesh = pip_mesh
		pip.material_override = ivory
		pip.position = spec
		_die.add_child(pip)


func _rounded_box() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	]
	for face in faces:
		var normal: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		for y in n:
			for x in n:
				var corners: Array[Vector3] = []
				for dy in 2:
					for dx in 2:
						var ax := (float(x + dx) / float(n)) * 2.0 - 1.0
						var ay := (float(y + dy) / float(n)) * 2.0 - 1.0
						var p := normal * 0.5 + u * ax * 0.5 + v * ay * 0.5
						p = _round_point(p)
						corners.append(p)
				_tri(st, corners[0], corners[1], corners[2])
				_tri(st, corners[1], corners[3], corners[2])
	st.generate_normals()
	return st.commit()


func _round_point(p: Vector3) -> Vector3:
	var e := 3.4
	var ax := pow(absf(p.x) * 2.0, e)
	var ay := pow(absf(p.y) * 2.0, e)
	var az := pow(absf(p.z) * 2.0, e)
	var m := pow(ax + ay + az, 1.0 / e)
	if m < 0.001:
		return p
	return Vector3(p.x / m, p.y / m, p.z / m) * 0.92


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _pip_layout() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var d := 0.18
	var s := 0.36
	spots.append(Vector3(0, s, 0))
	for z in [-d, 0.0, d]:
		spots.append(Vector3(-d, -s, z))
		spots.append(Vector3(d, -s, z))
	spots.append(Vector3(s, -d, -d))
	spots.append(Vector3(s, d, d))
	for y in [-d, d]:
		spots.append(Vector3(-s, y, -d))
		spots.append(Vector3(-s, y, d))
	spots.append(Vector3(-s, 0, 0))
	spots.append(Vector3(-d, -d, s))
	spots.append(Vector3(0, 0, s))
	spots.append(Vector3(d, d, s))
	for y in [-d, d]:
		spots.append(Vector3(-d, y, -s))
		spots.append(Vector3(d, y, -s))
	return spots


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
			normal = Vector3.BACK
		4:
			normal = Vector3.FORWARD
	var align := _align_up(normal)
	return Basis(Vector3.UP, PI * 0.25) * align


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
		var pulse := 1.0 + sin(_cue * 5.5) * 0.04
		scale = Vector2(pulse, pulse)
		queue_redraw()
	elif not _spinning:
		scale = Vector2.ONE


func _draw() -> void:
	if not armed or _spinning:
		return
	var pulse := 0.35 + 0.25 * sin(_cue * 5.5)
	draw_arc(size * 0.5, size.x * 0.48, 0, TAU, 40, Color(turn_color, pulse), maxf(4.0, size.x * 0.035), true)
	var font := Session.ui_font() if Session != null else ThemeDB.fallback_font
	var label := "TAP TO ROLL"
	var font_size := maxi(18, int(size.y * 0.16))
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var at := Vector2((size.x - text_size.x) * 0.5, size.y - 6.0)
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(turn_color.lightened(0.2)))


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
	var final_basis := _basis_for(value)
	var extra := Basis(Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)).normalized(), TAU * randf_range(2.2, 3.4))
	var start := extra * final_basis
	var dur := 1.05
	var t := 0.0
	while t < dur:
		var u := clampf(t / dur, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - u, 3.0)
		_die.basis = start.slerp(final_basis, ease)
		var bounce := absf(sin(u * PI * 4.0)) * (1.0 - u) * 0.42
		_die.position = Vector3(0, bounce, 0)
		var squash := 1.0
		if bounce < 0.04 and u > 0.15:
			squash = 0.86
		_die.scale = Vector3(1.0 + (1.0 - squash) * 0.5, squash, 1.0 + (1.0 - squash) * 0.5)
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
		if "--review" in OS.get_cmdline_user_args():
			var frame := get_viewport().get_texture().get_image()
			var dir := "/tmp/dieframes"
			DirAccess.make_dir_recursive_absolute(dir)
			frame.save_png("%s/%04d.png" % [dir, DirAccess.open(dir).get_files().size()])
		t += get_process_delta_time()
	_apply_face(value)
	if Session != null:
		Session.pulse("settle")
	_spinning = false
	queue_redraw()
