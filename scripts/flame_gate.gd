class_name FlameGate
extends Node3D
## A furnace flame gate across the road inside Gearjaw (Mission 4, the Furnace
## Gate). It fires on a rhythm: OFF_TIME off, then ON_TIME of flame across the
## whole road. For the last WARN_TIME before it fires, the grates glow orange.
## Driving through the flame: DAMAGE (once per burst) and a shove.
## Origin on the road centre, facing along the track.

const OFF_TIME := 2.0
const ON_TIME := 1.5
const WARN_TIME := 0.8
const DAMAGE := 20.0
const HALF_DEPTH := 2.5          ## Along the road.
const HALF_WIDTH := Track.WIDTH * 0.5 + 1.0

var car: Car
## Seconds into the cycle at the start (so the gates don't all fire together).
var phase: float = 0.0
var active: bool = false

var _t: float = 0.0
var _hit_this_burst: bool = false
var _flames: Array[MeshInstance3D] = []
var _flame_mat: StandardMaterial3D
var _grate_mat: StandardMaterial3D
var _was_on: bool = false


func _ready() -> void:
	add_to_group("flame_gates")
	_t = phase
	var iron := Art.mat(Art.OIL.lightened(0.1), 0.7, 0.5)
	var rust := Art.mat(Art.RUST.darkened(0.2))
	# Burner posts on both sides and a pipe over the road.
	for x: float in [-HALF_WIDTH - 0.5, HALF_WIDTH + 0.5]:
		Art.box(self, Vector3(1.4, 7.0, 1.4), Vector3(x, 3.5, 0), rust)
	Art.box(self, Vector3(HALF_WIDTH * 2.0 + 2.0, 0.8, 0.8), Vector3(0, 7.2, 0), iron)
	# Grates in the road: they glow before the flame comes.
	_grate_mat = Art.neon(Color(1.0, 0.45, 0.1), 0.0)
	_grate_mat.albedo_color = Color(0.2, 0.15, 0.12)
	var grate := Art.box(self, Vector3(HALF_WIDTH * 2.0, 0.08, HALF_DEPTH * 1.2), Vector3(0, 0.05, 0), _grate_mat)
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Flame columns.
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_mat.albedo_color = Color(1.0, 0.5, 0.12, 0.75)
	_flame_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var x := -HALF_WIDTH + 1.5
	while x <= HALF_WIDTH - 1.0:
		var f := Art.cone(self, 1.3, 5.0, Vector3(x, 2.5, 0), _flame_mat)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		_flames.append(f)
		x += 2.6


## Seconds until the flame comes on (0 while it's on).
func time_to_on() -> float:
	var c := fmod(_t, OFF_TIME + ON_TIME)
	return 0.0 if c >= OFF_TIME else OFF_TIME - c


func is_on() -> bool:
	return fmod(_t, OFF_TIME + ON_TIME) >= OFF_TIME


## Seconds the flame stays on (0 while it's off).
func time_left_on() -> float:
	var c := fmod(_t, OFF_TIME + ON_TIME)
	return OFF_TIME + ON_TIME - c if c >= OFF_TIME else 0.0


func _physics_process(delta: float) -> void:
	if not active:
		return
	_t += delta
	var on := is_on()
	var warn := not on and time_to_on() < WARN_TIME
	_grate_mat.emission_energy_multiplier = 4.0 if on else (3.0 * (1.0 - time_to_on() / WARN_TIME) if warn else 0.0)
	if on != _was_on:
		_was_on = on
		_hit_this_burst = false
		for f in _flames:
			f.visible = on
		if on:
			Sfx.play("steam_blast", global_position, -2.0, 0.6)
	if on:
		var flicker := 0.85 + 0.3 * randf()
		for f in _flames:
			f.scale = Vector3(1.0, flicker, 1.0)
	if on and not _hit_this_burst and car != null and not car.is_wrecked:
		var local := global_transform.affine_inverse() * car.model.global_position
		if absf(local.z) < HALF_DEPTH and absf(local.x) < HALF_WIDTH and local.y < 6.0:
			_hit_this_burst = true
			car.take_damage(DAMAGE, "flame")
			car.shove(global_basis.z * 6.0 + Vector3.UP * 2.0)   # pushed back, the way you came
