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
var _glow: StandardMaterial3D
var _column: MeshInstance3D
var _bubbles: CPUParticles3D
var _was_erupting: bool = false
var _was_warning: bool = false


func _ready() -> void:
	add_to_group("geysers")
	_time = phase
	var crust := Art.mat(Color("2e1d16"), 1.0)
	Art.lumpy_sphere(self, RADIUS * 0.55, 0.9, Vector3(0, 0.0, 0), crust)
	_glow = Art.neon(Color(1.0, 0.4, 0.1), 0.6)
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mouth := Art.cylinder(self, RADIUS * 0.4, 0.2, Vector3(0, 0.42, 0), _glow, 12)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A warning ring on the road: how far the eruption reaches.
	var ring_mat := Art.neon(Color(1.0, 0.45, 0.1), 1.2)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color.a = 0.25
	var ring := Art.cylinder(self, RADIUS, 0.03, Vector3(0, 0.04, 0), ring_mat, 24)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var col_mat := Art.neon(Color(1.0, 0.5, 0.12), 3.0)
	col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_column = Art.cylinder(self, RADIUS * 0.6, 14.0, Vector3(0, 7.0, 0), col_mat, 10)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_column.visible = false
	_bubbles = CPUParticles3D.new()
	_bubbles.amount = 24
	_bubbles.lifetime = 0.8
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = RADIUS * 0.4
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 25.0
	_bubbles.initial_velocity_min = 3.0
	_bubbles.initial_velocity_max = 7.0
	_bubbles.gravity = Vector3(0, -9, 0)
	var blob := SphereMesh.new()
	blob.radius = 0.3
	blob.height = 0.6
	blob.radial_segments = 6
	blob.rings = 3
	blob.material = col_mat
	_bubbles.mesh = blob
	_bubbles.position = Vector3(0, 0.6, 0)
	_bubbles.emitting = false
	add_child(_bubbles)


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
	_was_warning = warning
	_was_erupting = erupting
	_bubbles.emitting = warning or erupting
	_column.visible = erupting
	if erupting:
		var t := (fmod(_time, period) - (period - ERUPT)) / ERUPT
		_column.scale = Vector3(1.0, clampf(t * 4.0, 0.1, 1.0) * (1.0 - maxf(t - 0.7, 0.0) * 2.0), 1.0)
	_glow.emission_energy_multiplier = 6.0 if erupting else (2.0 + 4.0 * pow(sin(_time * 25.0), 2.0) if warning else 0.6)
	if erupting and not _hit_this_time and car != null and not car.is_wrecked:
		var d := car.model.global_position - global_position
		d.y = 0.0
		if d.length() < RADIUS:
			_hit_this_time = true
			car.take_damage(DAMAGE, "geyser")
			var side := d.normalized() if d.length() > 0.3 else global_basis.x
			car.shove(side * 5.0 + Vector3.UP * 6.0)
