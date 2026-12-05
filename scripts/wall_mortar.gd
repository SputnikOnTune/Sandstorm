class_name WallMortar
extends Enemy
## A Rustborn mortar on Gearjaw's canyon walls (Mission 4, the Killing Floor).
## It doesn't move. When the car comes within range it lobs a shell onto the
## road where the car will be: a red ring marks the spot (a DroneCharge with a
## longer fuse), then it explodes. It can be shot down (optional ★★ target).

const RANGE_AHEAD := 130.0     ## Fires while the car is up to this far before it on the track…
const RANGE_BEHIND := 25.0     ## …and until it's this far past.
const FUSE := 1.5
const SHELL_RADIUS := 5.0
const SHELL_DAMAGE := 15.0

var track: Track
var car: Car
var progress: float = 0.0
var active: bool = false
var fire_interval := Vector2(2.6, 3.6)

var _timer: float = 1.0
var _barrel: Node3D
var _glow: StandardMaterial3D


func _build() -> void:
	var rust := _material(Art.RUST.darkened(0.1))
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	Art.box(self, Vector3(3.0, 0.8, 3.0), Vector3(0, -0.4, 0), rust)                 # platform on the wall
	Art.box(self, Vector3(2.0, 1.2, 2.0), Vector3(0, 0.6, 0), red)                   # housing
	for x: float in [-1.1, 1.1]:
		Art.cone(self, 0.15, 0.7, Vector3(x, 1.4, 0), Art.mat(Art.BRASS, 0.4, 0.8))   # spikes
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 1.2, 0)
	add_child(_barrel)
	var tube := Art.cylinder(_barrel, 0.35, 2.2, Vector3(0, 0.8, 0), _material(Art.OIL), 8)
	tube.rotation.x = -0.5
	_glow = Art.neon(Color(1.0, 0.35, 0.1), 0.0)
	Art.box(_barrel, Vector3(0.5, 0.5, 0.5), Vector3(0, 1.8, -0.55), _glow)
	_add_box_collision(Vector3(3.0, 3.0, 3.0), Vector3(0, 0.4, 0))
	_timer = randf_range(0.5, 1.5)


func _physics_process(delta: float) -> void:
	super(delta)
	if not _alive or not active or car == null or car.is_wrecked or track == null:
		return
	var car_s := track.closest_offset(car.model.global_position)
	var ahead := progress - car_s
	if ahead > RANGE_AHEAD or ahead < -RANGE_BEHIND:
		_glow.emission_energy_multiplier = 0.0
		return
	# Turn the barrel towards the car.
	var to := car.model.global_position - global_position
	_barrel.rotation.y = atan2(-to.x, -to.z) - global_rotation.y
	_timer -= delta
	_glow.emission_energy_multiplier = clampf(1.0 - _timer / 0.8, 0.0, 1.0) * 6.0
	if _timer <= 0.0:
		_timer = randf_range(fire_interval.x, fire_interval.y)
		_fire()


func _fire() -> void:
	Sfx.play("obstacle_drop", global_position, 0.0, 0.7)
	var shell := DroneCharge.new()
	shell.car = car
	shell.fuse = FUSE
	shell.radius = SHELL_RADIUS
	shell.damage = SHELL_DAMAGE
	shell.source = "mortar"
	get_tree().current_scene.add_child(shell)
	# Lead the car: where it will be when the shell lands, kept on the road.
	var predicted := car.model.global_position + car.ball.linear_velocity * FUSE
	var s := track.closest_offset(predicted)
	var lane := clampf(track.lane_of(predicted, s), -Track.WIDTH * 0.5 + 3.0, Track.WIDTH * 0.5 - 3.0)
	shell.arm(track.point_at(s) + track.right_at(s) * lane, _barrel.global_position + Vector3.UP * 3.0)
