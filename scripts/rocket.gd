class_name Rocket
extends Node3D
## A rocket from the player's rocket launcher. Flies fast, steers a little
## towards its target, and explodes near any enemy (or after its range):
## full damage to what it hits, splash damage around it. Rockets ignore the
## trucks' armour against the auto-gun, so they're the heavy hitter.

const SPEED := 55.0
const TURN_RATE := 2.5        ## Radians per second of homing.
const LIFETIME := 2.2
const HIT_RADIUS := 2.6

var target: Enemy = null
var damage: float = 60.0
var splash_damage: float = 30.0
var splash_radius: float = 5.0

var _dir: Vector3 = Vector3.FORWARD
var _time: float = 0.0
var _exploded: bool = false


func launch(from: Vector3, direction: Vector3) -> void:
	global_position = from
	_dir = direction.normalized()
	look_at(global_position + _dir, Vector3.UP)


func _ready() -> void:
	var body := Art.cylinder(self, 0.12, 0.9, Vector3.ZERO, Art.mat(Art.BRASS, 0.4, 0.8), 6)
	body.rotation.x = PI / 2.0
	var tip := Art.cone(self, 0.12, 0.3, Vector3(0, 0, -0.6), Art.mat(Art.RUSTBORN_RED))
	tip.rotation.x = -PI / 2.0
	var flame_mat := Art.neon(Color(1.0, 0.55, 0.15), 4.0)
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame := Art.cone(self, 0.14, 0.5, Vector3(0, 0, 0.65), flame_mat)
	flame.rotation.x = PI / 2.0
	var trail := CPUParticles3D.new()
	trail.amount = 24
	trail.lifetime = 0.6
	trail.local_coords = false
	trail.direction = Vector3(0, 0.2, 1)
	trail.spread = 10.0
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.5
	trail.gravity = Vector3(0, 0.5, 0)
	var puff := SphereMesh.new()
	puff.radius = 0.15
	puff.height = 0.3
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Art.mat(Color(0.75, 0.72, 0.68), 1.0)
	trail.mesh = puff
	trail.scale_amount_min = 1.0
	trail.scale_amount_max = 2.0
	trail.position = Vector3(0, 0, 0.7)
	add_child(trail)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_time += delta
	# Home in a little on a living target.
	if target != null and is_instance_valid(target) and target.is_alive():
		var want := (target.global_position - global_position).normalized()
		var angle := _dir.angle_to(want)
		if angle > 0.001:
			var axis := _dir.cross(want).normalized()
			if axis.length() > 0.5:
				_dir = _dir.rotated(axis, minf(angle, TURN_RATE * delta)).normalized()
	global_position += _dir * SPEED * delta
	look_at(global_position + _dir, Vector3.UP)
	if global_position.y < 0.2 or _time > LIFETIME:
		_explode(null)
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and e.is_alive() and e.global_position.distance_to(global_position) < HIT_RADIUS:
			_explode(e)
			return


func _explode(direct: Enemy) -> void:
	_exploded = true
	Sfx.play("explosion", global_position)
	if direct != null:
		direct.take_hit(damage * direct.special_damage_factor, global_position)
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or e == direct or not e.is_alive():
			continue
		var d := e.global_position.distance_to(global_position)
		if d < splash_radius:
			e.take_hit(splash_damage * (1.0 - d / splash_radius * 0.5) * e.special_damage_factor, global_position)
	# Flash, then remove.
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.6, 0.2, 0.85)
	var flash := Art.lumpy_sphere(self, 1.0, 2.0, Vector3.ZERO, mat)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * splash_radius, 0.25)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tween.tween_interval(0.5)   # let the smoke trail settle
	tween.tween_callback(queue_free)
