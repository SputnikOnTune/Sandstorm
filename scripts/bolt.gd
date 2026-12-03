class_name Bolt
extends MeshInstance3D
## Enemy projectile: a glowing slug that flies straight and is easy to see,
## so the player can steer out of its way. Hurts the car on contact.

const HIT_RADIUS := 1.7

var car: Car
var damage: float = 5.0
var _velocity: Vector3 = Vector3.ZERO
var _life: float = 2.0


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.35, 0.35, 1.4)
	var glow := Art.neon(Color(1.0, 0.4, 0.1), 5.0)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = glow
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func launch(from: Vector3, target: Vector3, speed: float) -> void:
	var dir := (target - from).normalized()
	_velocity = dir * speed
	global_transform = Transform3D(Basis.looking_at(dir), from)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var from := global_position
	var to := from + _velocity * delta
	if car != null and not car.is_wrecked:
		var c := car.model.global_position
		if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) < HIT_RADIUS:
			car.take_damage(damage, "turret")
			queue_free()
			return
	global_position = to
