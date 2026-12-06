class_name SlagPool
extends Node3D
## A pool of molten slag on the Slag Run (zone 2): glowing orange under a dark
## crust rim. Driving through it burns (DAMAGE_PER_SEC) and drags a little.
## The field's pools stay; the ones the Smelter drops cool off after `lifetime`.
## The mission applies the damage (contains()). Origin on the road, facing along it.

const DAMAGE_PER_SEC := 22.0
const DRAG := 6.0                ## m/s² against the car's motion.

var half_length: float = 6.0     ## Along the road.
var half_width: float = 4.0
## Seconds until it cools and disappears (<= 0: never).
var lifetime: float = 0.0

var _glow: StandardMaterial3D
var _age: float = 0.0


func _ready() -> void:
	add_to_group("slag")
	_glow = Art.neon(Color(1.0, 0.38, 0.08), 2.2)
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pool := Art.box(self, Vector3(half_width * 2.0, 0.08, half_length * 2.0), Vector3(0, 0.05, 0), _glow)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Dark crust floating on it, and a rim round the edge.
	var crust := Art.mat(Color("2a1a14"))
	crust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var c := Art.box(self, Vector3(half_width * 0.5, 0.1, half_length * 0.35),
			Vector3(randf_range(-0.5, 0.5) * half_width, 0.08, randf_range(-0.6, 0.6) * half_length), crust)
		c.rotation.y = randf() * TAU
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in [-half_length, half_length]:
		var r := Art.box(self, Vector3(half_width * 2.0 + 0.8, 0.14, 0.6), Vector3(0, 0.07, z), crust)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-half_width, half_width]:
		var r := Art.box(self, Vector3(0.6, 0.14, half_length * 2.0), Vector3(x, 0.07, 0), crust)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_age += delta
	_glow.emission_energy_multiplier = 2.0 + 0.5 * sin(_age * 3.0 + position.x)
	if lifetime > 0.0:
		var left := lifetime - _age
		if left < 2.0:
			_glow.emission_energy_multiplier *= maxf(left / 2.0, 0.0)   # cooling down
		if left <= 0.0:
			queue_free()


## Still hot enough to burn?
func is_hot() -> bool:
	return lifetime <= 0.0 or _age < lifetime - 1.0


func contains(pos: Vector3) -> bool:
	var local := global_transform.affine_inverse() * pos
	return absf(local.z) < half_length and absf(local.x) < half_width and local.y < 3.0
