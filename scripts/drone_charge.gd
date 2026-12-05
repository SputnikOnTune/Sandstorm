class_name DroneCharge
extends Node3D
## A charge dropped by a Ghost Drone. A red ring on the road shows where it
## will go off; after the fuse it explodes and hurts the car if it's inside
## the ring. Steer out of the ring to dodge it.

const RADIUS := 4.5
const DAMAGE := 12.0

var car: Car
var fuse: float = 1.3
## Defaults are the Ghost Drone charge; Gearjaw's mortars and Old Mother's steam use bigger ones.
var radius: float = RADIUS
var damage: float = DAMAGE
var source: String = "drone"
var ring_color := Color(1.0, 0.15, 0.1)

var _time: float = 0.0
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _bomb: MeshInstance3D
var _drop_from: Vector3
var _exploded: bool = false
var _beeps: int = 0
const BEEP_AT := [0.0, 0.45, 0.7, 0.85, 0.95]


## Call after adding to the tree: `target` is the spot on the road, `from` the drone.
func arm(target: Vector3, from: Vector3) -> void:
	global_position = Vector3(target.x, 0.06, target.z)
	_drop_from = from


func _ready() -> void:
	add_to_group("charges")
	_ring_mat = Art.neon(ring_color, 2.0)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color.a = 0.55
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring = Art.cylinder(self, radius, 0.05, Vector3.ZERO, _ring_mat, 24)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bomb = Art.lumpy_sphere(self, 0.4, 0.8, Vector3(0, 6, 0), Art.neon(Color(1.0, 0.3, 0.1), 3.0))
	_bomb.top_level = true


func is_armed() -> bool:
	return not _exploded


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_time += delta
	var t := clampf(_time / fuse, 0.0, 1.0)
	if _beeps < BEEP_AT.size() and t >= BEEP_AT[_beeps]:
		_beeps += 1
		Sfx.play("charge_beep", global_position, 0.0, 1.0 + 0.1 * _beeps)
	# The ring pulses faster as the fuse runs down; the charge falls onto the mark.
	var pulse := 0.5 + 0.5 * sin(_time * (8.0 + 20.0 * t))
	_ring_mat.albedo_color.a = 0.3 + 0.45 * pulse
	_bomb.global_position = _drop_from.lerp(global_position + Vector3.UP * 0.4, t * t)
	if _time >= fuse:
		_explode()


func _explode() -> void:
	_exploded = true
	Sfx.play("charge_explode", global_position)
	_ring.visible = false
	_bomb.visible = false
	if car != null and not car.is_wrecked:
		var d := car.model.global_position - global_position
		d.y = 0.0
		if d.length() < radius:
			car.take_damage(damage, source)
			car.shove(d.normalized() * 4.0 + Vector3.UP * 2.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.55, 0.2, 0.8)
	var flash := Art.lumpy_sphere(self, 1.0, 2.0, Vector3(0, 1, 0), mat)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * radius, 0.3)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
