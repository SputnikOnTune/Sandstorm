class_name Car
extends Node3D
## Arcade "sphere car": an invisible rolling physics ball does the driving and
## collisions; the visible car body follows it and turns with the steering.
## This keeps handling forgiving and easy to tune (see docs/prototype.md).

signal health_changed(value: float, max_value: float)
signal wrecked

@export_group("Driving")
@export var accel: float = 55.0          ## Top speed ≈ 30 m/s with these values.
@export var boost_accel: float = 90.0     ## Boost top speed ≈ 48 m/s.
@export var reverse_accel: float = 25.0
@export var brake_accel: float = 70.0
@export var drag: float = 1.5
@export var grip: float = 6.0            ## Higher = less sideways sliding.
@export var steer_speed: float = 2.4     ## Turn rate at full lock (rad/s).
@export var air_control: float = 0.3

@export_group("Boost")
@export var boost_max: float = 100.0
@export var boost_drain: float = 40.0    ## Per second while boosting.
@export var boost_regen: float = 12.0    ## Per second while not boosting.

@export_group("Health & ramming")
@export var max_health: float = 100.0
@export var ram_min_speed: float = 8.0   ## m/s needed for a ram to count.
@export var ram_damage_per_speed: float = 2.0
@export var ram_self_damage_per_speed: float = 0.15

const BALL_RADIUS := 1.0
const MAX_BUMP_UP_SPEED := 2.5

var ball: RigidBody3D
var model: Node3D
var turret: Node3D
var muzzle: Node3D
var weapons: CarWeapons
var _crates: Array[MeshInstance3D] = []

var health: float
var boost_meter: float
var is_boosting: bool = false
var is_wrecked: bool = false
## False during countdowns and result screens: the car ignores player input.
var controls_enabled: bool = true
## Heading at spawn (radians around Y; 0 = facing -Z). Set before adding to the tree.
var start_yaw: float = 0.0
## Extra acceleration applied this physics frame (e.g. a harpoon pulling). Reset every frame.
var external_accel: Vector3 = Vector3.ZERO
## Seconds left on an oil slick: less grip and steering.
var oil_timer: float = 0.0
## Seconds since the car last took damage (for the HUD's hit flash).
var time_since_damage: float = 99.0
## Damage taken per source ("turret", "bike", "harpoon"…), for balancing.
var damage_by_source: Dictionary = {}

var _yaw: float = 0.0
var _ram_cooldown: float = 0.0
var _bump_timer: float = 0.0   # After touching an enemy: don't let the car get launched upwards.
var _spawn: Vector3
var _engine_low: AudioStreamPlayer3D
var _engine_high: AudioStreamPlayer3D
var _was_boosting: bool = false


func _ready() -> void:
	health = max_health
	boost_meter = boost_max
	_spawn = global_position
	_yaw = start_yaw
	_build_ball()
	_build_model()
	weapons = CarWeapons.new()
	weapons.name = "Weapons"
	weapons.car = self
	add_child(weapons)
	_engine_low = Sfx.loop("engine_low", model)
	_engine_high = Sfx.loop("engine_high", model)


func get_speed() -> float:
	return ball.linear_velocity.length()


func get_forward() -> Vector3:
	return -model.global_basis.z


func take_damage(amount: float, source: String = "other") -> void:
	if is_wrecked:
		return
	damage_by_source[source] = float(damage_by_source.get(source, 0.0)) + minf(amount, health)
	health = maxf(health - amount, 0.0)
	time_since_damage = 0.0
	health_changed.emit(health, max_health)
	if amount >= 2.0:
		Sfx.play("ram", model.global_position, -4.0)
	if health <= 0.0:
		is_wrecked = true
		Sfx.play("explosion_big", model.global_position)
		Sfx.stop_loops(model)
		wrecked.emit()


func _physics_process(delta: float) -> void:
	_ram_cooldown = maxf(_ram_cooldown - delta, 0.0)
	oil_timer = maxf(oil_timer - delta, 0.0)
	if _bump_timer > 0.0:
		_bump_timer -= delta
		if ball.linear_velocity.y > MAX_BUMP_UP_SPEED:
			ball.linear_velocity.y = MAX_BUMP_UP_SPEED
	time_since_damage += delta
	var oiled := oil_timer > 0.0

	if ball.global_position.y < -20.0:
		_respawn()

	# Ground check straight down from the ball.
	var query := PhysicsRayQueryParameters3D.create(
		ball.global_position,
		ball.global_position + Vector3.DOWN * (BALL_RADIUS + 0.6))
	query.exclude = [ball.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var on_ground := not hit.is_empty()
	var normal := Vector3.UP
	if on_ground:
		normal = hit["normal"]

	var vel := ball.linear_velocity
	var forward := get_forward()
	var forward_speed := vel.dot(forward)

	var driving := not is_wrecked and controls_enabled
	if driving:
		# Steering: only turns while moving, flips when reversing (like a car).
		var steer_factor := clampf(forward_speed / 6.0, -1.0, 1.0)
		var control := 1.0 if on_ground else air_control
		if oiled:
			control *= 0.4
		_yaw -= PlayerInput.steer * steer_speed * steer_factor * control * delta

		# Boost works even without holding gas.
		is_boosting = PlayerInput.boost and boost_meter > 0.0 and PlayerInput.throttle >= 0.0
		if is_boosting:
			boost_meter = maxf(boost_meter - boost_drain * delta, 0.0)
		else:
			boost_meter = minf(boost_meter + boost_regen * delta, boost_max)
	else:
		is_boosting = false

	if on_ground:
		var drive := 0.0
		if driving:
			if is_boosting:
				drive = boost_accel
			elif PlayerInput.throttle > 0.0:
				drive = accel * PlayerInput.throttle
			elif PlayerInput.throttle < 0.0:
				drive = (brake_accel if forward_speed > 1.0 else reverse_accel) * PlayerInput.throttle
		ball.apply_central_force(forward * drive * ball.mass)

		# Drag along the ground (plus rolling losses) sets the top speed.
		var planar := vel - normal * vel.dot(normal)
		ball.apply_central_force(-planar * drag * ball.mass)

		# Grip: remove most of the sideways slide.
		var right := model.global_basis.x
		var grip_now := grip * (0.12 if oiled else 1.0)
		ball.apply_central_force(-right * vel.dot(right) * grip_now * ball.mass)

	if external_accel != Vector3.ZERO:
		ball.apply_central_force(external_accel * ball.mass)
		external_accel = Vector3.ZERO

	# Visible car follows the ball and tilts with the ground.
	model.global_position = ball.global_position
	var target := _ground_basis(_yaw, normal)
	model.global_basis = model.global_basis.slerp(target, clampf(12.0 * delta, 0.0, 1.0))
	_update_engine_sound(forward_speed)


## Two engine loops (low and high revs) crossfade and rise in pitch with speed.
func _update_engine_sound(forward_speed: float) -> void:
	if is_boosting and not _was_boosting:
		Sfx.play("boost", model.global_position)
	_was_boosting = is_boosting
	if is_wrecked:
		return
	var revs := clampf(absf(forward_speed) / 30.0, 0.0, 1.0)
	if is_boosting:
		revs = minf(revs + 0.25, 1.25)
	_engine_low.pitch_scale = 0.8 + revs * 0.5
	_engine_high.pitch_scale = 0.75 + revs * 0.45
	_engine_low.volume_db = Sfx.base_db("engine_low") + linear_to_db(maxf(1.0 - revs * 0.8, 0.05))
	_engine_high.volume_db = Sfx.base_db("engine_high") + linear_to_db(maxf(revs, 0.05))


func _ground_basis(yaw: float, up: Vector3) -> Basis:
	var flat_forward := -Basis(Vector3.UP, yaw).z
	var right := flat_forward.cross(up).normalized()
	var forward := up.cross(right).normalized()
	return Basis(right, up, -forward)


func _on_ball_body_entered(body: Node) -> void:
	if not (body is Enemy):
		return
	_bump_timer = 0.5
	if _ram_cooldown > 0.0 or is_wrecked:
		return
	var enemy := body as Enemy
	if not enemy.is_alive():
		return
	# Relative speed counts: ramming a truck that drives the same way does less.
	var speed := (ball.linear_velocity - enemy.velocity).length()
	var threshold := enemy.ram_threshold if enemy.ram_threshold > 0.0 else ram_min_speed
	if speed < threshold:
		return
	_ram_cooldown = 0.3
	Sfx.play("ram", ball.global_position)
	enemy.take_hit(speed * ram_damage_per_speed * enemy.ram_damage_factor, ball.global_position)
	take_damage(speed * ram_self_damage_per_speed, "ramming")


## Push the car sideways (e.g. a bike swipe): an instant change of velocity.
func shove(velocity_change: Vector3) -> void:
	ball.apply_central_impulse(velocity_change * ball.mass)


## Put the car back on the road (e.g. after leaving the track), keeping some speed.
func reset_to(xf: Transform3D, speed: float) -> void:
	var forward := -xf.basis.z
	ball.global_transform = Transform3D(Basis(), xf.origin)
	ball.linear_velocity = forward * speed
	ball.angular_velocity = Vector3.ZERO
	_yaw = Vector3.FORWARD.signed_angle_to(forward, Vector3.UP)
	model.global_transform = Transform3D(Basis(Vector3.UP, _yaw), xf.origin)


func _respawn() -> void:
	ball.global_transform = Transform3D(Basis(), _spawn)
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	_yaw = start_yaw


func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Ball"
	var physics := PhysicsMaterial.new()
	physics.friction = 1.0
	physics.bounce = 0.0
	ball.physics_material_override = physics
	ball.gravity_scale = 1.6       # Snappier landings than real gravity.
	ball.angular_damp = 0.5       # Higher values act like extra drag on a rolling ball.
	ball.continuous_cd = true
	ball.can_sleep = false
	ball.contact_monitor = true
	ball.max_contacts_reported = 4
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = BALL_RADIUS
	shape.shape = sphere
	ball.add_child(shape)
	add_child(ball)
	ball.body_entered.connect(_on_ball_body_entered)


## Player buggy: rusty hand-built body, brass details, a thin cyan neon strip.
func _build_model() -> void:
	model = Node3D.new()
	model.name = "Model"
	model.top_level = true
	add_child(model)
	model.global_position = global_position

	var rust := Art.mat(Art.RUST, 0.85, 0.3)
	var dark := Art.mat(Art.OIL, 0.9)
	var brass := Art.mat(Art.BRASS, 0.35, 0.8)

	Art.box(model, Vector3(2.0, 0.6, 3.8), Vector3(0, -0.15, 0), rust)        # chassis
	Art.box(model, Vector3(1.6, 0.55, 1.5), Vector3(0, 0.4, 0.5), dark)       # cab
	Art.box(model, Vector3(2.2, 0.35, 0.35), Vector3(0, -0.2, -2.0), brass)   # ram bar
	Art.box(model, Vector3(2.02, 0.06, 2.6), Vector3(0, -0.42, 0), Art.neon(Art.NEON_CYAN, 3.0))
	for x: float in [-0.7, 0.7]:
		Art.cylinder(model, 0.12, 1.2, Vector3(x, 0.5, 1.7), brass, 6)         # exhaust stacks
	for x: float in [-1.05, 1.05]:
		for z: float in [-1.3, 1.3]:
			var wheel := Art.cylinder(model, 0.45, 0.4, Vector3(x, -0.55, z), dark, 8)
			wheel.rotation.z = PI / 2.0

	turret = Node3D.new()
	turret.name = "Turret"
	turret.position = Vector3(0, 0.75, 0.2)
	model.add_child(turret)
	Art.cylinder(turret, 0.35, 0.3, Vector3.ZERO, brass, 8)
	var barrel := Art.cylinder(turret, 0.09, 1.4, Vector3(0, 0.05, -0.7), dark, 6)
	barrel.rotation.x = PI / 2.0
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.05, -1.45)
	turret.add_child(muzzle)


## Show `count` cargo crates on the back of the car (up to 4).
func set_crates(count: int) -> void:
	for c in _crates:
		c.queue_free()
	_crates.clear()
	var spots: Array[Vector3] = [Vector3(-0.3, 0.4, 1.25), Vector3(0.3, 0.4, 1.25), Vector3(-0.3, 0.4, 1.75), Vector3(0.3, 0.4, 1.75)]
	var wood := Art.mat(Color("8a6a3e"), 0.9)
	for i in mini(count, spots.size()):
		var crate := Art.box(model, Vector3(0.5, 0.45, 0.45), spots[i], wood)
		crate.rotation.y = randf_range(-0.15, 0.15)
		_crates.append(crate)


## A crate breaks: remove one from the car and scatter some splinters.
func break_crate() -> void:
	if _crates.is_empty():
		return
	var crate: MeshInstance3D = _crates.pop_back()
	var at := crate.global_position
	crate.queue_free()
	Sfx.play("crate_break", at)
	var scene := get_tree().current_scene
	for i in 5:
		var piece := RigidBody3D.new()
		piece.collision_layer = 2
		piece.collision_mask = 1
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.35, 0.08, 0.15)
		shape.shape = box
		piece.add_child(shape)
		Art.box(piece, box.size, Vector3.ZERO, Art.mat(Color("8a6a3e")))
		scene.add_child(piece)
		piece.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3))
		piece.linear_velocity = ball.linear_velocity * 0.8
		piece.apply_central_impulse(Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)) * 0.2)
		get_tree().create_timer(2.5).timeout.connect(piece.queue_free)
