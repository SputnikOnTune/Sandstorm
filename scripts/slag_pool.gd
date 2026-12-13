class_name SlagPool
extends Node3D
## A pool of molten slag on the Slag Run (zone 2): plates of dark crust
## drifting on glowing melt (shaders/molten_slag.gdshader), a ragged shore of
## slag lumps, embers, heat shimmer and an orange glow. Driving through it
## burns (DAMAGE_PER_SEC) and drags a little. The field's pools stay; the ones
## the Smelter drops cool off after `lifetime`. The mission applies the damage
## (contains()); the burning area is the rectangle half_width × half_length,
## which the rounded pool covers. Origin on the road, facing along it.
## `decor`: a lake beyond the walls (no damage, not in the "slag" group).

const DAMAGE_PER_SEC := 22.0
const DRAG := 6.0                ## m/s² against the car's motion.
const SHADER := preload("res://shaders/molten_slag.gdshader")

var half_length: float = 6.0     ## Along the road.
var half_width: float = 4.0
## Seconds until it cools and disappears (<= 0: never).
var lifetime: float = 0.0
var decor: bool = false
## 1 molten … 0 cold (cold slag flows beside the road).
var heat: float = 1.0

var _mat: ShaderMaterial
var _light: OmniLight3D
var _embers: CPUParticles3D
var _age: float = 0.0


func _ready() -> void:
	if not decor:
		add_to_group("slag")
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("heat", heat)
	var surface := MeshInstance3D.new()
	surface.mesh = _blob_mesh()
	surface.material_override = _mat
	surface.position.y = 0.06
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_shore()
	if heat > 0.5:
		_hot_bits()


## A rounded, ragged pool (a superellipse with a wobbly edge) slightly bigger
## than the burning rectangle; alpha 1 in the middle, 0 at the shore.
func _blob_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var seed_off := randf() * 100.0
	var rim: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var s := sin(a)
		# Superellipse, exponent 4: nearly fills the rectangle's corners.
		var r := pow(pow(absf(c), 4.0) + pow(absf(s), 4.0), -0.25)
		var wobble := 1.08 + 0.07 * sin(a * 3.0 + seed_off) + 0.04 * sin(a * 7.0 + seed_off * 2.0)
		rim.append(Vector3(c * r * half_width * wobble, 0.0, s * r * half_length * wobble))
	# Two rings: the middle (alpha 1), the shore band (alpha 0.35 → 0).
	for i in n:
		var a0 := rim[i]
		var a1 := rim[(i + 1) % n]
		var m0 := a0 * 0.72
		var m1 := a1 * 0.72
		_tri(st, Vector3.ZERO, m0, m1, 1.0, 0.85, 0.85)
		_tri(st, m0, a0, a1, 0.85, 0.0, 0.0)
		_tri(st, m0, a1, m1, 0.85, 0.0, 0.85)
	return st.commit()


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, aa: float, ab: float, ac: float) -> void:
	for v: Array in [[a, aa], [b, ab], [c, ac]]:
		st.set_color(Color(1, 1, 1, v[1]))
		st.set_normal(Vector3.UP)
		st.add_vertex(v[0])


## Lumps of cooled slag along the shore (looks only: nothing collides).
func _shore() -> void:
	var rock := Art.mat(Color("1a100c"), 1.0)
	var perimeter := TAU * sqrt((half_width * half_width + half_length * half_length) * 0.5)
	var count := int(perimeter / 2.2)
	for i in count:
		var a := TAU * (i + randf() * 0.5) / count
		var c := cos(a)
		var s := sin(a)
		var r := pow(pow(absf(c), 4.0) + pow(absf(s), 4.0), -0.25) * 1.06
		var pos := Vector3(c * r * half_width, 0.0, s * r * half_length)
		var size := randf_range(0.3, 0.65)
		var lump := Art.lumpy_sphere(self, size, size * 1.1, pos, rock)
		lump.scale = Vector3(1.3, 0.55, 1.0)
		lump.rotation.y = randf() * TAU
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Glow light, embers drifting up and a wisp of heat smoke.
func _hot_bits() -> void:
	var size := maxf(half_width, half_length)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.light_energy = 1.6
	_light.omni_range = size * 2.2
	_light.position = Vector3(0, 1.6, 0)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 70.0
	_light.distance_fade_length = 30.0
	add_child(_light)
	_embers = CPUParticles3D.new()
	_embers.amount = int(clampf(half_width * half_length * 0.25, 6.0, 30.0))
	_embers.lifetime = 2.2
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(half_width * 0.8, 0.1, half_length * 0.8)
	_embers.direction = Vector3.UP
	_embers.spread = 25.0
	_embers.initial_velocity_min = 0.8
	_embers.initial_velocity_max = 2.4
	_embers.gravity = Vector3(0.3, 0.6, 0.0)
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.2
	var spark := BoxMesh.new()
	spark.size = Vector3(0.08, 0.08, 0.08)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	spark.material = m
	_embers.mesh = spark
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.6, 0.9, 0.4, 1.0), Color(1.2, 0.4, 0.1, 0.9), Color(0.5, 0.1, 0.05, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_embers.color_ramp = g
	_embers.position.y = 0.2
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)


func _process(delta: float) -> void:
	_age += delta
	if _light != null:
		_light.light_energy = 1.4 + 0.3 * sin(_age * 2.3 + position.x)
	if lifetime > 0.0:
		var left := lifetime - _age
		if left < 2.0:   # cooling down
			var k := maxf(left / 2.0, 0.0)
			_mat.set_shader_parameter("heat", heat * k)
			if _light != null:
				_light.light_energy *= k
			if _embers != null:
				_embers.emitting = false
		if left <= 0.0:
			queue_free()


## Still hot enough to burn?
func is_hot() -> bool:
	return lifetime <= 0.0 or _age < lifetime - 1.0


func contains(pos: Vector3) -> bool:
	var local := global_transform.affine_inverse() * pos
	return absf(local.z) < half_length and absf(local.x) < half_width and local.y < 3.0
