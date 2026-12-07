class_name Sentinel
extends Enemy
## Neon Remnant escort car (docs/zone2.md, Chrome Scar): a low chrome wedge
## that holds station ahead of you, off to one side (`slot_ahead`, `slot_lane`),
## right where the auto-gun points, and shoots back: its rear emitter glows for
## WINDUP, then fires a burst of BURST bolts at where you are (steer to dodge).
## Comes up from behind at CATCH_UP_SPEED. Origin HEIGHT above the road.

const HEIGHT := 0.9
const WINDUP := 0.9
const BURST := 3
const BURST_GAP := 0.14
const BOLT_SPEED := 48.0
const MAX_SPEED := 58.0
const LANE_SPEED := 5.0
const FIRE_RANGE := 55.0
## Seconds between bursts.
const REST_MIN := 3.5
const REST_MAX := 5.0

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var slot_ahead: float = 18.0
var slot_lane: float = 6.0
var bolt_damage: float = 4.0
var active: bool = false

var _time: float = 0.0
var _phase: float = 0.0
var _attack_timer: float = 2.0
var _windup: float = 0.0
var _burst_left: int = 0
var _burst_timer: float = 0.0
var _speed: float = 0.0
var _emitter: StandardMaterial3D
var _muzzle: Node3D


func is_winding_up() -> bool:
	return _windup > 0.0


func _build() -> void:
	Sfx.loop("engine_low", self, -6.0, 1.3)
	_phase = randf() * TAU
	_attack_timer = randf_range(1.5, 3.0)
	var chrome := _material(Strongbox.CHROME, 0.3, 0.45)
	var dark := _material(Color("23262b"), 0.5, 0.6)
	_emitter = Art.neon(Strongbox.ARC_COLOR, 0.5)
	Art.box(self, Vector3(2.4, 0.7, 4.4), Vector3(0, 0, 0), chrome)
	var nose := Art.box(self, Vector3(2.3, 0.5, 1.6), Vector3(0, 0.05, -2.6), chrome)
	nose.rotation.x = 0.35
	Art.box(self, Vector3(1.6, 0.5, 1.6), Vector3(0, 0.55, 0.2), dark)                 # canopy
	Art.box(self, Vector3(1.5, 0.1, 1.5), Vector3(0, 0.82, 0.2), Art.neon(Art.NEON_MAGENTA, 2.0))
	Art.box(self, Vector3(1.2, 0.45, 0.3), Vector3(0, 0.2, 2.3), _emitter)             # rear emitter
	for x: float in [-1.25, 1.25]:
		for z: float in [-1.4, 1.5]:
			var wheel := Art.cylinder(self, 0.45, 0.4, Vector3(x, -0.35, z), dark, 8)
			wheel.rotation.z = PI / 2.0
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.3, 2.6)
	add_child(_muzzle)
	_add_box_collision(Vector3(2.6, 1.4, 5.6), Vector3(0, 0.2, -0.3))
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null:
		return
	_time += delta
	var old := global_position
	if _alive and active and car != null:
		var cs := track.closest_offset(car.model.global_position)
		var want := cs + slot_ahead + sin(_time * 0.5 + _phase) * 4.0
		var target_speed := car.get_speed() + clampf((want - progress) * 1.2, -15.0, 30.0)
		_speed = move_toward(_speed, clampf(target_speed, 0.0, MAX_SPEED), 30.0 * delta)
		var half := track.width_at(progress) * 0.5 - 2.0
		var want_lane := clampf(slot_lane + sin(_time * 0.8 + _phase) * 2.0, -half, half)
		lane = move_toward(lane, want_lane, LANE_SPEED * delta)
		_attack(delta)
	elif not _alive:
		_speed = move_toward(_speed, 0.0, 14.0 * delta)
	progress += _speed * delta
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO


func _attack(delta: float) -> void:
	if car.is_wrecked or not car.controls_enabled:
		_windup = 0.0
		_burst_left = 0
		return
	if _burst_left > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_burst_timer = BURST_GAP
			_burst_left -= 1
			_fire()
		return
	if _windup > 0.0:
		_windup -= delta
		_emitter.emission_energy_multiplier = (1.0 - _windup / WINDUP) * 8.0
		if _windup <= 0.0:
			_burst_left = BURST
			_burst_timer = 0.0
			_emitter.emission_energy_multiplier = 0.5
		return
	_attack_timer -= delta
	if _attack_timer <= 0.0 and global_position.distance_to(car.model.global_position) < FIRE_RANGE:
		_windup = WINDUP
		_attack_timer = randf_range(REST_MIN, REST_MAX)


func _fire() -> void:
	Sfx.play("bolt_fire", _muzzle.global_position)
	var bolt := Bolt.new()
	bolt.car = car
	bolt.damage = bolt_damage
	get_tree().current_scene.add_child(bolt)
	bolt.launch(_muzzle.global_position, car.model.global_position, BOLT_SPEED)


func _on_destroyed() -> void:
	spawn_debris(7, 1.1)
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.6)
	_emitter.emission_energy_multiplier = 0.0
	collision_layer = 0
	get_tree().create_timer(2.0).timeout.connect(func() -> void: visible = false)
