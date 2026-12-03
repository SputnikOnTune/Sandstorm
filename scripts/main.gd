extends Node3D
## Prototype test ground. Builds everything in code: a walled desert arena
## with rocks, ramps and a few props, the player car, dummy Rustborn targets,
## the chase camera and the touch HUD.

const ARENA_HALF := 150.0
const CAR_SPAWN := Vector3(0, 1.2, 40)

var car: Car
var hud: Hud
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7   # Same layout every run.
	_build_environment()
	_build_ground()
	_build_arena_walls()
	_build_rocks()
	_ramp(Vector3(0, 0, -10), 0.0)
	_ramp(Vector3(45, 0, -80), 30.0)
	_ramp(Vector3(-60, 0, 10), -90.0)
	_build_props()
	_spawn_car()
	_spawn_targets()
	_build_hud()


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("a8916e")
	sky_material.sky_horizon_color = Art.SKY
	sky_material.ground_horizon_color = Art.SKY
	sky_material.ground_bottom_color = Art.SAND.darkened(0.3)
	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true                 # Desert dust haze.
	env.fog_light_color = Art.SKY
	env.fog_density = 0.006
	env.glow_enabled = true                # Lets the neon accents bloom.
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(ARENA_HALF * 2.6, 2.0, ARENA_HALF * 2.6)
	shape.shape = box_shape
	shape.position = Vector3(0, -1, 0)
	ground.add_child(shape)
	var plane := PlaneMesh.new()
	plane.size = Vector2(ARENA_HALF * 2.6, ARENA_HALF * 2.6)
	plane.material = Art.mat(Art.SAND, 1.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	ground.add_child(mesh)
	add_child(ground)


func _build_arena_walls() -> void:
	var cliff := Art.mat(Art.RUST.lerp(Art.SAND, 0.35), 1.0)
	var length := ARENA_HALF * 2.0 + 8.0
	var walls := [
		[Vector3(0, 4, -ARENA_HALF), Vector3(length, 8, 4)],
		[Vector3(0, 4, ARENA_HALF), Vector3(length, 8, 4)],
		[Vector3(-ARENA_HALF, 4, 0), Vector3(4, 8, length)],
		[Vector3(ARENA_HALF, 4, 0), Vector3(4, 8, length)],
	]
	for wall: Array in walls:
		var pos: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		Art.box(body, size, Vector3.ZERO, cliff)
		add_child(body)


func _build_rocks() -> void:
	var materials := [Art.mat(Art.RUST, 1.0), Art.mat(Art.OIL.lightened(0.15), 1.0), Art.mat(Art.SAND.darkened(0.25), 1.0)]
	var placed := 0
	while placed < 40:
		var pos := Vector3(_rng.randf_range(-ARENA_HALF + 10, ARENA_HALF - 10), 0, _rng.randf_range(-ARENA_HALF + 10, ARENA_HALF - 10))
		if pos.distance_to(Vector3(CAR_SPAWN.x, 0, CAR_SPAWN.z)) < 20.0 or absf(pos.x) < 8.0:
			continue   # Keep the spawn and the first straight clear.
		var radius := _rng.randf_range(1.5, 4.5)
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = radius * 0.85
		shape.shape = sphere
		body.add_child(shape)
		var material: Material = materials[placed % materials.size()]
		var rock := Art.lumpy_sphere(body, radius, radius * 1.4, Vector3.ZERO, material)
		rock.rotation.y = _rng.randf() * TAU
		add_child(body)
		placed += 1


## A tilted slab; drive at it along its yaw direction to jump.
func _ramp(pos: Vector3, yaw_deg: float) -> void:
	var size := Vector3(7, 1, 12)
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 0.6, 0)
	body.rotation_degrees = Vector3(14, yaw_deg, 0)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	Art.box(body, size, Vector3.ZERO, Art.mat(Art.RUST.darkened(0.1), 0.7, 0.5))
	Art.box(body, Vector3(size.x + 0.1, 0.05, 0.3), Vector3(0, 0.5, -5.8), Art.mat(Art.BRASS, 0.4, 0.8))
	add_child(body)


## A few set-dressing pieces: a Brass Covenant water tower and a dead
## Neon Remnant sign (the only neon in the scene, kept small).
func _build_props() -> void:
	var brass := Art.mat(Art.BRASS, 0.4, 0.8)
	var copper := Art.mat(Art.COPPER, 0.5, 0.7)
	var dark := Art.mat(Art.OIL, 0.9)

	var tower := StaticBody3D.new()
	tower.position = Vector3(30, 0, 20)
	var tower_shape := CollisionShape3D.new()
	var tower_box := BoxShape3D.new()
	tower_box.size = Vector3(5, 12, 5)
	tower_shape.shape = tower_box
	tower_shape.position = Vector3(0, 6, 0)
	tower.add_child(tower_shape)
	for x: float in [-2.0, 2.0]:
		for z: float in [-2.0, 2.0]:
			Art.box(tower, Vector3(0.4, 8, 0.4), Vector3(x, 4, z), dark)
	Art.cylinder(tower, 3.0, 4.0, Vector3(0, 10, 0), copper, 10)
	Art.cylinder(tower, 3.1, 0.3, Vector3(0, 9, 0), brass, 10)
	Art.cylinder(tower, 3.1, 0.3, Vector3(0, 11, 0), brass, 10)
	add_child(tower)

	var sign_post := StaticBody3D.new()
	sign_post.position = Vector3(-25, 0, -30)
	var post_shape := CollisionShape3D.new()
	var post_box := BoxShape3D.new()
	post_box.size = Vector3(1, 7, 1)
	post_shape.shape = post_box
	post_shape.position = Vector3(0, 3.5, 0)
	sign_post.add_child(post_shape)
	Art.box(sign_post, Vector3(0.8, 7, 0.8), Vector3(0, 3.5, 0), dark)
	Art.box(sign_post, Vector3(5, 1.6, 0.3), Vector3(1.5, 6.5, 0), Art.neon(Art.NEON_MAGENTA, 3.0))
	var glow := OmniLight3D.new()
	glow.light_color = Art.NEON_MAGENTA
	glow.omni_range = 8.0
	glow.light_energy = 1.5
	glow.position = Vector3(1.5, 6.5, 1.0)
	sign_post.add_child(glow)
	add_child(sign_post)


func _spawn_car() -> void:
	car = Car.new()
	car.name = "PlayerCar"
	car.position = CAR_SPAWN
	add_child(car)

	var camera := ChaseCamera.new()
	camera.car = car
	add_child(camera)
	camera.current = true
	camera.snap()


func _spawn_targets() -> void:
	# Raider bikes driving loops: [center, radius, speed]
	var bikes := [
		[Vector3(0, 0, -35), 12.0, 0.5],
		[Vector3(35, 0, -60), 18.0, -0.4],
		[Vector3(-40, 0, -55), 10.0, 0.7],
		[Vector3(0, 0, -105), 25.0, 0.3],
		[Vector3(60, 0, 0), 14.0, -0.5],
		[Vector3(-70, 0, -110), 16.0, 0.45],
	]
	for b: Array in bikes:
		var bike := TargetDummy.new()
		bike.kind = "bike"
		bike.max_health = 30.0
		bike.scrap_value = 5
		bike.loop_radius = b[1]
		bike.loop_speed = b[2]
		var center: Vector3 = b[0]
		bike.position = center + Vector3(0, 0.9, 0)
		_add_target(bike)

	for i in 8:
		var barrels := TargetDummy.new()
		barrels.kind = "barrels"
		barrels.max_health = 20.0
		barrels.scrap_value = 2
		barrels.position = Vector3(_rng.randf_range(-100, 100), 0.6, _rng.randf_range(-120, 10))
		_add_target(barrels)


func _add_target(target: TargetDummy) -> void:
	add_child(target)
	target.destroyed.connect(_on_target_destroyed)


func _on_target_destroyed(target: TargetDummy) -> void:
	if hud != null:
		hud.scrap += target.scrap_value


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.car = car
	hud.weapons = car.weapons
	layer.add_child(hud)
