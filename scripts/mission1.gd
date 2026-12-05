class_name Mission1
extends Mission
## Mission 1 – "Chase the Rustborn Convoy" (see docs/gdd.md, docs/mission1.md).
## The road from Cinder Cross to Sump City. The Rustborn stole a water pump
## from the Brass Covenant: stop the cargo truck before it reaches the fortress.
## Win: cargo truck destroyed. Lose: it reaches the gate, or your car is wrecked
## (restart the whole mission). Stars: ★ win · ★★ + all escorts · ★★★ + under target time.

const CONVOY_SPEED := 20.0
const REAR_ESCORT_START := 400.0     ## Head start of the rear escort (track metres).
const GATE_MARGIN := 20.0            ## The convoy "arrives" this far before the gate.
const FIRST_BIKE_DELAY := 6.0
const BIKE_INTERVAL := 3.0
## Placeholders until the economy is designed (docs/gdd.md).
const TARGET_TIME := 90.0            ## ★★★ and the XMR fast-finish bonus.
const FAST_BONUS_XMR := 50
const HEALTH := {"bike": 35.0, "escort": 250.0, "cargo": 400.0}
const TRUCK_GUN_DAMAGE_FACTOR := 0.5   ## Trucks are armoured against the auto-gun.
const BIKE_GUN_DAMAGE_FACTOR := 0.5    ## Weaving bikes are hard to hit; ram them or use steam.
const SCRAP := {"bike": 5, "escort": 20, "cargo": 40}

var cargo: ConvoyTruck
var escorts: Array[ConvoyTruck] = []
var bikes: Array[RaiderBike] = []

var _bike_timer: float = FIRST_BIKE_DELAY
var _bikes_released: int = 0
var _gate_warning_given: bool = false


func _build_level() -> void:
	_build_track()
	World.add_ground(self, Vector3(150, 0, -1200), 3600.0)
	_decorate()
	_build_gate()


func _go_text() -> String:
	return "GO! Stop the cargo truck!"


func _update_running(delta: float) -> void:
	_release_bikes(delta)
	if not cargo.is_alive():
		_finish(true, "Cargo truck stopped. The pump is safe!")
	elif cargo.progress >= track.length - GATE_MARGIN:
		_finish(false, "The convoy reached the fortress.")
	elif not _gate_warning_given and track.length - cargo.progress < 500.0:
		_gate_warning_given = true
		banner.emit("Convoy 500 m from the fortress!", Art.NEON_MAGENTA)


func all_escorts_destroyed() -> bool:
	for truck in escorts:
		if truck.is_alive():
			return false
	for bike in bikes:
		if bike.is_alive():
			return false
	return true


func _compute_rewards() -> void:
	stars = 1
	if all_escorts_destroyed():
		stars = 2
		if elapsed < TARGET_TIME:
			stars = 3
	xmr_bonus = FAST_BONUS_XMR if elapsed < TARGET_TIME else 0


func _set_running(running: bool) -> void:
	super(running)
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


func _enemy_destroyed(enemy: Enemy) -> void:
	if enemy is ConvoyTruck and (enemy as ConvoyTruck).kind == "escort" and state == State.RUNNING:
		banner.emit("Escort truck wrecked!", Art.BRASS)


func _on_harpoon_released(broke_free: bool) -> void:
	if broke_free and state == State.RUNNING:
		banner.emit("Broke free!", Art.NEON_CYAN)


# --- HUD ----------------------------------------------------------------------

func hud_markers() -> Array[Dictionary]:
	var dead := Color(0.3, 0.3, 0.3)
	var markers: Array[Dictionary] = []
	for truck in escorts:
		markers.append({"t": truck.progress / track.length, "color": Art.RUSTBORN_RED if truck.is_alive() else dead, "r": 6.0, "ring": false})
	markers.append({"t": cargo.progress / track.length, "color": Art.RUSTBORN_RED.lightened(0.2) if cargo.is_alive() else dead, "r": 9.0, "ring": true})
	return markers


func hud_info() -> String:
	var to_gate := maxf(track.length - cargo.progress, 0.0)
	var gap := maxf(cargo.progress - player_progress(), 0.0)
	return "Convoy %d m from fortress   ·   cargo %d m ahead" % [int(to_gate), int(gap)]


func hud_timer_text() -> String:
	return MissionHud.format_time(elapsed) + "   (3 stars: under " + MissionHud.format_time(TARGET_TIME) + ")" + heat_text()


func hud_alert() -> String:
	return "HARPOONED!  HOLD BOOST TO BREAK FREE" if cargo.harpoon_attached else ""


func hud_warning() -> String:
	var warning := ""
	if cargo.is_alive() and cargo.attack_state == ConvoyTruck.Attack.WINDUP:
		warning = "HARPOON AIMING - STEER AWAY!"
	for truck in escorts:
		if truck.is_alive() and truck.attack_state == ConvoyTruck.Attack.WINDUP:
			warning = "TURRET CHARGING - DODGE!"
	return warning


func star_rules() -> String:
	return "1 star: win  ·  2: all escorts wrecked  ·  3: also under " + MissionHud.format_time(TARGET_TIME)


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

	_start_line()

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


func _spawn_enemies() -> void:
	# Front to back: cargo truck, escort 1, escort 2 (the rear one you meet first).
	cargo = _truck("cargo", REAR_ESCORT_START + 55.0, 0.0)
	escorts.append(_truck("escort", REAR_ESCORT_START + 27.0, 3.0))
	escorts.append(_truck("escort", REAR_ESCORT_START, -3.0))
	cargo.harpoon_released.connect(_on_harpoon_released)
	# Heat: one extra bike per level.
	var all_lanes: Array[float] = [-6.0, 6.0, -2.0, 2.0, -4.0, 4.0, 0.0]
	var bike_lanes: Array[float] = []
	for i in mini(4 + heat, all_lanes.size()):
		bike_lanes.append(all_lanes[i])
	for i in bike_lanes.size():
		bikes.append(_make_bike(REAR_ESCORT_START - 14.0 - i * 6.0, bike_lanes[i], CONVOY_SPEED,
			HEALTH["bike"], SCRAP["bike"], BIKE_GUN_DAMAGE_FACTOR))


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
	_add_enemy(truck)
	return truck
