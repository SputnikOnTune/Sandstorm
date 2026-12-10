class_name ChaseCamera
extends Camera3D
## Third-person camera behind the car. Widens the field of view while boosting.
## It tells the building shader where the car is, so buildings between the
## camera and the car turn see-through around it (shaders/building.gdshader).

@export var distance: float = 9.0
@export var height: float = 4.0
@export var look_ahead: float = 6.0
@export var follow_speed: float = 6.0
@export var base_fov: float = 70.0
@export var boost_fov: float = 82.0

var car: Car
## The car position last sent to the building shader.
var occlusion_target: Vector3 = Vector3.ZERO


func snap() -> void:
	if car == null:
		return
	var flat := _flat_forward()
	global_position = car.model.global_position - flat * distance + Vector3.UP * height
	_look(flat)
	_tell_shaders()


func _physics_process(delta: float) -> void:
	if car == null:
		return
	var flat := _flat_forward()
	var target := car.model.global_position - flat * distance + Vector3.UP * height
	global_position = global_position.lerp(target, clampf(follow_speed * delta, 0.0, 1.0))
	_look(flat)
	_tell_shaders()
	var wanted_fov := boost_fov if car.is_boosting else base_fov
	fov = lerpf(fov, wanted_fov, clampf(4.0 * delta, 0.0, 1.0))


func _look(flat: Vector3) -> void:
	look_at(car.model.global_position + flat * look_ahead + Vector3.UP, Vector3.UP)


func _flat_forward() -> Vector3:
	var forward := car.get_forward()
	forward.y = 0.0
	if forward.length() < 0.01:
		return Vector3.FORWARD
	return forward.normalized()


func _tell_shaders() -> void:
	occlusion_target = car.model.global_position
	RenderingServer.global_shader_parameter_set("occlusion_target", occlusion_target)
