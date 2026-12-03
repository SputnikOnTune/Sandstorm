class_name Mission1
extends Node3D
## Mission 1 – "Chase the Rustborn Convoy" (see docs/gdd.md).
## The Rustborn stole a water pump from the Brass Covenant. Stop the cargo
## truck before it reaches the fortress gate.
## Win: cargo truck destroyed. Lose: it reaches the gate, or your car is wrecked
## (restart the whole mission). Stars: ★ win · ★★ + all escorts · ★★★ + under target time.

signal state_changed(state: int)
signal banner(text: String, color: Color)

enum State { COUNTDOWN, RUNNING, WON, LOST }

const CONVOY_SPEED := 20.0
const PLAYER_START := 8.0
const REAR_ESCORT_START := 400.0     ## Head start of the rear escort (track metres).
const GATE_MARGIN := 20.0            ## The convoy "arrives" this far before the gate.
const COUNTDOWN := 3.0
const FIRST_BIKE_DELAY := 6.0
const BIKE_INTERVAL := 3.0
## Placeholders until the economy is designed (docs/gdd.md).
const TARGET_TIME := 90.0            ## ★★★ and the XMR fast-finish bonus.
const FAST_BONUS_XMR := 50
const HEALTH := {"bike": 35.0, "escort": 250.0, "cargo": 400.0}
const OFF_TRACK_RESET := 1.5            ## Seconds off the road before the car is put back.
const TRUCK_GUN_DAMAGE_FACTOR := 0.5   ## Trucks are armoured against the auto-gun.
const BIKE_GUN_DAMAGE_FACTOR := 0.5    ## Weaving bikes are hard to hit; ram them or use steam.
const SCRAP := {"bike": 5, "escort": 20, "cargo": 40}

var state: int = State.COUNTDOWN
var countdown: float = COUNTDOWN
var elapsed: float = 0.0
var scrap: int = 0
var stars: int = 0
var xmr_bonus: int = 0
var result_reason: String = ""

var track: Track
var car: Car
var hud: Hud
var mission_hud: MissionHud
var cargo: ConvoyTruck
var escorts: Array[ConvoyTruck] = []
var bikes: Array[RaiderBike] = []

var _bike_timer: float = FIRST_BIKE_DELAY
var _bikes_released: int = 0
var _gate_warning_given: bool = false
var _off_track_time: float = 0.0
## How often the car was put back on the track (for tests and balancing).
var track_resets: int = 0
## The player's trade cargo on this road (a copy; GameState only changes on arrival).
var trade_cargo: Dictionary = {}
var crates_lost: Array[String] = []
## Town names for the result screen (the road from GameState: departure -> destination).
var from_town: String = ""
var to_town: String = ""
var _start_health: float = 100.0
var _damage_steps: int = 0   # How many DAMAGE_PER_BROKEN_CRATE steps have been counted.
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	World.add_environment(self)
	_build_track()
	World.add_ground(self, Vector3(150, 0, -1200), 3600.0)
	_decorate()
	_build_gate()
	_spawn_player()
	_spawn_convoy()
	_build_hud()
	_set_running(false)
	banner.emit("3", Art.BRASS)


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			var before := ceili(countdown)
			countdown -= delta
			if ceili(countdown) != before and countdown > 0.0:
				banner.emit(str(ceili(countdown)), Art.BRASS)
			if countdown <= 0.0:
				state = State.RUNNING
				_set_running(true)
				banner.emit("GO! Stop the cargo truck!", Art.NEON_CYAN)
				state_changed.emit(state)
		State.RUNNING:
			elapsed += delta
			_release_bikes(delta)
			_check_off_track(delta)
			if not cargo.is_alive():
				_finish(true, "Cargo truck stopped. The pump is safe!")
			elif car.is_wrecked:
				_finish(false, "Your car was wrecked.")
			elif cargo.progress >= track.length - GATE_MARGIN:
				_finish(false, "The convoy reached the fortress.")
			elif not _gate_warning_given and track.length - cargo.progress < 500.0:
				_gate_warning_given = true
				banner.emit("Convoy 500 m from the fortress!", Art.NEON_MAGENTA)


## Safety net: if the car ends up outside the walls (not in a shortcut), put it
## back on the road at the same point after a moment.
func _check_off_track(delta: float) -> void:
	var pos := car.model.global_position
	var s := track.closest_offset(pos)
	var lane := track.lane_of(pos, s)
	var outside := absf(lane) > Track.WIDTH * 0.5 + 1.0 and not track.in_shortcut(pos)
	if outside or pos.y < -5.0:
		_off_track_time += delta
	else:
		_off_track_time = 0.0
	if _off_track_time >= OFF_TRACK_RESET and not car.is_wrecked:
		_off_track_time = 0.0
		track_resets += 1
		var safe_lane := clampf(lane, -Track.WIDTH * 0.25, Track.WIDTH * 0.25)
		car.reset_to(track.transform_at(s, safe_lane, 1.2), 15.0)
		banner.emit("Back on track", Art.NEON_CYAN)


func player_progress() -> float:
	return track.closest_offset(car.model.global_position)


func all_escorts_destroyed() -> bool:
	for truck in escorts:
		if truck.is_alive():
			return false
	for bike in bikes:
		if bike.is_alive():
			return false
	return true


func _finish(won: bool, reason: String) -> void:
	state = State.WON if won else State.LOST
	result_reason = reason
	_set_running(false)
	if won:
		stars = 1
		if all_escorts_destroyed():
			stars = 2
			if elapsed < TARGET_TIME:
				stars = 3
		xmr_bonus = FAST_BONUS_XMR if elapsed < TARGET_TIME else 0
		GameState.complete_road({
			"scrap": scrap, "xmr_bonus": xmr_bonus, "stars": stars, "time": elapsed,
			"car_health": car.health, "cargo": trade_cargo, "crates_lost": crates_lost,
		})
	state_changed.emit(state)


## Damage breaks crates: one for every DAMAGE_PER_BROKEN_CRATE taken this road.
func _on_car_health_changed(value: float, _max_value: float) -> void:
	if state != State.RUNNING:
		return
	var steps := int((_start_health - value) / GameState.DAMAGE_PER_BROKEN_CRATE)
	var due := steps - _damage_steps
	if due <= 0:
		return
	_damage_steps = steps
	for good in GameState.break_crates(trade_cargo, due):
		crates_lost.append(good)
		car.break_crate()
		banner.emit("A crate of %s broke!" % String(TradeData.GOODS[good]["name"]).to_lower(), Art.COPPER.lightened(0.3))


func _set_running(running: bool) -> void:
	car.controls_enabled = running
	cargo.active = running
	for truck in escorts:
		truck.active = running
	for bike in bikes:
		bike.active = running
		# Bikes only chase the car while the mission runs (not in the countdown or after the end).
		bike.car = car if running else null
		if not running:
			bike.state = RaiderBike.State.WITH_CONVOY


func _release_bikes(delta: float) -> void:
	if _bikes_released >= bikes.size():
		return
	_bike_timer -= delta
	if _bike_timer <= 0.0:
		_bike_timer = BIKE_INTERVAL
		var bike := bikes[_bikes_released]
		_bikes_released += 1
		if bike.is_alive():
			bike.release()
		if _bikes_released == 1:
			banner.emit("Raider bikes dropping back!", Art.RUSTBORN_RED.lightened(0.3))


func _on_enemy_destroyed(enemy: Enemy) -> void:
	scrap += enemy.scrap_value
	hud.scrap = scrap
	if enemy is ConvoyTruck and (enemy as ConvoyTruck).kind == "escort" and state == State.RUNNING:
		banner.emit("Escort truck wrecked!", Art.BRASS)


func _on_harpoon_released(broke_free: bool) -> void:
	if broke_free and state == State.RUNNING:
		banner.emit("Broke free!", Art.NEON_CYAN)


# --- Building the level -----------------------------------------------------

func _build_track() -> void:
	var points := PackedVector3Array([
		# Canyon
		Vector3(0, 0, 0), Vector3(0, 0, -200), Vector3(60, 0, -380),
		Vector3(20, 0, -560), Vector3(-60, 0, -720), Vector3(-60, 0, -900),
		# Dry riverbed, with a U-bend you can cut through (shortcut)
		Vector3(0, 0, -1050), Vector3(120, 0, -1200), Vector3(200, 0, -1150),
		Vector3(200, 0, -950), Vector3(240, 0, -880), Vector3(280, 0, -950),
		Vector3(280, 0, -1250),
		# Ruined highway to the fortress
		Vector3(320, 0, -1400), Vector3(300, 0, -1600), Vector3(340, 0, -1800),
		Vector3(340, 0, -2000), Vector3(300, 0, -2200), Vector3(300, 0, -2400),
		Vector3(260, 0, -2600), Vector3(300, 0, -2800), Vector3(300, 0, -3000),
	])
	var sections: Array[Dictionary] = [
		{"name": "canyon", "until": 5, "wall_height": 12.0,
			"wall_color": Art.RUST.lerp(Art.SAND, 0.3), "road_color": Art.SAND.darkened(0.12)},
		{"name": "riverbed", "until": 12, "wall_height": 3.0,
			"wall_color": Art.SAND.darkened(0.35), "road_color": Color("9c7b54")},
		{"name": "highway", "until": 21, "wall_height": 1.3,
			"wall_color": Color("8a8070"), "road_color": Color("3a3430"), "stripes": true},
	]
	var shortcuts: Array[Dictionary] = [{"center": Vector3(239, 0, -1165), "radius": 36.0}]
	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.setup(points, sections, shortcuts)


func _decorate() -> void:
	var rock_materials := [Art.mat(Art.RUST, 1.0), Art.mat(Art.OIL.lightened(0.15), 1.0), Art.mat(Art.SAND.darkened(0.3), 1.0)]
	var s := 30.0
	while s < track.length - 60.0:
		var section := track.section_at(s)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var pos := track.beside(s, side, _rng.randf_range(3.0, 14.0))
		if not track.in_shortcut(pos):
			match section["name"]:
				"highway":
					_wrecked_car(pos)
				_:
					var radius := _rng.randf_range(1.5, 4.0)
					var material: Material = rock_materials[_rng.randi() % rock_materials.size()]
					Art.lumpy_sphere(self, radius, radius * 1.4, pos, material)
		s += _rng.randf_range(25.0, 45.0)

	# Shortcut: a rough gravel patch between the two legs of the riverbed U-bend.
	for zone in track.shortcut_zones:
		var center: Vector3 = zone["center"]
		var patch := Art.cylinder(self, zone["radius"], 0.04, center + Vector3.UP * 0.02, Art.mat(Color("8a6c48"), 1.0), 16)
		patch.scale = Vector3(1.0, 1.0, 0.6)

	# Start line.
	var start := track.transform_at(PLAYER_START + 6.0, 0.0, 0.06)
	var line := Art.box(self, Vector3(Track.WIDTH, 0.05, 1.0), Vector3.ZERO, Art.mat(Art.BRASS, 0.5, 0.6))
	line.global_transform = start

	# A dead Neon Remnant billboard on the highway (small neon accent).
	var billboard_s: float = float(track.sections[2]["start"]) + 300.0
	var base := track.beside(billboard_s, 1.0, 6.0)
	var post := Art.box(self, Vector3(0.8, 8.0, 0.8), base + Vector3(0, 4, 0), Art.mat(Art.OIL))
	post.rotation.z = 0.08
	var board := Art.box(self, Vector3(7.0, 2.4, 0.3), base + Vector3(0, 8, 0), Art.neon(Art.NEON_MAGENTA, 2.5))
	board.rotation.y = Vector3.FORWARD.signed_angle_to(track.forward_at(billboard_s), Vector3.UP)


func _wrecked_car(pos: Vector3) -> void:
	var rust := Art.mat(Art.RUST.lerp(Art.OIL, _rng.randf() * 0.5))
	var body := Art.box(self, Vector3(2.0, 1.0, 4.0), pos + Vector3(0, 0.5, 0), rust)
	body.rotation = Vector3(0, _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))
	Art.box(body, Vector3(1.6, 0.7, 1.8), Vector3(0, 0.8, 0.3), rust)


## The Rustborn fortress: rust walls, brass-capped towers, closed gate.
func _build_gate() -> void:
	var xf := track.transform_at(track.length, 0.0, 0.0)
	var gate := StaticBody3D.new()
	gate.name = "FortressGate"
	add_child(gate)
	gate.global_transform = xf
	var rust := Art.mat(Art.RUST.darkened(0.1), 1.0)
	var red := Art.mat(Art.RUSTBORN_RED, 0.8)
	var brass := Art.mat(Art.BRASS, 0.4, 0.8)
	var wall_size := Vector3(Track.WIDTH + 40.0, 14.0, 3.0)
	Art.box(gate, wall_size, Vector3(0, 7, -2), rust)
	Art.box(gate, Vector3(14.0, 10.0, 0.6), Vector3(0, 5, -0.3), red)    # gate doors
	for x: float in [-16.0, 16.0]:
		Art.cylinder(gate, 3.5, 20.0, Vector3(x, 10, -1), rust, 8)
		Art.cone(gate, 4.2, 5.0, Vector3(x, 22.5, -1), brass)
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		Art.cone(gate, 0.3, 2.5, Vector3(x, 11.2, -0.3), brass)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = wall_size
	shape.shape = box
	shape.position = Vector3(0, 7, -2)
	gate.add_child(shape)


func _spawn_player() -> void:
	car = Car.new()
	car.name = "PlayerCar"
	var start := track.transform_at(PLAYER_START, 0.0, 1.2)
	car.position = start.origin
	car.start_yaw = Vector3.FORWARD.signed_angle_to(track.forward_at(PLAYER_START), Vector3.UP)
	add_child(car)
	# Bring the car's armour and cargo from the town the player set off from.
	from_town = TradeData.town_name(GameState.town)
	to_town = TradeData.town_name(GameState.current_road()["to"])
	car.health = GameState.car_health
	_start_health = car.health
	trade_cargo = GameState.cargo.duplicate()
	car.set_crates(GameState.cargo_count())
	car.health_changed.connect(_on_car_health_changed)
	var camera := ChaseCamera.new()
	camera.car = car
	add_child(camera)
	camera.current = true
	camera.snap()


func _spawn_convoy() -> void:
	# Front to back: cargo truck, escort 1, escort 2 (the rear one you meet first).
	cargo = _truck("cargo", REAR_ESCORT_START + 55.0, 0.0)
	escorts.append(_truck("escort", REAR_ESCORT_START + 27.0, 3.0))
	escorts.append(_truck("escort", REAR_ESCORT_START, -3.0))
	cargo.harpoon_released.connect(_on_harpoon_released)
	var bike_lanes: Array[float] = [-6.0, 6.0, -2.0, 2.0]
	for i in bike_lanes.size():
		var bike := RaiderBike.new()
		bike.track = track
		bike.car = car
		bike.progress = REAR_ESCORT_START - 14.0 - i * 6.0
		bike.lane = bike_lanes[i]
		bike.convoy_speed = CONVOY_SPEED
		bike.max_health = HEALTH["bike"]
		bike.scrap_value = SCRAP["bike"]
		bike.gun_damage_factor = BIKE_GUN_DAMAGE_FACTOR
		add_child(bike)
		bike.destroyed.connect(_on_enemy_destroyed)
		bikes.append(bike)


func _truck(kind: String, progress: float, lane: float) -> ConvoyTruck:
	var truck := ConvoyTruck.new()
	truck.kind = kind
	truck.track = track
	truck.car = car
	truck.progress = progress
	truck.base_lane = lane
	truck.speed = CONVOY_SPEED
	truck.max_health = HEALTH[kind]
	truck.scrap_value = SCRAP[kind]
	truck.gun_damage_factor = TRUCK_GUN_DAMAGE_FACTOR
	add_child(truck)
	truck.destroyed.connect(_on_enemy_destroyed)
	return truck


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.car = car
	hud.weapons = car.weapons
	hud.mission_mode = true
	layer.add_child(hud)
	mission_hud = MissionHud.new()
	mission_hud.mission = self
	layer.add_child(mission_hud)
