class_name SwarmDrone
extends Enemy
## A "wasp": a small Ghost Drone that relay pylons launch in swarms on the Glass
## Road (zone 2). The swarm circles the car low and close, beside and behind
## it, where the forward auto-gun can't reach; now and then one flashes its eye
## (DIVE_WARN s) and dives into the car for a zap. One steam blast clears a
## swarm; rockets hit it with their splash. Moves freely in the world, not on
## the track.

## Each wasp keeps its own distance in this range, so the swarm is spread out.
const ORBIT_MIN := 9.0
const ORBIT_MAX := 20.0
const ORBIT_HEIGHT := 3.5
const MAX_SPEED := 62.0
const ACCEL := 120.0
const DIVE_WARN := 0.45
const DIVE_TIME := 0.8
const ZAP_DAMAGE := 6.0
const ZAP_RANGE := 2.6

enum Mode { FLY_IN, ORBIT, WARN, DIVE, BACK }

var car: Car
var active: bool = true
var mode: int = Mode.FLY_IN

var _angle: float = 0.0
var _spin: float = 1.6            # radians per second round the car
var _radius: float = 10.0
var _dive_timer: float = 3.0
var _mode_time: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _pos: Vector3                 # own copy: an AnimatableBody's position reads back stale mid-frame
var _placed: bool = false
var _eye: StandardMaterial3D
var _rotors: Array[Node3D] = []
var _zapped: bool = false


func _build() -> void:
	var shell := _material(Color("e8dfc4"), 0.7)
	var dark := _material(Color("4a4a4a"), 0.6, 0.3)
	Art.lumpy_sphere(self, 0.5, 0.55, Vector3.ZERO, shell)
	Art.box(self, Vector3(1.6, 0.1, 0.22), Vector3.ZERO, dark)
	Art.box(self, Vector3(0.22, 0.1, 1.6), Vector3.ZERO, dark)
	_eye = Art.neon(Color(1.0, 0.1, 0.05), 2.0)
	Art.lumpy_sphere(self, 0.18, 0.18, Vector3(0, -0.05, -0.45), _eye)
	for p: Vector3 in [Vector3(0.8, 0.12, 0), Vector3(-0.8, 0.12, 0), Vector3(0, 0.12, 0.8), Vector3(0, 0.12, -0.8)]:
		var rotor := Node3D.new()
		rotor.position = p
		add_child(rotor)
		Art.box(rotor, Vector3(0.7, 0.03, 0.1), Vector3.ZERO, shell)
		_rotors.append(rotor)
	# No collision shape: a wasp zaps you on its dive, it doesn't crash into the car.
	Sfx.loop("drone_hum", self, -8.0, 1.6)
	_angle = randf() * TAU
	_radius = randf_range(ORBIT_MIN, ORBIT_MAX)
	_spin = randf_range(1.2, 2.0) * (1.0 if randf() < 0.5 else -1.0)
	_dive_timer = randf_range(0.8, 2.0)   # the first dive comes soon after it arrives


func is_diving() -> bool:
	return mode == Mode.DIVE or mode == Mode.WARN


func _physics_process(delta: float) -> void:
	super(delta)
	if not _alive:
		velocity = Vector3.ZERO
		return
	for r in _rotors:
		r.rotation.y += 40.0 * delta
	if not active or car == null:
		return
	if not _placed:
		_placed = true
		_pos = global_position
	_mode_time += delta
	_angle += _spin * delta
	var car_pos := car.model.global_position
	var fwd := car.get_forward()
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	# Orbit centre a little behind the car: the swarm hangs beside and behind it.
	var centre := car_pos - fwd * 3.0 + car.ball.linear_velocity * 0.15
	var orbit := centre + Vector3(cos(_angle), 0.0, sin(_angle)) * _radius + Vector3.UP * ORBIT_HEIGHT
	var target := orbit
	var max_speed := MAX_SPEED
	match mode:
		Mode.FLY_IN:
			if _pos.distance_to(orbit) < 6.0:
				_set_mode(Mode.ORBIT)
		Mode.ORBIT:
			_eye.emission_energy_multiplier = 2.0
			_dive_timer -= delta
			if _dive_timer <= 0.0 and not car.is_wrecked:
				_set_mode(Mode.WARN)
				Sfx.play("charge_beep", global_position, -4.0, 1.6)
		Mode.WARN:
			_eye.emission_energy_multiplier = 8.0 if fmod(_mode_time, 0.15) > 0.07 else 1.0
			if _mode_time >= DIVE_WARN:
				_set_mode(Mode.DIVE)
				_zapped = false
		Mode.DIVE:
			target = car_pos + Vector3.UP * 0.8 + car.ball.linear_velocity * 0.1
			max_speed = MAX_SPEED + 15.0
			if not _zapped and _pos.distance_to(car_pos + Vector3.UP * 0.6) < ZAP_RANGE:
				_zapped = true
				car.take_damage(ZAP_DAMAGE, "drone")
				Sfx.play("enemy_hit", global_position, 0.0, 1.5)
				_set_mode(Mode.BACK)
			elif _mode_time >= DIVE_TIME:
				_set_mode(Mode.BACK)
		Mode.BACK:
			_eye.emission_energy_multiplier = 2.0
			if _mode_time > 0.8:
				_dive_timer = randf_range(1.8, 3.2)
				_set_mode(Mode.ORBIT)
	# Steer: match the car's own velocity plus a pull towards the target.
	var want := car.ball.linear_velocity + (target - _pos) * (7.0 if mode == Mode.DIVE else 4.0)
	want = want.limit_length(max_speed)
	_vel = _vel.move_toward(want, ACCEL * delta)
	var old := _pos
	_pos += _vel * delta
	_pos.y = maxf(_pos.y, 0.8)
	var flat := Vector3(_vel.x, 0.0, _vel.z)
	var basis := global_basis
	if flat.length() > 1.0:
		basis = Basis.looking_at(flat, Vector3.UP)
	global_transform = Transform3D(basis, _pos)
	velocity = (_pos - old) / delta if delta > 0.0 else Vector3.ZERO


func _set_mode(m: int) -> void:
	mode = m
	_mode_time = 0.0


func _on_destroyed() -> void:
	spawn_debris(3, 0.5)
	visible = false
	collision_layer = 0
