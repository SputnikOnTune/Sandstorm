class_name WallDressing
extends RefCounted
## What the track's walls look like (Track._build_walls keeps the collision).
## Tall walls (BUILDING_MIN_HEIGHT and up) become a row of buildings set back
## from the road; low ones become ruins: broken wall chunks, rubble, a pillar
## with rebar, now and then a burnt-out shell behind. Everything is boxes in
## one MultiMesh per section, painted by shaders/building.gdshader (windows,
## floor bands, grime, and the see-through around the car).

const SHADER := preload("res://shaders/building.gdshader")
const BUILDING_MIN_HEIGHT := 5.0
const CONCRETE := Color("8a857c")
const NEONS: Array[Color] = [Color("00e5ff"), Color("ff2e88"), Color("ffb347")]

var _rng: RandomNumberGenerator
var _blocks: Array[Transform3D] = []
var _colors: Array[Color] = []
var _custom: Array[Color] = []
var _neon_blocks: Array[Transform3D] = []
var _neon_colors: Array[Color] = []
static var _material: ShaderMaterial


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## One wall segment from a to b (on the road edge), facing the road; out points
## away from the road. height and color are the section's.
func add_segment(a: Vector3, b: Vector3, out: Vector3, height: float, color: Color) -> void:
	if height >= BUILDING_MIN_HEIGHT:
		_buildings(a, b, out, height, color)
	else:
		_ruins(a, b, out, height, color)


## The MultiMeshes for everything added so far (call once per section).
func build(name: String) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	if not _blocks.is_empty():
		var mmi := _multimesh(_blocks, _colors, _custom, _shared_material())
		mmi.name = "Dressing_%s" % name
		nodes.append(mmi)
	if not _neon_blocks.is_empty():
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var neon := _multimesh(_neon_blocks, _neon_colors, [], mat)
		neon.name = "Neon_%s" % name
		neon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(neon)
	_blocks.clear()
	_colors.clear()
	_custom.clear()
	_neon_blocks.clear()
	_neon_colors.clear()
	return nodes


# --- Tall walls: buildings -------------------------------------------------------

func _buildings(a: Vector3, b: Vector3, out: Vector3, height: float, color: Color) -> void:
	var along := b - a
	var length := along.length() + 1.0
	var dir := along.normalized()
	var mid := (a + b) * 0.5
	# Now and then two narrower buildings instead of one.
	var parts := 2 if _rng.randf() < 0.25 and length > 9.0 else 1
	for i in parts:
		var part_len := length / parts
		var center_along := (float(i) + 0.5) * part_len - length * 0.5
		var h := height * _rng.randf_range(0.75, 1.45)
		var depth := _rng.randf_range(7.0, 14.0)
		var tint := color.lerp(CONCRETE, _rng.randf_range(0.15, 0.4)).darkened(_rng.randf_range(0.0, 0.25))
		var foot := mid + dir * center_along
		var lit := _rng.randf_range(0.0, 0.12) if _rng.randf() < 0.6 else 0.0
		var broken := _rng.randf() < 0.2
		var body_h := h * (0.8 if broken else 1.0)
		_block(foot, dir, out, Vector3(depth, body_h, part_len), 0.0, tint, true, lit, 0.7)
		if broken:
			# A collapsed top: a few stubs of the upper floors.
			for k in _rng.randi_range(1, 3):
				var stub_len := part_len * _rng.randf_range(0.2, 0.45)
				var stub_at := _rng.randf_range(-0.5, 0.5) * (part_len - stub_len)
				var stub_depth := depth * _rng.randf_range(0.3, 0.9)
				var stub_h := h * _rng.randf_range(0.1, 0.3)
				_block(foot + dir * stub_at + out * (depth - stub_depth) * 0.5 * _rng.randf(), dir, out,
					Vector3(stub_depth, stub_h, stub_len), body_h, tint, true, 0.0, 0.7)
			continue
		# Roof ledge, a touch wider than the walls.
		_block(foot, dir, out, Vector3(depth + 0.4, 0.35, part_len + 0.2), h, tint.darkened(0.2), false, 0.0, 0.0)
		var roll := _rng.randf()
		if roll < 0.3:
			# Water tank on a stand.
			var spot := foot + dir * _rng.randf_range(-0.3, 0.3) * part_len + out * depth * _rng.randf_range(0.3, 0.7)
			_block(spot, dir, out, Vector3(2.4, 1.0, 2.4), h, Color("3a3430"), false, 0.0, 0.0, true)
			_block(spot, dir, out, Vector3(2.2, 2.2, 2.2), h + 1.0, Color("6a5a48").darkened(_rng.randf() * 0.3), false, 0.0, 0.3, true)
		elif roll < 0.55:
			# Stairwell / machine room.
			var spot := foot + dir * _rng.randf_range(-0.3, 0.3) * part_len + out * depth * _rng.randf_range(0.3, 0.7)
			_block(spot, dir, out, Vector3(3.0, 2.4, 3.5), h, tint.darkened(0.1), false, 0.0, 0.4, true)
		elif roll < 0.7:
			# Antenna mast.
			var spot := foot + out * depth * 0.6
			_block(spot, dir, out, Vector3(0.18, h * 0.35 + 3.0, 0.18), h, Color("2b2420"), false, 0.0, 0.0, true)
		# Now and then a neon sign facing the road.
		if _rng.randf() < 0.1 and h > 8.0:
			var sign_y := _rng.randf_range(4.0, h - 3.0)
			var sign_len := minf(part_len * 0.6, 5.0)
			var neon: Color = NEONS[_rng.randi() % NEONS.size()]
			_neon(foot - out * 0.15, dir, out, Vector3(0.2, 0.9, sign_len), sign_y, neon)


# --- Low walls: ruins ------------------------------------------------------------

func _ruins(a: Vector3, b: Vector3, out: Vector3, height: float, color: Color) -> void:
	var along := b - a
	var length := along.length() + 1.0
	var dir := along.normalized()
	var mid := (a + b) * 0.5
	var thick := 1.4
	var tint := color.darkened(_rng.randf_range(0.0, 0.2))
	# A low base course along the whole segment, so the wall reads as solid.
	var base_h := maxf(0.3, height * 0.35)
	_block(mid + out * thick * 0.5, dir, out, Vector3(thick, base_h, length), 0.0, tint.darkened(0.1), false, 0.0, 0.6)
	# Broken chunks of different heights on top of it, some leaning.
	var cursor := -length * 0.5
	while cursor < length * 0.5 - 0.5:
		var chunk_len := minf(_rng.randf_range(1.5, 4.5), length * 0.5 - cursor)
		var gap := _rng.randf_range(0.0, 1.5) if _rng.randf() < 0.4 else 0.0
		var chunk_h := height * _rng.randf_range(0.5, 1.35)
		if chunk_len > 0.6 and chunk_h > base_h:
			var c := mid + dir * (cursor + chunk_len * 0.5) + out * thick * 0.5
			var lean := _rng.randf_range(-0.06, 0.06)
			_block(c, dir, out, Vector3(thick * _rng.randf_range(0.8, 1.0), chunk_h, chunk_len), 0.0,
				tint.darkened(_rng.randf_range(0.0, 0.2)), false, 0.0, 0.8, false, lean)
			# A jagged step on top.
			if _rng.randf() < 0.5:
				var step_len := chunk_len * _rng.randf_range(0.3, 0.6)
				_block(c + dir * (_rng.randf_range(-0.5, 0.5) * (chunk_len - step_len)), dir, out,
					Vector3(thick * 0.8, height * _rng.randf_range(0.15, 0.4), step_len), chunk_h,
					tint.darkened(0.15), false, 0.0, 0.5, false, lean)
		cursor += chunk_len + gap
	# Rubble at the foot, on the far side.
	for k in _rng.randi_range(1, 3):
		var size := _rng.randf_range(0.35, 1.0)
		var p := mid + dir * _rng.randf_range(-0.45, 0.45) * length + out * (thick + _rng.randf_range(0.3, 2.5))
		_rubble(p, Vector3(size * _rng.randf_range(0.8, 1.6), size * 0.6, size), tint.darkened(_rng.randf_range(0.1, 0.35)))
	# A pillar with rebar sticking out.
	if _rng.randf() < 0.22:
		var p := mid + dir * _rng.randf_range(-0.4, 0.4) * length + out * thick * 0.5
		var ph := height * _rng.randf_range(1.6, 2.6) + 1.0
		_block(p, dir, out, Vector3(0.7, ph, 0.7), 0.0, tint.lerp(CONCRETE, 0.4), false, 0.0, 0.6)
		for k in 2:
			_block(p + dir * (k - 0.5) * 0.3, dir, out, Vector3(0.07, 1.0, 0.07), ph, Color("4a3020"), false, 0.0, 0.0, false,
				_rng.randf_range(-0.4, 0.4))
	# Behind taller ruins: the burnt-out shell of a building.
	if height >= 2.5 and _rng.randf() < 0.3:
		var shell_len := length * _rng.randf_range(0.5, 0.9)
		var shell_depth := _rng.randf_range(5.0, 9.0)
		var shell_h := height * _rng.randf_range(1.4, 2.4)
		var c := mid + dir * _rng.randf_range(-0.2, 0.2) * length + out * (thick + 1.5)
		var shell_tint := color.lerp(CONCRETE, 0.3).darkened(_rng.randf_range(0.15, 0.35))
		_block(c, dir, out, Vector3(shell_depth, shell_h, shell_len), 0.0, shell_tint, true, 0.0, 1.0)
		var stub_len := shell_len * _rng.randf_range(0.25, 0.5)
		_block(c + dir * (shell_len - stub_len) * 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0), dir, out,
			Vector3(shell_depth * 0.5, height * _rng.randf_range(0.4, 0.9), stub_len), shell_h, shell_tint, true, 0.0, 1.0)


# --- Pieces ----------------------------------------------------------------------

## A box standing on the ground at foot (its road-side face on foot when
## along_road is false; centred on foot when centred is true), bottom at y0
## above foot. lean tilts it around the road direction.
func _block(foot: Vector3, dir: Vector3, out: Vector3, size: Vector3, y0: float, color: Color,
		windows: bool, lit: float, grime: float, centred: bool = false, lean: float = 0.0) -> void:
	var basis := _basis(out)   # x across (out), y up, z along the road
	if lean != 0.0:
		basis = basis * Basis(Vector3(0, 0, 1), lean)
	var center := foot + Vector3.UP * (y0 + size.y * 0.5)
	if not centred:
		center += out * size.x * 0.5
	_blocks.append(Transform3D(basis * Basis.from_scale(size), center))
	_colors.append(color)
	_custom.append(Color(1.0 if windows else 0.0, _rng.randf(), lit, grime))


func _rubble(center: Vector3, size: Vector3, color: Color) -> void:
	var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
	_blocks.append(Transform3D(basis * Basis.from_scale(size), center + Vector3.UP * size.y * 0.3))
	_colors.append(color)
	_custom.append(Color(0.0, _rng.randf(), 0.0, 0.0))


func _neon(foot: Vector3, dir: Vector3, out: Vector3, size: Vector3, y0: float, color: Color) -> void:
	var basis := _basis(out)
	_neon_blocks.append(Transform3D(basis * Basis.from_scale(size), foot + Vector3.UP * (y0 + size.y * 0.5)))
	_neon_colors.append(Color(color.r * 1.4, color.g * 1.4, color.b * 1.4))


## Right-handed: x = out (away from the road), y = up, z along the road.
static func _basis(out: Vector3) -> Basis:
	return Basis(out, Vector3.UP, out.cross(Vector3.UP))


static func _shared_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


static func _multimesh(transforms: Array[Transform3D], colors: Array[Color], custom: Array[Color], material: Material) -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, custom[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi
