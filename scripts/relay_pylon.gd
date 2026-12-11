class_name RelayPylon
extends Enemy
## A company relay pylon on the Glass Road (zone 2): a white mast with a dish
## and a red beacon, "protecting company property". When a car comes in range
## it launches a swarm of wasps (SwarmDrone), and another while the car is still
## near and the swarm has thinned out. Hardened against the auto-gun; steam
## blasts and rockets do full damage, and rockets lock onto it first. Wrecking it stops its swarms.
## The mission spawns the drones (signal launch). Origin: mid-mast, MID_HEIGHT
## above the road (so rockets fly at the mast, not into the ground).

const RANGE_BEFORE := 25.0       ## It wakes up as you pass it (the swarm comes from behind)...
const RANGE_AFTER := 160.0       ## ...and keeps sending wasps until you're this far past it.
const RELAUNCH := 6.0
const SWARM := 6
## Wasps per swarm (SWARM, plus zone 2 Heat's pace; set by the mission).
var swarm_size: int = SWARM
const LAUNCH_GAP := 0.45
const MID_HEIGHT := 4.5         ## The swarm comes out one wasp at a time.

signal launch(pylon: RelayPylon, count: int)

var track: Track
var car: Car
var progress: float = 0.0
var active: bool = false
## False: it sleeps whatever happens until the mission arms it (the Glass
## Road's way back: the lockdown pulse arms each pylon as it sweeps past).
var armed: bool = true
## How far past it you still get its swarms (the lockdown reaches further).
var range_after: float = RANGE_AFTER
var swarm: Array = []            # its wasps still alive

var _cooldown: float = 0.0
var _pending: int = 0             # wasps still to launch, one every LAUNCH_GAP s
var _launch_timer: float = 0.0
var _awake: bool = false
var _beacon: StandardMaterial3D
var _dish: Node3D
var _time: float = 0.0


func _build() -> void:
	rocket_priority = true
	var white := _material(Color("e8e2d0"), 0.6)
	var grey := _material(Color("6a6a6a"), 0.5, 0.4)
	Art.box(self, Vector3(1.6, 0.6, 1.6), Vector3(0, -4.2, 0), grey)
	Art.cylinder(self, 0.35, 9.0, Vector3(0, 0.3, 0), white, 8)
	for y: float in [-1.5, 1.5]:
		Art.box(self, Vector3(1.4, 0.15, 0.15), Vector3(0, y, 0), grey)
	_dish = Node3D.new()
	_dish.position = Vector3(0, 4.5, 0)
	add_child(_dish)
	var dish := Art.cylinder(_dish, 1.3, 0.2, Vector3(0, 0, -0.3), white, 12)
	dish.rotation.x = PI / 2.0
	Art.cone(_dish, 0.12, 0.8, Vector3(0, 0, -0.8), grey).rotation.x = -PI / 2.0
	_beacon = Art.neon(Color(1.0, 0.1, 0.05), 1.0)
	Art.lumpy_sphere(self, 0.35, 0.35, Vector3(0, 5.4, 0), _beacon)
	# A faded company plate on the base.
	var plate := Label3D.new()
	plate.text = "COMPANY\nPROPERTY"
	plate.font_size = 48
	plate.pixel_size = 0.006
	plate.modulate = Color(0.25, 0.25, 0.28)
	plate.position = Vector3(0, -2.9, 0.45)
	plate.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(plate)
	_add_box_collision(Vector3(1.6, 10.0, 1.6), Vector3(0, 0.5, 0))


func _physics_process(delta: float) -> void:
	super(delta)
	if not _alive or track == null or car == null:
		return
	_time += delta
	_dish.rotation.y += delta * (2.5 if _awake else 0.4)
	_beacon.emission_energy_multiplier = (6.0 if fmod(_time, 0.5) < 0.25 else 0.5) if _awake else 1.0
	if not active or not armed:
		return
	var car_s := track.closest_offset(car.model.global_position)
	var in_range := car_s > progress - RANGE_BEFORE and car_s < progress + range_after
	swarm = swarm.filter(func(d: Enemy) -> bool: return is_instance_valid(d) and d.is_alive())
	if in_range and not _awake:
		_awake = true
		_cooldown = 0.0
	elif not in_range:
		_awake = false
	if not _awake:
		return
	_cooldown -= delta
	if _cooldown <= 0.0 and swarm.size() <= 1 and _pending == 0:
		_cooldown = RELAUNCH
		_pending = swarm_size - swarm.size()
		_launch_timer = 0.0
	if _pending > 0:
		_launch_timer -= delta
		if _launch_timer <= 0.0:
			_launch_timer = LAUNCH_GAP
			_pending -= 1
			Sfx.play("charge_drop", global_position + Vector3.UP * 4.5, -4.0, 1.4)
			launch.emit(self, 1)


func _on_destroyed() -> void:
	spawn_debris(8, 1.2)
	_beacon.emission_energy_multiplier = 0.0
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.5)
	rotation.z = 0.35   # the mast leans over
	collision_layer = 0
	Sfx.play("explosion_big", global_position)
