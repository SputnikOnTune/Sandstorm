class_name GhostDrone
extends Enemy
## Ghost Drone: an autonomous pre-Collapse machine (sun-yellowed white plastic,
## one red eye) still "protecting company property". It flies out of the
## storm, overtakes the player and drops charges where the car is heading:
## a red ring marks the spot, then it goes off. The auto-gun can shoot it down.

const HEIGHT := 7.0
const MAX_SPEED := 45.0

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var active: bool = false

var _speed: float = 30.0
var _ahead: float = 30.0
var _lane_target: float = 0.0
var _retarget: float = 0.0
var _drop_timer: float = 2.5
var _time: float = 0.0
var _rotors: Array[Node3D] = []


func _build() -> void:
	ram_threshold = 3.0   # If you manage to bump one (it flies low over ramps), it counts.
	var shell := _material(Color("e8dfc4"), 0.7)       # sun-yellowed white plastic
	var dark := _material(Color("4a4a4a"), 0.6, 0.3)
	Art.lumpy_sphere(self, 1.1, 1.3, Vector3.ZERO, shell)                     # body
	Art.box(self, Vector3(3.4, 0.18, 0.4), Vector3.ZERO, dark)                # arms
	Art.box(self, Vector3(0.4, 0.18, 3.4), Vector3.ZERO, dark)
	Art.lumpy_sphere(self, 0.32, 0.32, Vector3(0, -0.05, -1.0), Art.neon(Color(1.0, 0.1, 0.05), 4.0))   # the one red eye
	for p: Vector3 in [Vector3(1.6, 0.2, 0), Vector3(-1.6, 0.2, 0), Vector3(0, 0.2, 1.6), Vector3(0, 0.2, -1.6)]:
		var rotor := Node3D.new()
		rotor.position = p
		add_child(rotor)
		Art.box(rotor, Vector3(1.4, 0.05, 0.18), Vector3.ZERO, shell)
		_rotors.append(rotor)
	_add_box_collision(Vector3(2.4, 1.4, 2.4), Vector3.ZERO)
	Sfx.loop("drone_hum", self)
	_lane_target = lane
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null or not _alive:
		velocity = Vector3.ZERO
		return
	_time += delta
	for r in _rotors:
		r.rotation.y += 30.0 * delta
	var old := global_position
	if active and car != null:
		var player_s := track.closest_offset(car.model.global_position)
		_retarget -= delta
		if _retarget <= 0.0:
			_retarget = randf_range(1.5, 3.0)
			_ahead = randf_range(18.0, 38.0)
			_lane_target = randf_range(-Track.WIDTH * 0.35, Track.WIDTH * 0.35)
		var want := clampf(car.get_speed() + (player_s + _ahead - progress) * 1.2, 0.0, MAX_SPEED)
		_speed = move_toward(_speed, want, 30.0 * delta)
		progress += _speed * delta
		lane = move_toward(lane, _lane_target, 5.0 * delta)
		# Drop a charge when ahead of the car.
		_drop_timer -= delta
		if _drop_timer <= 0.0 and progress - player_s > 8.0 and progress - player_s < 45.0 and not car.is_wrecked:
			_drop_timer = randf_range(1.8, 3.0)
			_drop_charge()
	var xf := track.transform_at(progress, lane, HEIGHT + sin(_time * 2.0) * 0.4)
	xf.basis = xf.basis * Basis(Vector3.RIGHT, -0.15)   # nose down a little
	global_transform = xf
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO


func _drop_charge() -> void:
	Sfx.play("charge_drop", global_position)
	var charge := DroneCharge.new()
	charge.car = car
	get_tree().current_scene.add_child(charge)
	# Aim where the car will be when the fuse runs out.
	var predicted := car.model.global_position + car.ball.linear_velocity * charge.fuse
	charge.arm(predicted, global_position)


func _on_destroyed() -> void:
	spawn_debris(5, 0.8)
	visible = false
	collision_layer = 0
