class_name World
extends RefCounted
## Shared scene setup: desert sky, dust fog, sun.


## Returns the Environment, so a mission can change the fog (e.g. a sandstorm).
static func add_environment(parent: Node) -> Environment:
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
	parent.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	parent.add_child(sun)
	return env


static func add_ground(parent: Node, center: Vector3, extent: float) -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position = Vector3(center.x, 0, center.z)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(extent, 2.0, extent)
	shape.shape = box_shape
	shape.position = Vector3(0, -1, 0)
	ground.add_child(shape)
	var plane := PlaneMesh.new()
	plane.size = Vector2(extent, extent)
	plane.material = Art.mat(Art.SAND, 1.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	ground.add_child(mesh)
	parent.add_child(ground)
