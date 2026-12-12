class_name OldMother
extends Enemy
## Old Mother: Warlord Hinge's land-train locomotive (Mission 4, docs/gearjaw.md).
## It pulls two cars (a flak car and a hook car, both ConvoyTrucks) along the
## Iron Mile towards the Sunrise Gate. While the cars are still coupled it is
## shielded (hits only spark). Alone, it fights with:
## - Brake check: red brake lights for BRAKE_WARN s, then it slams the brakes.
##   If you're right behind it then, you crash into it (BRAKE_DAMAGE).
## - Steam vent: the vents glow for VENT_WARN s, then rings on both sides go off.
##   After a vent the boiler glows for WEAK_TIME s: every hit does double damage.

const HEIGHT := 1.9
const BRAKE_WARN := 1.0
const BRAKE_TIME := 1.6
const BRAKE_SPEED := 8.0
const BRAKE_DAMAGE := 25.0
const VENT_WARN := 1.2
const VENT_INTERVAL := 12.0
const WEAK_TIME := 3.0
const VENT_RADIUS := 5.0
const VENT_DAMAGE := 14.0

enum Attack { IDLE, BRAKE_WARN, BRAKING, VENT_WARN }

signal weak_spot_opened
signal shield_hit

var track: Track
var car: Car
var progress: float = 0.0
var speed: float = 28.0        ## Cruising speed (set by the mission).
var active: bool = false
var shielded: bool = true
var attack: int = Attack.IDLE
var weak_time: float = 0.0

var _current_speed: float = 0.0
var _lane: float = 0.0          # 0 on the line; the wreck rolls to the roadside
var _attack_timer: float = 0.0
var _brake_timer: float = 6.0
var _vent_timer: float = 4.0
var _crashed_this_brake: bool = false
var _brake_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _boiler_mat: StandardMaterial3D
var _shield_mat: StandardMaterial3D
var _smoke: CPUParticles3D
var _wheels: Array[Node3D] = []


func _build() -> void:
	ram_threshold = 6.0
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	var brass := _material(Art.BRASS, 0.35, 0.85)
	# Chassis and cab (the cab is at the back, the boiler in front, like an old steam engine).
	Art.box(self, Vector3(4.0, 0.8, 13.0), Vector3(0, -0.6, 0), dark)
	Art.box(self, Vector3(4.0, 3.4, 3.6), Vector3(0, 1.3, 4.2), red)                   # cab
	Art.box(self, Vector3(4.3, 0.4, 4.0), Vector3(0, 3.2, 4.2), rust)                  # cab roof
	_boiler_mat = _material(Art.COPPER.darkened(0.1), 0.45, 0.7)
	var boiler := Art.cylinder(self, 1.7, 8.0, Vector3(0, 1.2, -2.2), _boiler_mat, 12)
	boiler.rotation.x = PI / 2.0
	for z: float in [-5.0, -2.2, 0.6]:
		var band := Art.cylinder(self, 1.78, 0.3, Vector3(0, 1.2, z), brass, 12)
		band.rotation.x = PI / 2.0
	Art.cylinder(self, 0.7, 3.2, Vector3(0, 4.0, -4.6), dark, 8)                       # smokestack
	Art.cone(self, 1.1, 0.9, Vector3(0, 5.8, -4.6), rust)
	# Cowcatcher spikes and the skull on the front.
	for x: float in [-1.6, -0.8, 0.0, 0.8, 1.6]:
		var spike := Art.cone(self, 0.25, 1.6, Vector3(x, -0.4, -7.2), brass)
		spike.rotation.x = -PI / 2.0
	var bone := Art.mat(Color("e6dcc0"), 0.8)
	var skull := Art.lumpy_sphere(self, 0.8, 1.3, Vector3(0, 1.4, -6.4), bone)
	for x: float in [-0.3, 0.3]:
		Art.box(skull, Vector3(0.25, 0.25, 0.1), Vector3(x, 0.1, -0.7), Art.neon(Art.NEON_MAGENTA, 3.0))
	# Steam vents along both sides (glow before they blow).
	_vent_mat = Art.neon(Color(0.9, 0.95, 1.0), 0.0)
	for x: float in [-1.9, 1.9]:
		for z: float in [-4.0, -1.5, 1.0]:
			Art.box(self, Vector3(0.3, 0.5, 0.8), Vector3(x, 1.2, z), _vent_mat)
	# Brake lights on the back of the cab.
	_brake_mat = Art.neon(Color(1.0, 0.05, 0.05), 0.4)
	for x: float in [-1.4, 1.4]:
		Art.box(self, Vector3(0.7, 0.5, 0.15), Vector3(x, 0.6, 6.05), _brake_mat)
	# Wheels.
	for z: float in [-5.0, -2.0, 1.0, 4.5]:
		for x: float in [-2.0, 2.0]:
			var w := Art.cylinder(self, 1.0, 0.6, Vector3(x, -1.0, z), dark, 10)
			w.rotation.z = PI / 2.0
			_wheels.append(w)
	# Shield shimmer while the cars are still coupled.
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.albedo_color = Color(1.0, 0.75, 0.3, 0.0)
	var shield := Art.box(self, Vector3(4.6, 4.6, 13.6), Vector3(0, 1.2, 0), _shield_mat)
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box_collision(Vector3(4.2, 4.2, 13.4), Vector3(0, 1.0, -0.3))
	# Smoke from the stack.
	_smoke = CPUParticles3D.new()
	_smoke.amount = 30
	_smoke.lifetime = 2.5
	_smoke.direction = Vector3(0, 1, 0.4)
	_smoke.spread = 15.0
	_smoke.initial_velocity_min = 4.0
	_smoke.initial_velocity_max = 7.0
	_smoke.gravity = Vector3(0, 1.0, 0)
	_smoke.scale_amount_min = 1.2
	_smoke.scale_amount_max = 3.0
	var puff := SphereMesh.new()
	puff.radius = 0.6
	puff.height = 1.2
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Art.mat(Color(0.18, 0.16, 0.15))
	_smoke.mesh = puff
	_smoke.position = Vector3(0, 6.2, -4.6)
	add_child(_smoke)
	Sfx.loop("engine_low", self, 0.0, 0.55)
	_current_speed = speed
	if track != null:
		global_transform = track.transform_at(progress, 0.0, HEIGHT)


## Shielded: hits only spark. In the weak-spot window: double damage.
func take_hit(amount: float, at: Vector3) -> void:
	if not _alive:
		return
	if shielded:
		_shield_mat.albedo_color.a = 0.45
		shield_hit.emit()
		if _spark_cooldown <= 0.0:
			_spark_cooldown = SPARK_GAP
			Fx.sparks(_fx_parent(), at, 0.7)
		return
	super(amount * (2.0 if weak_time > 0.0 else 1.0), at)


func is_braking() -> bool:
	return attack == Attack.BRAKING


func brake_warning() -> bool:
	return attack == Attack.BRAKE_WARN


func vent_warning() -> bool:
	return attack == Attack.VENT_WARN


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null:
		return
	_shield_mat.albedo_color.a = move_toward(_shield_mat.albedo_color.a, 0.0, delta * 1.5)
	var old := global_position
	if not _alive:
		_current_speed = move_toward(_current_speed, 0.0, 6.0 * delta)
		_lane = move_toward(_lane, track.width_at(progress) * 0.5 - 2.5, 3.0 * delta)
	elif active:
		var target_speed := BRAKE_SPEED if attack == Attack.BRAKING else speed
		var rate := 30.0 if attack == Attack.BRAKING else 6.0
		_current_speed = move_toward(_current_speed, target_speed, rate * delta)
	else:
		_current_speed = 0.0 if not active else _current_speed
	progress += _current_speed * delta
	global_transform = track.transform_at(progress, _lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO
	for w in _wheels:
		w.rotate_x(-_current_speed * delta)

	weak_time = maxf(weak_time - delta, 0.0)
	_boiler_mat.emission = Color(1.0, 0.45, 0.1) * (0.8 + 0.4 * sin(Time.get_ticks_msec() * 0.02)) if weak_time > 0.0 else Color.BLACK
	if not _alive or not active or shielded or car == null or car.is_wrecked:
		_brake_mat.emission_energy_multiplier = 0.4
		_vent_mat.emission_energy_multiplier = 0.0
		if attack != Attack.IDLE:
			attack = Attack.IDLE
		return
	_attacks(delta)


func _attacks(delta: float) -> void:
	var car_s := track.closest_offset(car.model.global_position)
	var gap := progress - car_s          # > 0: the car is behind the locomotive's centre
	match attack:
		Attack.IDLE:
			_brake_mat.emission_energy_multiplier = 0.4
			_vent_mat.emission_energy_multiplier = 0.0
			_brake_timer -= delta
			_vent_timer -= delta
			if _vent_timer <= 0.0:
				attack = Attack.VENT_WARN
				_attack_timer = VENT_WARN
				Sfx.play("charge_beep", global_position, 0.0, 0.6)
			elif _brake_timer <= 0.0 and gap > 0.0 and gap < 40.0:
				attack = Attack.BRAKE_WARN
				_attack_timer = BRAKE_WARN
		Attack.BRAKE_WARN:
			_brake_mat.emission_energy_multiplier = 6.0 if fmod(_attack_timer, 0.25) > 0.12 else 2.0
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				attack = Attack.BRAKING
				_attack_timer = BRAKE_TIME
				_crashed_this_brake = false
				Sfx.play("ram", global_position, 0.0, 0.6)
		Attack.BRAKING:
			_brake_mat.emission_energy_multiplier = 8.0
			_attack_timer -= delta
			# Right behind it and faster than it: you crash into the back.
			var lane := absf(track.lane_of(car.model.global_position, car_s))
			if not _crashed_this_brake and gap > 0.0 and gap < 10.5 and lane < 3.2 and car.get_speed() > _current_speed + 4.0:
				_crashed_this_brake = true
				car.take_damage(BRAKE_DAMAGE, "brake_check")
				car.shove(global_basis.z * 8.0 + Vector3.UP * 3.0)
			if _attack_timer <= 0.0:
				attack = Attack.IDLE
				_brake_timer = randf_range(7.0, 10.0)
		Attack.VENT_WARN:
			_vent_mat.emission_energy_multiplier = 2.0 + 6.0 * (1.0 - _attack_timer / VENT_WARN)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_vent()
				attack = Attack.IDLE
				_vent_timer = VENT_INTERVAL
				_brake_timer = maxf(_brake_timer, 3.5)


## Steam rings on both sides, where the locomotive will be when they go off.
func _vent() -> void:
	Sfx.play("steam_blast", global_position)
	var fuse := 0.6
	for side: float in [-1.0, 1.0]:
		for dz: float in [-6.0, 2.0, 10.0]:
			var s := progress + _current_speed * fuse - dz
			var ring := DroneCharge.new()
			ring.car = car
			ring.fuse = fuse
			ring.radius = VENT_RADIUS
			ring.damage = VENT_DAMAGE
			ring.source = "steam_vent"
			ring.ring_color = Color(0.9, 0.95, 1.0)
			get_tree().current_scene.add_child(ring)
			ring.arm(track.point_at(s) + track.right_at(s) * side * 6.5, global_position + Vector3.UP * 2.0)
	weak_time = WEAK_TIME
	weak_spot_opened.emit()


func _on_destroyed() -> void:
	spawn_debris(16, 2.0)
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.6)
	_brake_mat.emission_energy_multiplier = 0.0
	_vent_mat.emission_energy_multiplier = 0.0
	_smoke.amount = 60
	Sfx.play("explosion_big", global_position)
