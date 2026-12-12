class_name Fx
extends RefCounted
## One-shot impact effects built in code: sparks for hits and rams, a fireball
## with smoke and a scorch mark for wrecks, and a smoke trail for a wrecked car.
## Everything frees itself; a cap keeps the count low for phones.

## Most effects alive at once; past this, new sparks are skipped.
const MAX_ACTIVE := 40
## Scorch marks kept on the ground; the oldest fades when a new one lands.
const MAX_SCORCHES := 12
const SCORCH_LIFE := 14.0

const SPARK_HOT := Color(1.0, 0.92, 0.55)
const SPARK_MID := Color(1.0, 0.55, 0.12)
const SPARK_COOL := Color(0.75, 0.18, 0.05, 0.0)

static var _active: int = 0
static var _scorches: Array = []
static var _spark_mat: StandardMaterial3D
static var _smoke_mat: StandardMaterial3D
static var _spark_mesh: BoxMesh
static var _smoke_mesh: SphereMesh


## A burst of hot metal chips (a gun hit, a ram, blades). `strength` ~0.5..2.
static func sparks(parent: Node, at: Vector3, strength: float = 1.0, up: Vector3 = Vector3.UP) -> void:
	if parent == null or _active >= MAX_ACTIVE:
		return
	var p := _particles(_spark_material(), _spark_box())
	p.amount = clampi(int(10.0 * strength), 4, 32)
	p.lifetime = 0.35 + 0.15 * strength
	p.direction = up.normalized()
	p.spread = 70.0
	p.initial_velocity_min = 5.0 * strength
	p.initial_velocity_max = 11.0 * strength + 2.0
	p.gravity = Vector3(0, -16, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4 * sqrt(strength)
	p.particle_flag_align_y = true
	p.color_ramp = _ramp([SPARK_HOT, SPARK_MID, SPARK_COOL], [0.0, 0.35, 1.0])
	_spawn(parent, p, at, p.lifetime + 0.1)
	if strength >= 1.0:
		_flash(parent, at, SPARK_MID, 2.0 * strength, 4.0 + 2.0 * strength, 0.12)


## A wreck: flash, an expanding fireball, embers, a column of smoke and a
## scorch on the ground. `size` 1 is a bike or buggy, 2.5 a war rig.
static func explosion(parent: Node, at: Vector3, size: float = 1.0) -> void:
	if parent == null:
		return
	_flash(parent, at + Vector3(0, 1, 0), Color(1.0, 0.6, 0.2), 6.0 * size, 8.0 + 6.0 * size, 0.35)
	_fireball(parent, at + Vector3(0, 0.6 * size, 0), size)
	var embers := _particles(_spark_material(), _spark_box())
	embers.amount = int(14 * size) + 6
	embers.lifetime = 0.9
	embers.direction = Vector3.UP
	embers.spread = 80.0
	embers.initial_velocity_min = 6.0 * size
	embers.initial_velocity_max = 14.0 * size
	embers.gravity = Vector3(0, -12, 0)
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.2
	embers.particle_flag_align_y = true
	embers.color_ramp = _ramp([SPARK_HOT, SPARK_MID, SPARK_COOL], [0.0, 0.4, 1.0])
	_spawn(parent, embers, at + Vector3(0, 0.8, 0), 1.0)
	smoke_puff(parent, at + Vector3(0, 0.8 * size, 0), size)
	scorch(parent, at, size)


## Dark smoke rolling up and spreading out, then gone.
static func smoke_puff(parent: Node, at: Vector3, size: float = 1.0) -> void:
	if parent == null:
		return
	var p := _particles(_smoke_material(), _smoke_ball())
	p.amount = int(8 * size) + 4
	p.lifetime = 2.2
	p.explosiveness = 0.75
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5 * size
	p.gravity = Vector3(0, 1.2, 0)
	p.damping_min = 0.6
	p.damping_max = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6 * size
	p.scale_amount_min = 0.8 * size
	p.scale_amount_max = 1.6 * size
	p.scale_amount_curve = _grow_curve()
	p.color_ramp = _ramp([Color(0.35, 0.2, 0.1, 0.9), Color(0.12, 0.1, 0.09, 0.75), Color(0.2, 0.18, 0.16, 0.0)], [0.0, 0.3, 1.0])
	_spawn(parent, p, at, p.lifetime + 0.2)


## A soot stain on the ground below `at`, faded after a while.
static func scorch(parent: Node, at: Vector3, size: float = 1.0) -> void:
	var p3 := parent as Node3D
	if p3 == null or not p3.is_inside_tree():
		return
	var ground := at
	var space := p3.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2, 0), at - Vector3(0, 8, 0), 1)
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		return
	ground = hit["position"]
	var normal: Vector3 = hit["normal"]
	var mark := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	var r := 1.4 * size
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.02
	disc.radial_segments = 10
	disc.rings = 1
	mark.mesh = disc
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.05, 0.04, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = m
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	var right := normal.cross(Vector3.FORWARD)
	if right.length() < 0.1:
		right = normal.cross(Vector3.RIGHT)
	right = right.normalized()
	mark.global_transform = Transform3D(Basis(right, normal, right.cross(normal)), ground + normal * 0.04)
	mark.rotate_object_local(Vector3.UP, randf() * TAU)
	mark.scale = Vector3(1.0, 1.0, randf_range(0.7, 1.0))
	var kept: Array = []
	for n in _scorches:
		if is_instance_valid(n):
			kept.append(n)
	_scorches = kept
	if _scorches.size() >= MAX_SCORCHES:
		var old: Object = _scorches.pop_front()
		(old as Node).queue_free()
	_scorches.append(mark)
	var tw := mark.create_tween()
	tw.tween_interval(SCORCH_LIFE)
	tw.tween_property(m, "albedo_color:a", 0.0, 3.0)
	tw.tween_callback(mark.queue_free)


## A smoke trail that keeps rising from `node` (a wrecked car) until it is freed.
static func burning(node: Node3D, offset: Vector3 = Vector3(0, 1.2, 0)) -> CPUParticles3D:
	var p := _particles(_smoke_material(), _smoke_ball())
	p.one_shot = false
	p.explosiveness = 0.0
	p.amount = 16
	p.lifetime = 2.0
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, 1.0, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.scale_amount_curve = _grow_curve()
	p.color_ramp = _ramp([Color(1.0, 0.45, 0.1, 0.9), Color(0.12, 0.1, 0.09, 0.8), Color(0.2, 0.18, 0.16, 0.0)], [0.0, 0.15, 1.0])
	p.local_coords = false
	p.position = offset
	p.emitting = true
	node.add_child(p)
	return p


# --- building blocks ---------------------------------------------------------

static func _spawn(parent: Node, node: Node3D, at: Vector3, life: float) -> void:
	_active += 1
	parent.add_child(node)
	node.global_position = at
	if node is CPUParticles3D:
		(node as CPUParticles3D).emitting = true
	node.tree_exited.connect(func() -> void: _active -= 1)
	node.get_tree().create_timer(life).timeout.connect(node.queue_free)


static func _particles(_material: Material, mesh: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.local_coords = false
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _fireball(parent: Node, at: Vector3, size: float) -> void:
	# An orange shell around a white-hot core; both swell and burn out to red.
	_fire_shell(parent, at, size * 2.3, Color(1.0, 0.5, 0.12, 0.9), Color(0.7, 0.12, 0.03, 0.0), 0.55)
	_fire_shell(parent, at + Vector3(0, 0.2 * size, 0), size * 1.4, Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.45, 0.08, 0.0), 0.35)


static func _fire_shell(parent: Node, at: Vector3, grow_to: float, hot: Color, burnt: Color, time: float) -> void:
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 5
	ball.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = hot
	ball.material_override = m
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spawn(parent, ball, at, time + 0.1)
	ball.scale = Vector3.ONE * grow_to * 0.15
	ball.rotation = Vector3(randf(), randf(), randf()) * TAU
	var tw := ball.create_tween().set_parallel()
	tw.tween_property(ball, "scale", Vector3.ONE * grow_to, time * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color", burnt, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


static func _flash(parent: Node, at: Vector3, color: Color, energy: float, reach: float, time: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	_spawn(parent, light, at, time + 0.05)
	light.create_tween().tween_property(light, "light_energy", 0.0, time)


static func _ramp(colors: Array, offsets: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	return g


static func _grow_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.4))
	c.add_point(Vector2(0.4, 0.9))
	c.add_point(Vector2(1.0, 1.0))
	return c


static func _spark_material() -> StandardMaterial3D:
	if _spark_mat == null:
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spark_mat.vertex_color_use_as_albedo = true
	return _spark_mat


static func _smoke_material() -> StandardMaterial3D:
	if _smoke_mat == null:
		_smoke_mat = StandardMaterial3D.new()
		_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_mat.vertex_color_use_as_albedo = true
		_smoke_mat.roughness = 1.0
	return _smoke_mat


static func _spark_box() -> BoxMesh:
	if _spark_mesh == null:
		_spark_mesh = BoxMesh.new()
		_spark_mesh.size = Vector3(0.06, 0.24, 0.06)
		_spark_mesh.material = _spark_material()
	return _spark_mesh


static func _smoke_ball() -> SphereMesh:
	if _smoke_mesh == null:
		_smoke_mesh = SphereMesh.new()
		_smoke_mesh.radius = 0.6
		_smoke_mesh.height = 1.2
		_smoke_mesh.radial_segments = 6
		_smoke_mesh.rings = 3
		_smoke_mesh.material = _smoke_material()
	return _smoke_mesh
