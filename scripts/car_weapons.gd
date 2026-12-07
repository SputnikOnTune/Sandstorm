class_name CarWeapons
extends Node3D
## Auto-aim main gun (fires at the nearest enemy ahead, no aiming needed)
## and the one-button special weapon: a steam blast with a cooldown.

signal special_used(cooldown: float)

@export_group("Auto-gun")
@export var gun_range: float = 60.0
@export var gun_cone_deg: float = 35.0   ## Half-angle of the "ahead" cone.
@export var fire_interval: float = 0.12
@export var gun_damage: float = 3.0

@export_group("Special weapon")
## "steam" (steam blast around the car) or "rockets" (rocket launcher). One or the other.
@export_enum("steam", "rockets") var special_kind: String = "steam"
@export var special_cooldown: float = 5.0

@export_group("Steam blast")
@export var special_radius: float = 14.0
@export var special_damage: float = 35.0

@export_group("Rocket launcher")
@export var rocket_damage: float = 60.0
@export var rocket_splash_damage: float = 30.0
@export var rocket_splash_radius: float = 5.0

var car: Car
var current_target: Enemy = null
var special_remaining: float = 0.0

var _fire_timer: float = 0.0
var _tracer_material: StandardMaterial3D


func _ready() -> void:
	_tracer_material = Art.neon(Art.COPPER.lightened(0.4), 4.0)
	_tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _physics_process(delta: float) -> void:
	if car == null or car.is_wrecked or not car.controls_enabled:
		current_target = null
		return
	_fire_timer -= delta
	if special_remaining > 0.0 and special_remaining - delta <= 0.0:
		Sfx.play("special_ready")
	special_remaining = maxf(special_remaining - delta, 0.0)

	current_target = _find_target()
	_aim_turret(delta)
	if current_target != null and _fire_timer <= 0.0:
		_fire_timer = fire_interval
		_fire()

	if PlayerInput.consume_special() and special_remaining <= 0.0:
		if special_kind == "rockets":
			_fire_rocket()
		else:
			_steam_blast()


## Nearest living enemy inside the cone in front of the car.
func _find_target() -> Enemy:
	var origin := car.model.global_position
	var forward := car.get_forward()
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var cos_limit := cos(deg_to_rad(gun_cone_deg))
	var best: Enemy = null
	var best_dist := gun_range
	for node in get_tree().get_nodes_in_group("enemies"):
		var t := node as Enemy
		if t == null or not t.is_alive():
			continue
		var to_target := t.global_position - origin
		var dist := to_target.length()
		if dist > best_dist or dist < 0.5:
			continue
		var flat_dir := Vector3(to_target.x, 0.0, to_target.z).normalized()
		if flat_dir.dot(flat_forward) < cos_limit:
			continue
		if not _has_line_of_sight(t):
			continue   # e.g. behind the tanker: pick something the gun can actually hit
		best = t
		best_dist = dist
	return best


## A rocket goes for the nearest "rocket_priority" enemy ahead (within
## ROCKET_LOCK_RANGE and the gun's cone), otherwise for the gun's target.
const ROCKET_LOCK_RANGE := 90.0

func _rocket_target() -> Enemy:
	var origin := car.model.global_position
	var forward := car.get_forward()
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var cos_limit := cos(deg_to_rad(gun_cone_deg))
	var best: Enemy = null
	var best_dist := ROCKET_LOCK_RANGE
	for node in get_tree().get_nodes_in_group("enemies"):
		var t := node as Enemy
		if t == null or not t.rocket_priority or not t.is_alive():
			continue
		var to_target := t.global_position - origin
		var dist := to_target.length()
		var flat_dir := Vector3(to_target.x, 0.0, to_target.z).normalized()
		if dist < best_dist and flat_dir.dot(flat_forward) >= cos_limit:
			best = t
			best_dist = dist
	return best if best != null else current_target


func _has_line_of_sight(target: Enemy) -> bool:
	var query := PhysicsRayQueryParameters3D.create(car.muzzle.global_position, target.global_position + Vector3.UP * 0.3)
	query.exclude = [car.ball.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit["collider"] == target


func _aim_turret(delta: float) -> void:
	var desired := 0.0
	if current_target != null:
		var dir := current_target.global_position - car.turret.global_position
		var local := car.model.global_basis.inverse() * dir
		desired = atan2(-local.x, -local.z)
	car.turret.rotation.y = lerp_angle(car.turret.rotation.y, desired, clampf(15.0 * delta, 0.0, 1.0))


func _fire() -> void:
	var from := car.muzzle.global_position
	var aim := current_target.global_position + Vector3.UP * 0.3
	var query := PhysicsRayQueryParameters3D.create(from, aim)
	query.exclude = [car.ball.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end := aim
	if hit.is_empty():
		current_target.take_hit(gun_damage * current_target.gun_damage_factor, aim)
	else:
		end = hit["position"]
		var collider: Object = hit["collider"]
		if collider is Enemy:
			(collider as Enemy).take_hit(gun_damage * (collider as Enemy).gun_damage_factor, end)
	_spawn_tracer(from, end)
	Sfx.play("gun", from)


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, 1.0)
	mesh.material = _tracer_material
	var tracer := MeshInstance3D.new()
	tracer.mesh = mesh
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(tracer)
	tracer.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	tracer.scale = Vector3(1.0, 1.0, length)
	get_tree().create_timer(0.05).timeout.connect(tracer.queue_free)


## Label for the special-weapon button.
func special_label() -> String:
	return "ROCKET" if special_kind == "rockets" else "STEAM"


## Rocket launcher: one rocket at the auto-gun's target (or straight ahead).
func _fire_rocket() -> void:
	special_remaining = special_cooldown
	special_used.emit(special_cooldown)
	var from := car.model.global_transform * Vector3(0.55, 1.25, -0.6)   # the rocket pod on the roll cage
	var dir := car.get_forward()
	var target := _rocket_target()
	if target != null:
		dir = (target.global_position + Vector3.UP * 0.5 - from).normalized()
	var rocket := Rocket.new()
	rocket.target = target
	rocket.damage = rocket_damage
	rocket.splash_damage = rocket_splash_damage
	rocket.splash_radius = rocket_splash_radius
	get_tree().current_scene.add_child(rocket)
	rocket.launch(from, dir)
	Sfx.play("rocket_launch", from)


func _steam_blast() -> void:
	special_remaining = special_cooldown
	special_used.emit(special_cooldown)
	var center := car.model.global_position
	for node in get_tree().get_nodes_in_group("enemies"):
		var t := node as Enemy
		if t != null and t.is_alive() and t.global_position.distance_to(center) <= special_radius:
			t.take_hit(special_damage * t.special_damage_factor, t.global_position)
	_spawn_blast_fx(center)
	Sfx.play("steam_blast", center)


func _spawn_blast_fx(center: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.95, 0.85, 0.6)   # warm steam
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = material
	var fx := MeshInstance3D.new()
	fx.mesh = mesh
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(fx)
	fx.global_position = center
	fx.scale = Vector3.ONE * 0.5
	var tween := fx.create_tween()
	tween.tween_property(fx, "scale", Vector3.ONE * special_radius, 0.35)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(fx.queue_free)
