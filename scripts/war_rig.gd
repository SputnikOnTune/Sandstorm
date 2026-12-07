class_name WarRig
extends Enemy
## The Smelter: the Rustcradle clans' champion war rig, your rival on the Slag
## Run (zone 2, docs/zone2.md). A heavy rig with a glowing crucible on its back.
## It races you to Rustcradle along the track and is built for the slag: pools
## and vents don't touch it. It fights dirty:
## - Swing: beside you, its side lamps flash for SWING_WARN s, then it swings
##   its whole weight into you (SWING_DAMAGE and a hard shove sideways).
## - Block: with you right behind it, it drifts into your lane, for BLOCK_TIME
##   at most; then it holds its line for BLOCK_REST (your chance to get past).
## - Slag: with you behind it, it tips molten slag out of the crucible now and
##   then (the mission puts a cooling SlagPool there, signal slag_dropped).
## Speeds (the duel stays close): ahead of you it cruises at `speed`, a bit
## slower than the maxed zone 1 car even without nitro, so you can always get
## past if you find the room. Behind
## you it hunts at HUNT_SPEED: it catches a car without nitro, not one that keeps
## the nitro burning, so it gets you when the slag and the buggies slow you down.
## Alongside it matches your speed to swing; after a swing it drops back. Far
## behind it catches up harder, far ahead it eases off. Wrecking it ends the duel.

const HEIGHT := 1.5
const SWING_WARN := 0.7
const SWING_TIME := 0.8
const SWING_LANE_SPEED := 11.0
const SWING_DAMAGE := 16.0
const SWING_SHOVE := 9.0
## Swinging into the Boilerback's spikes hurts it: this much per spikes level.
const SPIKE_SWING_DAMAGE := 15.0
const RECOVER_TIME := 0.8
const BLOCK_LANE_SPEED := 3.0
const BLOCK_TIME := 3.0
const BLOCK_REST := 3.5
const HUNT_SPEED := 40.0
## Added to HUNT_SPEED (zone 2 Heat's pace, set by the mission).
var hunt_bonus: float = 0.0
const ALONGSIDE := 4.0          ## Within this many metres it matches your speed.
const RECOVER_SLOWDOWN := 5.0
## Far behind: extra m/s per metre past CATCHUP_GAP (up to CATCHUP_MAX over
## HUNT_SPEED); far ahead: less per metre past EASE_GAP (down to EASE_MAX).
const CATCHUP_GAP := 45.0
const CATCHUP_PER_M := 0.1
const CATCHUP_MAX := 6.0
const EASE_GAP := 80.0
const EASE_PER_M := 0.04
const EASE_MAX := 4.0
const HALF_WIDTH := 1.9
const HALF_LENGTH := 5.0

enum Attack { CRUISE, SWING_WARN, SWING, RECOVER }

signal swing_warned
signal slag_dropped(progress: float, lane: float)

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var speed: float = 32.0        ## Cruising speed ahead of you (set by the mission).
var home_lane: float = 0.0     ## Where it drives when it isn't fighting.
var active: bool = false
var attack: int = Attack.CRUISE
var current_speed: float = 0.0

var _attack_timer: float = 0.0
var _swing_cooldown: float = 3.0
var _slag_timer: float = 4.0
var _swing_side: float = 1.0
var _block_timer: float = 0.0     # > 0 blocking for this long; < 0 resting
var _hit_this_swing: bool = false
var _lamp_mat: StandardMaterial3D
var _crucible_mat: StandardMaterial3D
var _smoke: CPUParticles3D
var _wheels: Array[Node3D] = []


func _build() -> void:
	ram_threshold = 10.0
	ram_damage_factor = 0.5     # heavy: rams barely dent it
	var iron := _material(Color("3a2f2a"), 0.7, 0.5)
	var red := _material(Art.RUSTBORN_RED.darkened(0.15), 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	# Chassis, cab at the front, flatbed with the crucible behind it.
	Art.box(self, Vector3(3.8, 0.8, 10.0), Vector3(0, -0.4, 0), dark)
	Art.box(self, Vector3(3.6, 2.6, 3.0), Vector3(0, 1.0, -3.4), red)            # cab
	Art.box(self, Vector3(3.8, 0.3, 3.2), Vector3(0, 2.4, -3.4), rust)           # cab roof
	Art.box(self, Vector3(3.0, 0.6, 0.15), Vector3(0, 1.4, -4.95), Art.neon(Color(1.0, 0.7, 0.3), 1.5))   # slit windscreen
	# The crucible: an iron pot with molten slag in it.
	Art.cylinder(self, 1.6, 2.2, Vector3(0, 1.1, 1.8), iron, 12)
	_crucible_mat = Art.neon(Color(1.0, 0.42, 0.1), 2.5)
	_crucible_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Art.cylinder(self, 1.35, 0.2, Vector3(0, 2.25, 1.8), _crucible_mat, 12)
	Art.box(self, Vector3(0.5, 0.4, 1.6), Vector3(0, 1.8, 3.4), iron)             # pouring lip at the back
	# Plough blades on both sides (what it swings into you) and a ram up front.
	for side: float in [-1.0, 1.0]:
		var blade := Art.box(self, Vector3(0.3, 1.2, 6.0), Vector3(side * 2.05, 0.1, -0.6), iron)
		blade.rotation.z = side * 0.15
		for z: float in [-2.6, -0.6, 1.4]:
			var spike := Art.cone(self, 0.18, 0.8, Vector3(side * 2.35, 0.2, z), rust)
			spike.rotation.z = -side * PI / 2.0
	Art.box(self, Vector3(3.8, 1.0, 0.5), Vector3(0, -0.1, -5.1), iron)
	# Exhaust stacks behind the cab.
	for x: float in [-1.3, 1.3]:
		Art.cylinder(self, 0.25, 2.4, Vector3(x, 2.6, -1.7), dark, 8)
	# Side lamps: flash before it swings.
	_lamp_mat = Art.neon(Color(1.0, 0.6, 0.1), 0.3)
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.4, 0.0, 3.0]:
			Art.box(self, Vector3(0.12, 0.35, 0.5), Vector3(side * 1.95, 1.0, z), _lamp_mat)
	# Clan banner on a pole.
	Art.cylinder(self, 0.06, 3.0, Vector3(1.5, 3.9, -2.5), dark, 6)
	Art.box(self, Vector3(0.05, 1.0, 1.4), Vector3(1.5, 4.8, -1.8), _material(Color("d8862a"), 0.9))
	for z: float in [-3.6, -0.5, 2.0, 4.0]:
		for x: float in [-1.8, 1.8]:
			var w := Art.cylinder(self, 0.85, 0.7, Vector3(x, -0.7, z), dark, 10)
			w.rotation.z = PI / 2.0
			_wheels.append(w)
	_add_box_collision(Vector3(HALF_WIDTH * 2.0 + 0.4, 3.4, HALF_LENGTH * 2.0), Vector3(0, 0.6, 0))
	_smoke = CPUParticles3D.new()
	_smoke.amount = 16
	_smoke.lifetime = 1.8
	_smoke.direction = Vector3(0, 1, 0.5)
	_smoke.spread = 15.0
	_smoke.initial_velocity_min = 3.0
	_smoke.initial_velocity_max = 6.0
	_smoke.gravity = Vector3(0, 1.0, 0)
	_smoke.scale_amount_min = 0.5
	_smoke.scale_amount_max = 1.2
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Art.mat(Color(0.15, 0.13, 0.12))
	_smoke.mesh = puff
	_smoke.position = Vector3(0, 4.0, -1.7)
	add_child(_smoke)
	Sfx.loop("engine_low", self, 0.0, 0.7)
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func swing_warning() -> bool:
	return attack == Attack.SWING_WARN


func is_swinging() -> bool:
	return attack == Attack.SWING


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null:
		return
	var old := global_position
	var edge := track.width_at(progress) * 0.5 - HALF_WIDTH - 0.6
	if not _alive:
		current_speed = move_toward(current_speed, 0.0, 8.0 * delta)
		lane = move_toward(lane, signf(lane if lane != 0.0 else 1.0) * edge, 3.0 * delta)
	elif active:
		current_speed = move_toward(current_speed, _target_speed(), 8.0 * delta)
		_fight(delta, edge)
	else:
		current_speed = 0.0
	lane = clampf(lane, -edge, edge)
	progress += current_speed * delta
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO
	for w in _wheels:
		w.rotate_x(-current_speed * delta / 0.85)
	_crucible_mat.emission_energy_multiplier = 2.2 + 0.6 * sin(Time.get_ticks_msec() * 0.006) if _alive else 0.15


func _car_progress() -> float:
	return track.closest_offset(car.model.global_position)


## Cruise ahead, hunt behind, stick alongside (see the top of the file).
func _target_speed() -> float:
	if car == null or car.is_wrecked:
		return speed
	if attack == Attack.RECOVER:
		return speed - RECOVER_SLOWDOWN
	var gap := progress - _car_progress()     # > 0: the rig is ahead
	if absf(gap) < ALONGSIDE:
		return clampf(car.get_speed(), speed - RECOVER_SLOWDOWN, HUNT_SPEED + hunt_bonus + CATCHUP_MAX)
	if gap < -CATCHUP_GAP:
		return HUNT_SPEED + hunt_bonus + minf((-gap - CATCHUP_GAP) * CATCHUP_PER_M, CATCHUP_MAX)
	if gap < 0.0:
		return HUNT_SPEED + hunt_bonus
	if gap > EASE_GAP:
		return speed - minf((gap - EASE_GAP) * EASE_PER_M, EASE_MAX)
	return speed


func _fight(delta: float, edge: float) -> void:
	if car == null or car.is_wrecked:
		attack = Attack.CRUISE
		lane = move_toward(lane, home_lane, 2.0 * delta)
		return
	var car_s := _car_progress()
	var car_lane := track.lane_of(car.model.global_position, car_s)
	var gap := progress - car_s              # > 0: the car is behind the rig's centre
	var side_gap := car_lane - lane
	_swing_cooldown -= delta
	_slag_timer -= delta
	match attack:
		Attack.CRUISE:
			_lamp_mat.emission_energy_multiplier = 0.3
			var behind := gap > 4.0 and gap < 30.0
			if behind and _block_timer == 0.0:
				_block_timer = BLOCK_TIME
			if _block_timer > 0.0:
				_block_timer = maxf(_block_timer - delta, 0.0)
				if _block_timer == 0.0:
					_block_timer = -BLOCK_REST
			elif _block_timer < 0.0:
				_block_timer = minf(_block_timer + delta, 0.0)
			if behind and _block_timer > 0.0:
				lane = move_toward(lane, clampf(car_lane, -edge, edge), BLOCK_LANE_SPEED * delta)   # block
			else:
				lane = move_toward(lane, home_lane, 2.0 * delta)
			if _swing_cooldown <= 0.0 and absf(gap) < 6.0 and absf(side_gap) > 2.5 and absf(side_gap) < 10.0:
				attack = Attack.SWING_WARN
				_attack_timer = SWING_WARN
				_swing_side = signf(side_gap)
				swing_warned.emit()
				Sfx.play("charge_beep", global_position, 0.0, 0.5)
			elif _slag_timer <= 0.0 and gap > 10.0 and gap < 45.0:
				_slag_timer = randf_range(4.5, 6.5)
				slag_dropped.emit(progress - HALF_LENGTH - 3.0, lane)
				Sfx.play("charge_drop", global_position, 0.0, 0.6)
		Attack.SWING_WARN:
			_lamp_mat.emission_energy_multiplier = 7.0 if fmod(_attack_timer, 0.2) > 0.1 else 1.5
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				attack = Attack.SWING
				_attack_timer = SWING_TIME
				_hit_this_swing = false
		Attack.SWING:
			_lamp_mat.emission_energy_multiplier = 8.0
			_attack_timer -= delta
			lane = move_toward(lane, car_lane, SWING_LANE_SPEED * delta)
			if not _hit_this_swing and absf(gap) < HALF_LENGTH + 2.0 and absf(car_lane - lane) < HALF_WIDTH + 1.8:
				_hit_this_swing = true
				car.take_damage(SWING_DAMAGE, "rig")
				if car.spike_level > 0:
					take_hit(SPIKE_SWING_DAMAGE * car.spike_level, car.model.global_position)   # it swung into the spikes
				car.shove(track.right_at(car_s) * _swing_side * SWING_SHOVE + Vector3.UP * 1.5)
				Sfx.play("ram", car.model.global_position)
				_attack_timer = minf(_attack_timer, 0.15)
			if _attack_timer <= 0.0:
				attack = Attack.RECOVER
				_attack_timer = RECOVER_TIME
		Attack.RECOVER:
			_lamp_mat.emission_energy_multiplier = 0.3
			_attack_timer -= delta
			lane = move_toward(lane, home_lane, 4.0 * delta)
			if _attack_timer <= 0.0:
				attack = Attack.CRUISE
				_swing_cooldown = randf_range(3.5, 5.0)


func _on_destroyed() -> void:
	spawn_debris(14, 1.8)
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.6)
	_lamp_mat.emission_energy_multiplier = 0.0
	_smoke.amount = 60
	Sfx.play("explosion_big", global_position)
