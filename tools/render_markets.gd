extends SceneTree
## Renders the market backdrops for the town screens (art/markets/<town>.jpg),
## one street-level scene per town, built from the game's own low-poly
## primitives (Art) so they match the roads. From the repo root:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 1920x1080 \
##       -s tools/render_markets.gd -- [town_id ...]
## No ids: every town. The town screen shows them behind its panels
## (scripts/town.gd); keep the interesting parts in the top third and at the
## edges, and no big town-name signs mid-picture (the screen has the name).
## Lore and faction cues: docs/art-style.md ("Market backdrops").

const W := 1920
const H := 1080
const OUT_DIR := "res://art/markets"
const TOWNS := ["cinder_cross", "sump_city", "static_mile", "holdfast_dam", "rustcradle", "lumen_vault"]

var _queue: Array = []
var _scene: Node3D
var _frame := 0
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	root.size = Vector2i(W, H)
	var args := OS.get_cmdline_user_args()
	_queue = Array(args) if args.size() > 0 else TOWNS.duplicate()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_next()


func _process(_d: float) -> bool:
	if _scene == null:
		return true
	_frame += 1
	if _frame < 12:   # let shadows, glow and Label3D settle
		return false
	var img := root.get_viewport().get_texture().get_image()
	var id: String = _queue.pop_front()
	var path := ProjectSettings.globalize_path("%s/%s.jpg" % [OUT_DIR, id])
	img.save_jpg(path, 0.88)
	print("saved ", path)
	_scene.queue_free()
	_scene = null
	if _queue.is_empty():
		quit(0)
		return true
	_next()
	return false


func _next() -> void:
	_frame = 0
	_scene = Node3D.new()
	root.add_child(_scene)
	_rng.seed = 7
	call("_build_" + String(_queue[0]))


# --- Cinder Cross: the neutral crossroads market, late afternoon -----------------

func _build_cinder_cross() -> void:
	_env(Color("b06a3a"), Color("f0b878"), Color("e8a868"), 0.0035, Vector3(-14, -150, 0), Color("ffc890"), 1.5, 0.45)
	_ground(Art.SAND.darkened(0.1))
	_road(Vector3(0, 0, -40), Vector3(9, 0.02, 120), Art.SAND.darkened(0.35))
	_road(Vector3(0, 0, -34), Vector3(120, 0.02, 8), Art.SAND.darkened(0.35))
	var cloths := [Color("c0602a"), Color("2f7a78"), Color("b5a642"), Color("8a3a2a"), Color("d8b48a")]
	for i in 7:
		var z := -8.0 - i * 6.5
		_stall(Vector3(-7.5, 0, z), PI / 2.0, cloths[i % cloths.size()], true)
		_stall(Vector3(7.5, 0, z - 3.0), -PI / 2.0, cloths[(i + 2) % cloths.size()], i % 2 == 0)
	for i in 6:
		var z := -10.0 - i * 9.0
		_shack(Vector3(-14.0 - _rng.randf() * 3.0, 0, z), Vector3(6, 4.0 + _rng.randf() * 3.0, 7), _rng.randf_range(-0.2, 0.2))
		_shack(Vector3(14.0 + _rng.randf() * 3.0, 0, z - 4.0), Vector3(6, 4.0 + _rng.randf() * 4.0, 7), _rng.randf_range(-0.2, 0.2))
	# The crossing: the signpost and its old-road arms.
	var post := Art.mat(Color("5a4a3a"), 0.95)
	Art.cylinder(_scene, 0.25, 9.0, Vector3(0, 4.5, -34), post, 6)
	var arms := [["SUMP CITY", 0.9], ["STATIC MILE", -0.7], ["GEARJAW", 2.4]]
	for k in arms.size():
		var arm := Node3D.new()
		arm.position = Vector3(0, 7.6 - k * 1.1, -34)
		arm.rotation.y = arms[k][1]
		_scene.add_child(arm)
		Art.box(arm, Vector3(4.2, 0.7, 0.15), Vector3(2.0, 0, 0), Art.mat(Color("a8865a"), 0.9))
		_label(arm, arms[k][0], Vector3(2.0, 0, 0.09), Color("2b2420"), 56, 0.012)
	_bulbs(Vector3(-7.5, 4.6, -6), Vector3(7.5, 4.6, -12), 14, Color(1.0, 0.75, 0.4))
	_bulbs(Vector3(-7.5, 4.8, -24), Vector3(7.5, 4.8, -30), 14, Color(1.0, 0.75, 0.4))
	_fire_barrel(Vector3(-3.5, 0, -16))
	_fire_barrel(Vector3(3.8, 0, -29))
	# A dead water tower and a wind pump on the skyline.
	_tower(Vector3(-22, 0, -70), Art.RUST)
	_windpump(Vector3(26, 0, -62))
	# Jerky racks: Ma Tallow's trade.
	for x: float in [-4.5, 4.5]:
		_jerky_rack(Vector3(x, 0, -9.0))
	_crowd(Vector3(0, 0, -20), 18, 4.0, 24.0)
	_camera(Vector3(0.6, 2.1, 2.0), Vector3(0, 4.0, -40), 58.0)


# --- Sump City: Brass Covenant pump town, hazy noon -------------------------------

func _build_sump_city() -> void:
	_env(Color("6f7e6a"), Color("c8c09a"), Color("b0a880"), 0.004, Vector3(-40, -35, 0), Color("fff0c8"), 1.4, 0.5)
	_ground(Color("6a6448"))
	_road(Vector3(0, 0, -40), Vector3(10, 0.02, 120), Color("4a4630"))
	var brass := Art.mat(Art.BRASS, 0.35, 0.8)
	var copper := Art.mat(Art.COPPER, 0.4, 0.7)
	var iron := Art.mat(Color("3a3a34"), 0.6, 0.5)
	# The pump houses: brick, brass trim, boilers.
	for i in 5:
		var z := -10.0 - i * 11.0
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * (13.0 + _rng.randf() * 2.0), 0, z - (5.0 if side > 0 else 0.0))
			var h := 6.0 + _rng.randf() * 4.0
			Art.box(_scene, Vector3(7, h, 9), p + Vector3(0, h * 0.5, 0), Art.mat(Color("7a5040"), 0.95))
			Art.box(_scene, Vector3(7.3, 0.4, 9.3), p + Vector3(0, h, 0), brass)
			var boiler := Art.cylinder(_scene, 1.4, 5.0, p + Vector3(-side * 4.4, 1.6, 0), copper, 12)
			boiler.rotation.x = PI / 2.0
			Art.cylinder(_scene, 0.35, 4.0, p + Vector3(-side * 4.4, h + 1.5, 0), iron, 8)
			_steam(p + Vector3(-side * 4.4, h + 4.0, 0), 4)
			_gauge(p + Vector3(-side * 3.55, 3.4, 2.5), side)
	# A big pipe over the street, dripping, and the water tower.
	for z: float in [-14.0, -36.0]:
		var pipe := Art.cylinder(_scene, 0.9, 26.0, Vector3(0, 8.5, z), copper, 12)
		pipe.rotation.z = PI / 2.0
		for x: float in [-6.0, 0.0, 6.0]:
			Art.cylinder(_scene, 1.05, 0.4, Vector3(x, 8.5, z), brass, 12).rotation.z = PI / 2.0
	_water_tower(Vector3(-6, 0, -68))
	_pump_tower(Vector3(18, 0, -58))
	# Guild stalls: clean, orderly, brass-cornered; water barrels.
	for i in 5:
		var z := -8.0 - i * 7.0
		_stall(Vector3(-6.5, 0, z), PI / 2.0, Color("3c5a6a") if i % 2 == 0 else Color("8a7a4a"), false)
		_barrels(Vector3(6.0, 0, z - 2.0), Color("4a6a7a"))
	_banner(Vector3(-9.6, 5.0, -18), Color("b5a642"), "BY VALVE\nAND GAUGE")
	_banner(Vector3(9.6, 5.0, -26), Color("b5a642"), "GUILD\nRATE")
	_crowd(Vector3(0, 0, -22), 14, 3.5, 24.0)
	_camera(Vector3(-0.8, 2.0, 2.0), Vector3(0, 5.0, -40), 60.0)


# --- Static Mile: Neon Remnant enclave, night ------------------------------------

func _build_static_mile() -> void:
	_env(Color("120e1e"), Color("3a2a4a"), Color("2a1e30"), 0.008, Vector3(-30, 40, 0), Color("8a90c0"), 0.25, 0.35)
	_ground(Color("1c1a20"), 0.35, 0.4)
	_road(Vector3(0, 0, -40), Vector3(10, 0.02, 120), Color("141218"), 0.2, 0.5)
	var chrome := Art.mat(Color("3a3e46"), 0.25, 0.85)
	var neon_cols := [Art.NEON_MAGENTA, Art.NEON_CYAN]
	var words := ["CHIPS", "STATIC", "SIGNAL", "24/7", "DATA", "LOAN", "MEM", "GLOW"]
	for i in 7:
		var z := -10.0 - i * 9.0
		for side: float in [-1.0, 1.0]:
			var h := 10.0 + _rng.randf() * 22.0
			var p := Vector3(side * (11.0 + _rng.randf() * 3.0), 0, z - (4.0 if side > 0 else 0.0))
			Art.box(_scene, Vector3(7, h, 8), p + Vector3(0, h * 0.5, 0), chrome)
			var col: Color = neon_cols[(i + int(side > 0)) % 2]
			Art.box(_scene, Vector3(7.1, 0.15, 8.1), p + Vector3(0, h * 0.7, 0), Art.neon(col, 2.5))
			Art.box(_scene, Vector3(0.15, h, 0.15), p + Vector3(-side * 3.55, h * 0.5, 4.0), Art.neon(col, 2.0))
			if _rng.randf() < 0.8:
				var sign_pos := p + Vector3(-side * 3.7, 4.0 + _rng.randf() * 5.0, 0)
				_vertical_sign(sign_pos, words[(i * 2 + int(side > 0)) % words.size()], col, side)
			_light(p + Vector3(-side * 4.5, 3.0, 0), col, 2.5, 12.0)
	# Cables strung across, a holo billboard, a dead old-world sign.
	for k in 6:
		var z := -8.0 - k * 10.0
		_cable(Vector3(-9, 9.0 + k * 0.7, z), Vector3(9, 10.0 + k * 0.5, z - 2.0))
	_holo(Vector3(0, 15.0, -52), Vector3(14, 6, 0.1), Art.NEON_CYAN, "STATIC MILE\nCOMPLIMENTARY NEON")
	for i in 4:
		_kiosk(Vector3(-5.5, 0, -9.0 - i * 9.0), PI / 2.0, neon_cols[i % 2])
		_kiosk(Vector3(5.5, 0, -13.0 - i * 9.0), -PI / 2.0, neon_cols[(i + 1) % 2])
	_crowd(Vector3(0, 0, -24), 16, 3.0, 26.0, Color("2a2a34"))
	_camera(Vector3(0.0, 1.8, 2.0), Vector3(0, 6.0, -40), 62.0)


# --- Holdfast Dam: the Covenant mother house, cold morning ----------------------

func _build_holdfast_dam() -> void:
	_env(Color("4a6478"), Color("b8b8ac"), Color("8a8c86"), 0.0025, Vector3(-18, 125, 0), Color("ffd8a8"), 1.5, 0.35)
	_ground(Color("4e4a42"))
	var concrete := Art.mat(Color("7a766c"), 0.95)
	var brass := Art.mat(Art.BRASS, 0.35, 0.8)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.45, 0.75, 0.9, 0.85)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.1
	water.emission_enabled = true
	water.emission = Color(0.4, 0.6, 0.7)
	water.emission_energy_multiplier = 0.8
	# The dam wall across the whole view, sluices pouring, gauge towers.
	Art.box(_scene, Vector3(220, 46, 10), Vector3(0, 23, -78), concrete)
	Art.box(_scene, Vector3(220, 1.2, 11), Vector3(0, 46.6, -78), brass)
	for k in 26:   # rust and water stains down the wall
		var sx := -100.0 + k * 8.0 + _rng.randf_range(-2.0, 2.0)
		var sh := _rng.randf_range(10.0, 34.0)
		Art.box(_scene, Vector3(_rng.randf_range(1.0, 3.5), sh, 0.2), Vector3(sx, 46.0 - sh * 0.5, -72.9), Art.mat(Color("4e4a42") if k % 3 else Art.RUST.darkened(0.2), 0.95))
	for x: float in [-24.0, 24.0]:   # brass penstocks down the face
		Art.cylinder(_scene, 1.4, 44.0, Vector3(x, 22, -71.6), Art.mat(Art.BRASS, 0.35, 0.8), 12)
	for x: float in [-36.0, -12.0, 12.0, 36.0]:
		Art.box(_scene, Vector3(8, 10, 1.2), Vector3(x, 12, -72.6), Art.mat(Art.OIL, 0.6, 0.5))
		Art.box(_scene, Vector3(6, 12, 4), Vector3(x, 6, -70), water)
		_steam(Vector3(x, 1.5, -66), 5, Color(0.9, 0.95, 1.0, 0.45))
		Art.box(_scene, Vector3(9, 0.8, 1.4), Vector3(x, 17.5, -72.5), Art.neon(Color(1.0, 0.75, 0.3), 1.8))
	for x: float in [-60.0, 60.0]:
		Art.box(_scene, Vector3(8, 60, 8), Vector3(x, 30, -72), concrete)
		_gauge(Vector3(x, 40, -67.9), 1.0, 3.0)
	# The market at the foot of the dam: covenant stalls, valve crates, cranes.
	for i in 6:
		var z := -10.0 - i * 7.0
		_stall(Vector3(-7.0, 0, z), PI / 2.0, Color("4a5a6a") if i % 2 == 0 else Color("b5a642").darkened(0.2), false)
		_stall(Vector3(7.0, 0, z - 3.5), -PI / 2.0, Color("6a4a3a") if i % 2 == 0 else Color("4a5a6a"), false)
	for x: float in [-16.0, 18.0]:
		_crane(Vector3(x, 0, -38), brass)
	_valve_stack(Vector3(-3.5, 0, -12))
	_valve_stack(Vector3(3.8, 0, -27))
	_road(Vector3(0, 0, -40), Vector3(10, 0.02, 120), Color("55524a"))
	_crowd(Vector3(0, 0, -22), 14, 3.5, 24.0)
	_camera(Vector3(0.0, 2.0, 2.0), Vector3(0, 12.0, -60), 62.0)


# --- Rustcradle: the free Rustborn clans' wreck town, red sunset ----------------

func _build_rustcradle() -> void:
	_env(Color("2a1a2e"), Color("d8703a"), Color("8a4a3a"), 0.004, Vector3(-8, 160, 0), Color("ffb47a"), 1.6, 0.3)
	_ground(Color("4a3a2e"))
	_road(Vector3(0, 0, -40), Vector3(11, 0.02, 120), Color("4a3428"))
	var paints := [Art.RUST, Color("d8862a").darkened(0.3), Color("5a5a52"), Art.RUSTBORN_RED, Color("3a3a30")]
	# Walls of stacked wrecks on both sides.
	for i in 14:
		var z := -6.0 - i * 4.6
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * (10.0 + _rng.randf() * 4.0), 0, z)
			for k in _rng.randi_range(2, 5):
				var w := Art.box(_scene, Vector3(2.4, 1.3, 4.4), p + Vector3(_rng.randf_range(-0.5, 0.5), 0.65 + k * 1.3, 0),
					Art.mat(paints[_rng.randi() % paints.size()], 0.9, 0.2))
				w.rotation.y = PI / 2.0 + _rng.randf_range(-0.4, 0.4)
	# The forge: a furnace mouth, sparks of fire light; the clan gate.
	var forge := Vector3(-6.5, 0, -20)
	Art.box(_scene, Vector3(5, 5, 5), forge + Vector3(0, 2.5, 0), Art.mat(Color("3a2a24"), 0.95))
	Art.box(_scene, Vector3(2.2, 1.8, 0.2), forge + Vector3(2.55, 1.6, 0), Art.neon(Color(1.0, 0.45, 0.1), 4.0)).rotation.y = PI / 2.0
	Art.cylinder(_scene, 0.6, 7.0, forge + Vector3(0, 8.5, 0), Art.mat(Art.RUST), 8)
	_light(forge + Vector3(4.0, 2.0, 0), Color(1.0, 0.5, 0.15), 5.0, 16.0)
	_steam(forge + Vector3(0, 13.0, 0), 4, Color(0.25, 0.22, 0.2, 0.7))
	_fire_barrel(Vector3(3.0, 0, -14))
	_fire_barrel(Vector3(-3.0, 0, -36))
	_gate(Vector3(0, 0, -64))
	# The Smelter, parked: Rustcradle's champion war rig.
	_war_rig(Vector3(4.2, 0, -30))
	for k in 4:
		_banner(Vector3(-9.0 if k % 2 == 0 else 9.0, 5.5, -10.0 - k * 12.0), Color("d8862a"), ["CLANS", "NEVER\nWASTE\nA BOLT", "SMELTER", "FREE"][k])
	_crowd(Vector3(0, 0, -24), 14, 3.5, 26.0, Color("5a3a2a"))
	_camera(Vector3(0.0, 2.0, 2.0), Vector3(0, 6.0, -40), 60.0)


# --- Lumen Vault: the Neon Remnant's sealed data bunker, blue dusk --------------

func _build_lumen_vault() -> void:
	_env(Color("1a2236"), Color("6a7a96"), Color("4a5470"), 0.004, Vector3(-8, -20, 0), Color("9ab0d0"), 0.5, 0.3)
	_ground(Color("8a826c"), 0.5, 0.1)
	_road(Vector3(0, 0, -40), Vector3(12, 0.02, 120), Color("4c4f54"), 0.4, 0.4)
	var concrete := Art.mat(Color("6e7176"), 0.9)
	var chrome := Art.mat(Color("b4b8bc"), 0.15, 0.9)
	var cyan := Color(0.2, 0.95, 1.0)
	var magenta := Art.NEON_MAGENTA
	# The hill of fused sand, the wall, the door with neon edges, the holo board.
	Art.lumpy_sphere(_scene, 60.0, 40.0, Vector3(0, 0, -150), Art.mat(Color("c9c0a8"), 0.4, 0.1))
	Art.box(_scene, Vector3(180, 32, 10), Vector3(0, 16, -82), concrete)
	Art.box(_scene, Vector3(18, 15, 0.8), Vector3(0, 7.5, -76.6), Art.mat(Color("3a3d42"), 0.3, 0.8))
	for x: float in [-9.6, 9.6]:
		Art.box(_scene, Vector3(0.6, 16.0, 0.6), Vector3(x, 8.0, -76.2), Art.neon(magenta, 3.0))
	Art.box(_scene, Vector3(19.8, 0.6, 0.6), Vector3(0, 15.8, -76.2), Art.neon(magenta, 3.0))
	_holo(Vector3(0, 23.0, -76.0), Vector3(18, 8, 0.1), cyan, "LUMEN VAULT\nTHE BOARD IS IN SESSION")
	for x: float in [-42.0, 42.0]:
		Art.cylinder(_scene, 5.5, 28.0, Vector3(x, 14, -90), concrete, 14)
		Art.cylinder(_scene, 5.1, 0.5, Vector3(x, 28.3, -90), Art.neon(cyan, 2.0), 14)
		_steam(Vector3(x, 31.0, -90), 5, Color(0.75, 0.85, 1.0, 0.4))
	# The custody yard: chrome towers, lamp posts, coolant canisters, the liaison's holo kiosk.
	for i in 6:
		var z := -8.0 - i * 10.0
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * 6.5, 0, z)
			Art.cylinder(_scene, 0.15, 7.0, p + Vector3(0, 3.5, 0), chrome, 6)
			Art.box(_scene, Vector3(0.5, 0.25, 0.5), p + Vector3(0, 7.1, 0), Art.neon(cyan, 2.5))
			_light(p + Vector3(0, 6.5, 0), cyan, 1.5, 10.0)
		var h := 9.0 + _rng.randf() * 16.0
		var t := Art.box(_scene, Vector3(6, h, 6), Vector3(-17.0 - _rng.randf() * 4.0, h * 0.5, z - 3.0), chrome)
		t.rotation.y = _rng.randf() * 0.6
		var h2 := 9.0 + _rng.randf() * 16.0
		Art.box(_scene, Vector3(6, h2, 6), Vector3(17.0 + _rng.randf() * 4.0, h2 * 0.5, z - 7.0), chrome).rotation.y = _rng.randf() * 0.6
	for i in 3:
		_canisters(Vector3(-4.0, 0, -14.0 - i * 14.0), cyan)
		_canisters(Vector3(4.2, 0, -20.0 - i * 14.0), cyan)
	_kiosk(Vector3(3.5, 0, -9.0), -PI / 2.0, cyan)
	_holo_figure(Vector3(2.4, 0, -9.0), cyan)
	_crowd(Vector3(0, 0, -30), 8, 3.0, 20.0, Color("3a3e46"))
	_camera(Vector3(0.0, 1.9, 2.0), Vector3(0, 9.0, -60), 60.0)


# --- Environment ------------------------------------------------------------------

func _env(top: Color, horizon: Color, fog: Color, fog_density: float, sun_deg: Vector3, sun_color: Color, sun_energy: float, ambient: float) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon
	sky_mat.ground_bottom_color = horizon.darkened(0.5)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = fog
	env.fog_density = fog_density
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	var we := WorldEnvironment.new()
	we.environment = env
	_scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_deg
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	_scene.add_child(sun)


func _camera(pos: Vector3, look: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 800.0
	_scene.add_child(cam)
	cam.look_at_from_position(pos, look)
	cam.current = true


func _ground(color: Color, roughness: float = 0.95, metallic: float = 0.0) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	plane.material = Art.mat(color, roughness, metallic)
	var g := MeshInstance3D.new()
	g.mesh = plane
	g.position = Vector3(0, 0, -200)
	_scene.add_child(g)


func _road(center: Vector3, size: Vector3, color: Color, roughness: float = 0.95, metallic: float = 0.0) -> void:
	Art.box(_scene, size, center + Vector3(0, 0.01, 0), Art.mat(color, roughness, metallic))


func _light(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	_scene.add_child(l)


func _label(parent: Node3D, text: String, pos: Vector3, color: Color, size: int, pixel: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)
	return l


func _sign(pos: Vector3, text: String, color: Color, size: int, pixel: float) -> void:
	var l := _label(_scene, text, pos, color, size, pixel)
	l.outline_size = 12
	l.outline_modulate = Color(0.1, 0.07, 0.05, 0.9)


# --- Props --------------------------------------------------------------------------

## A market stall: four posts, a counter, a slanted patched awning, goods on top.
func _stall(pos: Vector3, rot: float, cloth: Color, jerky: bool) -> void:
	var s := Node3D.new()
	s.position = pos
	s.rotation.y = rot
	_scene.add_child(s)
	var wood := Art.mat(Color("5a4232"), 0.95)
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.2, 1.2]:
			Art.box(s, Vector3(0.18, 2.8 if z < 0 else 2.3, 0.18), Vector3(x, 1.4 if z < 0 else 1.15, z), wood)
	Art.box(s, Vector3(4.4, 1.0, 1.4), Vector3(0, 0.5, 0.6), Art.mat(Color("6a503a"), 0.9))
	var awning := Art.box(s, Vector3(4.8, 0.08, 3.0), Vector3(0, 2.6, 0), Art.mat(cloth, 0.95))
	awning.rotation.x = 0.22
	Art.box(s, Vector3(1.3, 0.09, 3.02), Vector3(_rng.randf_range(-1.5, 1.5), 2.61, 0), Art.mat(cloth.darkened(0.3), 0.95)).rotation.x = 0.22   # a patch
	for k in 3:
		var c := Art.box(s, Vector3(0.7, 0.5, 0.6), Vector3(-1.3 + k * 1.3, 1.25, 0.6),
			Art.mat([Color("8a6a3a"), Art.COPPER.darkened(0.3), Color("4a6a5a")][k], 0.9))
		c.rotation.y = _rng.randf_range(-0.3, 0.3)
	if jerky:
		for k in 6:
			Art.box(s, Vector3(0.12, 0.6, 0.04), Vector3(-1.8 + k * 0.7, 2.0, 1.2), Art.mat(Color("6a2a1a"), 0.9))


func _shack(pos: Vector3, size: Vector3, rot: float) -> void:
	var s := Node3D.new()
	s.position = pos
	s.rotation.y = rot
	_scene.add_child(s)
	var plates := [Art.RUST, Color("6a5a48"), Color("7a6a50"), Art.RUST.darkened(0.2)]
	Art.box(s, size, Vector3(0, size.y * 0.5, 0), Art.mat(plates[_rng.randi() % plates.size()], 0.95, 0.2))
	for k in 3:   # patch plates
		Art.box(s, Vector3(0.05, _rng.randf_range(0.8, 1.6), _rng.randf_range(1.0, 2.0)),
			Vector3(-size.x * 0.5 * signf(pos.x) - 0.03 * signf(pos.x), _rng.randf_range(1.0, size.y - 1.0), _rng.randf_range(-2.0, 2.0)),
			Art.mat(plates[_rng.randi() % plates.size()].lightened(0.1), 0.95, 0.3))
	var roof := Art.box(s, Vector3(size.x + 0.8, 0.15, size.z + 0.6), Vector3(0, size.y + 0.3, 0), Art.mat(Color("5a4a3c"), 0.9, 0.3))
	roof.rotation.z = 0.12 * signf(pos.x)
	Art.box(s, Vector3(0.05, 2.0, 1.2), Vector3(-size.x * 0.5 * signf(pos.x) - 0.05 * signf(pos.x), 1.0, 0.5), Art.mat(Art.OIL))   # door


func _fire_barrel(pos: Vector3) -> void:
	Art.cylinder(_scene, 0.45, 1.1, pos + Vector3(0, 0.55, 0), Art.mat(Art.RUST, 0.9, 0.3), 10)
	Art.cone(_scene, 0.38, 0.9, pos + Vector3(0, 1.5, 0), Art.neon(Color(1.0, 0.55, 0.15), 4.0))
	_light(pos + Vector3(0, 1.8, 0), Color(1.0, 0.55, 0.2), 3.0, 9.0)


func _bulbs(a: Vector3, b: Vector3, n: int, color: Color) -> void:
	_cable(a, b)
	for i in n:
		var t := (i + 0.5) / float(n)
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.9 + 0.2, 0)
		Art.lumpy_sphere(_scene, 0.1, 0.12, p, Art.neon(color, 3.0))


func _cable(a: Vector3, b: Vector3) -> void:
	var mat := Art.mat(Color("1a1816"), 0.8)
	var n := 10
	for i in n:
		var t0 := i / float(n)
		var t1 := (i + 1) / float(n)
		var p0 := a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * 0.9, 0)
		var p1 := a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * 0.9, 0)
		_beam(p0, p1, 0.03, mat)


func _beam(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var d := b - a
	var m := Art.box(_scene, Vector3(r * 2.0, r * 2.0, d.length()), (a + b) * 0.5, mat)
	m.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)


func _steam(pos: Vector3, n: int, color: Color = Color(1, 1, 1, 0.55)) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if color.v > 0.5 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for i in n:
		var r := 0.8 + i * 0.45
		var puff := Art.lumpy_sphere(_scene, r, r * 0.8, pos + Vector3(_rng.randf_range(-0.6, 0.6) + i * 0.5, i * 1.3, _rng.randf_range(-0.5, 0.5)), mat)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A brass pressure gauge on a wall facing the street (side: which wall).
func _gauge(pos: Vector3, side: float, scale_by: float = 1.0) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = -side * PI / 2.0
	g.scale = Vector3.ONE * scale_by
	_scene.add_child(g)
	var face := Art.cylinder(g, 0.55, 0.12, Vector3.ZERO, Art.mat(Color("e8e2d0"), 0.6), 16)
	face.rotation.x = PI / 2.0
	var rim := Art.cylinder(g, 0.62, 0.1, Vector3(0, 0, -0.02), Art.mat(Art.BRASS, 0.3, 0.9), 16)
	rim.rotation.x = PI / 2.0
	var needle := Art.box(g, Vector3(0.05, 0.42, 0.03), Vector3(0.1, 0.12, 0.08), Art.mat(Art.RUSTBORN_RED))
	needle.rotation.z = -0.6


func _tower(pos: Vector3, color: Color) -> void:
	var m := Art.mat(color, 0.9, 0.3)
	for x: float in [-2.0, 2.0]:
		for z: float in [-2.0, 2.0]:
			Art.box(_scene, Vector3(0.3, 14, 0.3), pos + Vector3(x, 7, z), m)
	Art.cylinder(_scene, 3.4, 5.0, pos + Vector3(0, 16.5, 0), m, 12)
	Art.cone(_scene, 3.8, 1.8, pos + Vector3(0, 19.9, 0), Art.mat(color.darkened(0.3), 0.9, 0.3))


func _windpump(pos: Vector3) -> void:
	var m := Art.mat(Color("6a5a48"), 0.8, 0.4)
	Art.cylinder(_scene, 0.25, 16.0, pos + Vector3(0, 8, 0), m, 6)
	var hub := Node3D.new()
	hub.position = pos + Vector3(0, 16, 0.6)
	hub.rotation.z = 0.3
	_scene.add_child(hub)
	for k in 8:
		var blade := Art.box(hub, Vector3(0.5, 3.2, 0.05), Vector3(0, 1.8, 0), Art.mat(Art.RUST, 0.9, 0.3))
		var pivot := Node3D.new()
		hub.add_child(pivot)
		blade.reparent(pivot, false)
		pivot.rotation.z = k * TAU / 8.0


func _jerky_rack(pos: Vector3) -> void:
	var wood := Art.mat(Color("5a4232"), 0.95)
	for z: float in [-1.5, 1.5]:
		Art.box(_scene, Vector3(0.12, 2.6, 0.12), pos + Vector3(0, 1.3, z), wood)
	Art.box(_scene, Vector3(0.1, 0.1, 3.2), pos + Vector3(0, 2.5, 0), wood)
	for k in 9:
		Art.box(_scene, Vector3(0.05, 0.7, 0.14), pos + Vector3(0, 2.05, -1.3 + k * 0.33), Art.mat(Color("7a2a18").lightened(_rng.randf() * 0.15), 0.9))


## Low-poly people: legs, a coat, a head, now and then a hat or a hood.
func _crowd(center: Vector3, n: int, half_width: float, length: float, tint: Color = Color("6a5040")) -> void:
	var coats := [tint, tint.lightened(0.2), Color("4a4a40"), Color("7a5a3a"), Color("3a3a44"), Art.RUSTBORN_RED.darkened(0.3)]
	for i in n:
		var p := center + Vector3(_rng.randf_range(-half_width, half_width), 0, _rng.randf_range(-length * 0.5, length * 0.5))
		var f := Node3D.new()
		f.position = p
		f.rotation.y = _rng.randf() * TAU
		_scene.add_child(f)
		var coat: Color = coats[_rng.randi() % coats.size()]
		Art.box(f, Vector3(0.22, 0.85, 0.22), Vector3(-0.13, 0.42, 0), Art.mat(Color("2a2420")))
		Art.box(f, Vector3(0.22, 0.85, 0.22), Vector3(0.13, 0.42, 0), Art.mat(Color("2a2420")))
		Art.box(f, Vector3(0.6, 0.8, 0.36), Vector3(0, 1.25, 0), Art.mat(coat, 0.95))
		Art.lumpy_sphere(f, 0.17, 0.2, Vector3(0, 1.82, 0), Art.mat(Color("b08060"), 0.9))
		match _rng.randi() % 3:
			0:
				Art.cylinder(f, 0.32, 0.05, Vector3(0, 1.95, 0), Art.mat(Color("5a4232"), 0.9), 10)
				Art.cylinder(f, 0.17, 0.2, Vector3(0, 2.05, 0), Art.mat(Color("5a4232"), 0.9), 10)
			1:
				Art.box(f, Vector3(0.4, 0.42, 0.4), Vector3(0, 1.86, -0.03), Art.mat(coat.darkened(0.2), 0.95))   # hood
		if _rng.randf() < 0.3:   # a crate on the shoulder
			Art.box(f, Vector3(0.5, 0.35, 0.4), Vector3(0.25, 1.85, 0), Art.mat(Color("8a6a3a"), 0.9))


func _water_tower(pos: Vector3) -> void:
	var brass := Art.mat(Art.BRASS, 0.35, 0.8)
	for x: float in [-3.0, 3.0]:
		for z: float in [-3.0, 3.0]:
			Art.cylinder(_scene, 0.35, 20, pos + Vector3(x, 10, z), Art.mat(Color("3a3a34"), 0.6, 0.5), 6)
	Art.cylinder(_scene, 5.0, 8.0, pos + Vector3(0, 24, 0), Art.mat(Art.COPPER, 0.4, 0.7), 16)
	for y: float in [21.0, 24.0, 27.0]:
		Art.cylinder(_scene, 5.1, 0.3, pos + Vector3(0, y, 0), brass, 16)
	Art.cone(_scene, 5.4, 3.0, pos + Vector3(0, 29.5, 0), brass)
	_label(_scene, "GUILD WATER", pos + Vector3(0, 24, 5.15), Color("2b2420"), 96, 0.02)


func _pump_tower(pos: Vector3) -> void:
	Art.box(_scene, Vector3(7, 26, 7), pos + Vector3(0, 13, 0), Art.mat(Color("6a4434"), 0.95))
	Art.cylinder(_scene, 0.9, 10.0, pos + Vector3(0, 31, 0), Art.mat(Color("3a3a34"), 0.6, 0.5), 10)
	_steam(pos + Vector3(0, 37, 0), 5)
	var wheel := Art.cylinder(_scene, 3.0, 0.4, pos + Vector3(-3.7, 18, 0), Art.mat(Art.BRASS, 0.3, 0.85), 16)
	wheel.rotation.z = PI / 2.0


func _barrels(pos: Vector3, color: Color) -> void:
	for k in 4:
		Art.cylinder(_scene, 0.42, 1.0, pos + Vector3((k % 2) * 0.9, 0.5 + (k / 2) * 1.0, (k % 2) * 0.3), Art.mat(color, 0.6, 0.4), 10)
		Art.cylinder(_scene, 0.44, 0.08, pos + Vector3((k % 2) * 0.9, 0.75 + (k / 2) * 1.0, (k % 2) * 0.3), Art.mat(Art.BRASS, 0.35, 0.8), 10)


func _banner(pos: Vector3, color: Color, text: String) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation.y = PI / 2.0 if pos.x < 0 else -PI / 2.0
	_scene.add_child(b)
	Art.box(b, Vector3(1.8, 3.6, 0.05), Vector3.ZERO, Art.mat(color.darkened(0.25), 0.95))
	Art.box(b, Vector3(2.2, 0.12, 0.12), Vector3(0, 1.85, 0), Art.mat(Color("3a2a20")))
	_label(b, text, Vector3(0, 0, 0.04), Color("1e1814"), 64, 0.01)


func _vertical_sign(pos: Vector3, text: String, color: Color, side: float) -> void:
	var s := Node3D.new()
	s.position = pos
	s.rotation.y = -side * PI / 2.0 + side * 0.5
	_scene.add_child(s)
	Art.box(s, Vector3(1.2, 4.0, 0.2), Vector3.ZERO, Art.mat(Color("101014"), 0.4, 0.6))
	var letters := ""
	for c in text:
		letters += c + "\n"
	var l := _label(s, letters.strip_edges(), Vector3(0, 0, 0.12), color, 72, 0.012)
	l.modulate = color * 2.2


func _holo(pos: Vector3, size: Vector3, color: Color, text: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.22)
	Art.box(_scene, size, pos, mat)
	var l := _label(_scene, text, pos + Vector3(0, 0, 0.1), color * 1.8, 128, size.x / 40.0 * 0.024)
	l.outline_size = 0


func _kiosk(pos: Vector3, rot: float, color: Color) -> void:
	var k := Node3D.new()
	k.position = pos
	k.rotation.y = rot
	_scene.add_child(k)
	Art.box(k, Vector3(2.4, 1.1, 1.2), Vector3(0, 0.55, 0), Art.mat(Color("2a2c32"), 0.3, 0.8))
	Art.box(k, Vector3(2.5, 0.08, 1.3), Vector3(0, 1.12, 0), Art.neon(color, 2.5))
	Art.box(k, Vector3(0.1, 2.6, 0.1), Vector3(-1.1, 1.3, -0.5), Art.mat(Color("2a2c32"), 0.3, 0.8))
	Art.box(k, Vector3(0.1, 2.6, 0.1), Vector3(1.1, 1.3, -0.5), Art.mat(Color("2a2c32"), 0.3, 0.8))
	Art.box(k, Vector3(2.6, 0.12, 1.6), Vector3(0, 2.6, -0.2), Art.mat(Color("2a2c32"), 0.3, 0.8))
	Art.box(k, Vector3(1.6, 0.8, 0.05), Vector3(0, 1.9, -0.5), Art.neon(color, 1.2))


func _holo_figure(pos: Vector3, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.4)
	Art.box(_scene, Vector3(0.6, 1.1, 0.3), pos + Vector3(0, 1.25, 0), mat)
	Art.box(_scene, Vector3(0.5, 0.75, 0.3), pos + Vector3(0, 0.38, 0), mat)
	Art.lumpy_sphere(_scene, 0.18, 0.22, pos + Vector3(0, 2.0, 0), mat)
	Art.cylinder(_scene, 0.5, 0.06, pos + Vector3(0, 0.03, 0), Art.neon(color, 3.0), 16)
	_light(pos + Vector3(0, 1.2, 0), color, 1.5, 6.0)


func _canisters(pos: Vector3, color: Color) -> void:
	for k in 3:
		var p := pos + Vector3((k - 1) * 0.8, 0.7, (k % 2) * 0.4)
		Art.cylinder(_scene, 0.32, 1.4, p, Art.mat(Color("c8ccd0"), 0.2, 0.8), 10)
		Art.cylinder(_scene, 0.33, 0.1, p + Vector3(0, 0.3, 0), Art.neon(color, 2.0), 10)


func _crane(pos: Vector3, mat: Material) -> void:
	Art.box(_scene, Vector3(0.8, 18, 0.8), pos + Vector3(0, 9, 0), mat)
	var jib := Art.box(_scene, Vector3(12, 0.6, 0.6), pos + Vector3(-signf(pos.x) * 5.0, 18, 0), mat)
	jib.rotation.z = 0.05 * signf(pos.x)
	_beam(pos + Vector3(-signf(pos.x) * 10.0, 18, 0), pos + Vector3(-signf(pos.x) * 10.0, 9, 0), 0.04, Art.mat(Color("1a1816")))
	Art.box(_scene, Vector3(1.4, 1.0, 1.4), pos + Vector3(-signf(pos.x) * 10.0, 8.5, 0), Art.mat(Color("5a6a7a"), 0.6, 0.5))


func _valve_stack(pos: Vector3) -> void:
	for k in 5:
		var v := Art.cylinder(_scene, 0.45, 0.25, pos + Vector3((k % 3) * 0.6 - 0.6, 0.15 + (k / 3) * 0.3, (k % 2) * 0.5), Art.mat(Art.BRASS, 0.3, 0.9), 12)
		v.rotation.x = _rng.randf_range(-0.2, 0.2)
	Art.box(_scene, Vector3(1.2, 0.8, 0.9), pos + Vector3(1.6, 0.4, 0), Art.mat(Color("6a5a3a"), 0.9))


func _gate(pos: Vector3) -> void:
	var rust := Art.mat(Art.RUST, 0.9, 0.2)
	Art.box(_scene, Vector3(120, 12, 4), pos + Vector3(0, 6, -2), rust)
	Art.box(_scene, Vector3(12, 9, 0.6), pos + Vector3(0, 4.5, 0.2), Art.mat(Art.OIL))
	for x: float in [-7.5, 7.5]:
		Art.box(_scene, Vector3(3, 16, 3), pos + Vector3(x, 8, 0), rust)
		for k in 4:   # spikes on the towers
			var s := Art.cone(_scene, 0.3, 1.6, pos + Vector3(x - 1.2 + k * 0.8, 16.8, 0), Art.mat(Color("6a6a64"), 0.5, 0.6))
			s.rotation.z = _rng.randf_range(-0.2, 0.2)
	_light(pos + Vector3(0, 10, 4), Color(1.0, 0.6, 0.2), 3.0, 20.0)


## The Smelter, parked: a hulking war rig with a crucible on its back.
func _war_rig(pos: Vector3) -> void:
	var r := Node3D.new()
	r.position = pos
	r.rotation.y = 0.55
	_scene.add_child(r)
	var rust := Art.mat(Art.RUST, 0.9, 0.3)
	var dark := Art.mat(Art.OIL)
	Art.box(r, Vector3(3.4, 2.6, 4.0), Vector3(0, 2.1, -5.5), rust)                       # cab
	Art.box(r, Vector3(3.6, 0.9, 0.5), Vector3(0, 1.0, -7.7), Art.mat(Color("6a6a64"), 0.5, 0.6))   # plough
	for k in 5:
		Art.cone(r, 0.2, 1.0, Vector3(-1.4 + k * 0.7, 1.0, -8.2), Art.mat(Color("8a8a84"), 0.4, 0.7)).rotation.x = -PI / 2.0
	Art.box(r, Vector3(3.4, 1.2, 9.0), Vector3(0, 1.3, 1.0), dark)                          # bed
	Art.cylinder(r, 1.8, 2.4, Vector3(0, 3.2, 1.5), Art.mat(Color("3a2a24"), 0.9), 12)        # crucible
	Art.cylinder(r, 1.5, 0.2, Vector3(0, 4.45, 1.5), Art.neon(Color(1.0, 0.45, 0.1), 3.5), 12)
	Art.cylinder(r, 0.4, 3.0, Vector3(-1.2, 4.6, -4.8), rust, 8)                            # stack
	_steam(pos + Vector3(-1.0, 7.5, -4.0), 3, Color(0.25, 0.22, 0.2, 0.7))
	for x: float in [-1.8, 1.8]:
		for z: float in [-5.0, -1.0, 2.0, 4.6]:
			var w := Art.cylinder(r, 1.0, 0.8, Vector3(x, 0.9, z), dark, 10)
			w.rotation.z = PI / 2.0
	_label(r, "SMELTER", Vector3(1.75, 2.3, -5.0), Color("d8862a"), 64, 0.012).rotation.y = PI / 2.0
	_light(pos + Vector3(0, 6, 1.5), Color(1.0, 0.5, 0.15), 2.5, 10.0)
