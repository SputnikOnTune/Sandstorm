class_name SlagGeyser
extends Node3D
## A vent in the slag field (the Slag Run, zone 2). It sleeps as a dark crusted
## mound with a faint glow, then warns (glows bright and bubbles for WARN s),
## then throws up a column of molten slag for ERUPT s: inside RADIUS that burns
## (DAMAGE, once per eruption) and throws the car up and sideways.
## The mission gives it the car; it runs on its own timer (period + phase).

const WARN := 1.2
const ERUPT := 1.0
const RADIUS := 4.0
const DAMAGE := 22.0

var car: Car
var period: float = 4.5          ## Seconds between eruptions (sleep + warn + erupt).
var phase: float = 0.0           ## Start offset, so neighbouring vents take turns.
var active: bool = false

var _time: float = 0.0
var _hit_this_time: bool = false
var _mouth: ShaderMaterial
var _cracks: StandardMaterial3D
var _ring: StandardMaterial3D
var _column: Node3D                       # pivot at the mouth; scaled up and down
var _spout_mats: Array[ShaderMaterial] = []
var _bubbles: CPUParticles3D
var _splash: CPUParticles3D
var _light: OmniLight3D
var _was_erupting: bool = false
var _was_warning: bool = false

const COLUMN_HEIGHT := 14.0
const SPOUT := preload("res://shaders/slag_spout.gdshader")


func _ready() -> void:
	add_to_group("geysers")
	_time = phase
	# A crusted cone of old slag with a pool of melt in its mouth.
	var crust := Art.mat(Color("1c110d"), 1.0)
	crust.metallic_specular = 0.1
	Art.lumpy_sphere(self, RADIUS * 0.55, 0.9, Vector3(0, 0.0, 0), crust)
	for k in 5:   # lumps round the rim
		var a := TAU * (k + randf() * 0.4) / 5.0
		var size := randf_range(0.45, 0.7)
		var lump := Art.lumpy_sphere(self, size, size, Vector3(cos(a), 0.3, sin(a)) * Vector3(RADIUS * 0.42, 1.0, RADIUS * 0.42), crust)
		lump.scale = Vector3(1.3, 0.7, 1.0)
	_mouth = ShaderMaterial.new()
	_mouth.shader = SlagPool.SHADER
	_mouth.set_shader_parameter("heat", 0.35)
	_mouth.set_shader_parameter("scale", 1.6)
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 0.36
	disc.bottom_radius = RADIUS * 0.36
	disc.height = 0.05
	disc.radial_segments = 14
	var mouth := MeshInstance3D.new()
	mouth.mesh = disc
	mouth.material_override = _mouth
	mouth.position.y = 0.44
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mouth)
	# Glowing cracks in the ground out to where the eruption reaches.
	_cracks = Art.neon(Color(1.0, 0.4, 0.1), 0.4)
	_cracks.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 7:
		var a := TAU * (k + randf() * 0.6) / 7.0
		var length := randf_range(RADIUS * 0.45, RADIUS * 0.75)
		var mid := Vector3(cos(a), 0, sin(a)) * (RADIUS * 0.3 + length * 0.5)
		var crack := Art.box(self, Vector3(0.12, 0.03, length), mid + Vector3(0, 0.04, 0), _cracks)
		crack.rotation.y = -a + PI / 2.0 + randf_range(-0.2, 0.2)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A warning ring on the road: how far the eruption reaches.
	_ring = Art.neon(Color(1.0, 0.45, 0.1), 1.2)
	_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.albedo_color.a = 0.2
	var ring := Art.cylinder(self, RADIUS, 0.03, Vector3(0, 0.04, 0), _ring, 24)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The column: an outer shell of melt round a white-hot core, tapering up.
	_column = Node3D.new()
	_column.position.y = 0.4
	_column.visible = false
	add_child(_column)
	for layer in 2:
		var m := ShaderMaterial.new()
		m.shader = SPOUT
		m.set_shader_parameter("core", 1.0 if layer == 1 else 0.3)
		m.set_shader_parameter("speed", 4.5 if layer == 1 else 3.2)
		var cyl := CylinderMesh.new()
		var r := RADIUS * (0.42 if layer == 0 else 0.26)
		cyl.bottom_radius = r
		cyl.top_radius = r * 0.55
		cyl.height = COLUMN_HEIGHT * (1.0 if layer == 0 else 0.85)
		cyl.radial_segments = 12
		cyl.rings = 2
		cyl.cap_top = false
		cyl.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = m
		mi.position.y = cyl.height * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_column.add_child(mi)
		_spout_mats.append(m)
	var blob_mat := Art.neon(Color(1.0, 0.5, 0.12), 3.0)
	blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var blob := SphereMesh.new()
	blob.radius = 0.3
	blob.height = 0.6
	blob.radial_segments = 6
	blob.rings = 3
	blob.material = blob_mat
	# Bubbles in the mouth while it warns.
	_bubbles = CPUParticles3D.new()
	_bubbles.amount = 24
	_bubbles.lifetime = 0.8
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = RADIUS * 0.3
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 25.0
	_bubbles.initial_velocity_min = 3.0
	_bubbles.initial_velocity_max = 7.0
	_bubbles.gravity = Vector3(0, -9, 0)
	_bubbles.mesh = blob
	_bubbles.position = Vector3(0, 0.6, 0)
	_bubbles.emitting = false
	add_child(_bubbles)
	# Blobs thrown out of the top that rain down round the vent.
	_splash = CPUParticles3D.new()
	_splash.amount = 40
	_splash.lifetime = 1.6
	_splash.local_coords = false
	_splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_splash.emission_sphere_radius = 0.8
	_splash.direction = Vector3.UP
	_splash.spread = 70.0
	_splash.initial_velocity_min = 4.0
	_splash.initial_velocity_max = 9.0
	_splash.gravity = Vector3(0, -16, 0)
	_splash.scale_amount_min = 0.6
	_splash.scale_amount_max = 1.8
	_splash.mesh = blob
	_splash.position = Vector3(0, COLUMN_HEIGHT * 0.85, 0)
	_splash.emitting = false
	add_child(_splash)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.18)
	_light.light_energy = 0.0
	_light.omni_range = 16.0
	_light.position = Vector3(0, 3.0, 0)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 80.0
	_light.distance_fade_length = 30.0
	add_child(_light)


func is_warning() -> bool:
	var t := fmod(_time, period)
	return active and t >= period - ERUPT - WARN and t < period - ERUPT


func is_erupting() -> bool:
	return active and fmod(_time, period) >= period - ERUPT


func _physics_process(delta: float) -> void:
	if not active:
		return
	_time += delta
	var warning := is_warning()
	var erupting := is_erupting()
	if warning and not _was_warning:
		Sfx.play("charge_beep", global_position, 0.0, 0.55)
	if erupting and not _was_erupting:
		_hit_this_time = false
		Sfx.play("steam_blast", global_position, 0.0, 0.7)
	_bubbles.emitting = warning
	_column.visible = erupting
	var heat := 0.35
	var glow := 0.4
	if erupting:
		var t := (fmod(_time, period) - (period - ERUPT)) / ERUPT
		# Shoots up fast, holds, then sinks back into the mouth.
		var h := clampf(t * 5.0, 0.05, 1.0) * clampf((1.0 - t) * 3.0, 0.0, 1.0)
		var wobble := 1.0 + 0.06 * sin(_time * 30.0)
		_column.scale = Vector3(wobble, maxf(h, 0.02), wobble)
		_splash.emitting = t > 0.15 and t < 0.75
		_splash.position.y = COLUMN_HEIGHT * 0.85 * h
		heat = 1.0
		glow = 3.5
		_light.light_energy = 4.0 * (0.85 + 0.15 * sin(_time * 40.0))
	elif warning:
		var w := (fmod(_time, period) - (period - ERUPT - WARN)) / WARN
		var flicker := pow(sin(_time * 25.0), 2.0)
		heat = lerpf(0.5, 1.0, w)
		glow = 0.8 + 2.5 * w * (0.5 + 0.5 * flicker)
		_light.light_energy = 1.5 * w * (0.6 + 0.4 * flicker)
	else:
		_splash.emitting = false
		_light.light_energy = 0.2
	_mouth.set_shader_parameter("heat", heat)
	_cracks.emission_energy_multiplier = glow
	_ring.albedo_color.a = 0.2 + 0.4 * clampf(glow / 3.5, 0.0, 1.0)
	if _was_erupting and not erupting:
		Fx.smoke_puff(get_parent(), global_position + Vector3(0, 2.0, 0), 1.3)
	if erupting and not _was_erupting:
		Fx.sparks(get_parent(), global_position + Vector3(0, 1.0, 0), 2.2)
	_was_warning = warning
	_was_erupting = erupting
	if erupting and not _hit_this_time and car != null and not car.is_wrecked:
		var d := car.model.global_position - global_position
		d.y = 0.0
		if d.length() < RADIUS:
			_hit_this_time = true
			car.take_damage(DAMAGE, "geyser")
			var side := d.normalized() if d.length() > 0.3 else global_basis.x
			car.shove(side * 5.0 + Vector3.UP * 6.0)
