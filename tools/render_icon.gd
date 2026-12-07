extends SceneTree
## Renders the fully upgraded Boilerback head-on, on a transparent background,
## for the app icon (see tools/make_icon.py, which adds the backdrop):
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 1024x1024 \
##       -s tools/render_icon.gd -- <out.png>
## Uses the game's own car model (CarVisuals), so the icon matches the car.

const SIZE := 1024

var _f := 0
var _out := ""
var _car: Node3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "user://boilerback_front.png"
	root.size = Vector2i(SIZE, SIZE)
	root.transparent_bg = true

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	# A dusk sky the metal can reflect (not drawn: the background stays clear).
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2a3550")
	sky_mat.sky_horizon_color = Color("e08a4a")
	sky_mat.ground_bottom_color = Color("3a2a20")
	sky_mat.ground_horizon_color = Color("c9a66b")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)

	# Low desert sun from front-left, a cool neon rim from behind-right.
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd29a")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	root.add_child(sun)
	sun.look_at_from_position(Vector3(-4, 4, -6), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("6fe8ff")
	rim.light_energy = 1.6
	root.add_child(rim)
	rim.look_at_from_position(Vector3(5, 3, 4), Vector3.ZERO)
	var fill := OmniLight3D.new()
	fill.light_color = Color("ff8a4a")
	fill.light_energy = 0.5
	fill.omni_range = 8.0
	fill.position = Vector3(0, -0.4, -3.6)
	root.add_child(fill)

	var car: Node3D = load("res://scripts/car_visuals.gd").new()
	root.add_child(car)
	_car = car
	car.rotation.y = deg_to_rad(-10.0)   # mostly head-on, a touch of side for depth

	# Low, slightly wide camera: the plough and spikes come at you.
	var cam := Camera3D.new()
	cam.fov = 34.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.6, -8.6), Vector3(0, 0.3, 0.2))
	cam.current = true


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:   # the model builds itself in _ready, once in the tree
		var levels := {"armour": 6, "engine": 6, "gun": 6, "steam": 6, "racks": 0, "spikes": 3, "boiler": 3}
		var trophies: Array[String] = ["old_mother"]
		_car.set_upgrade_look(levels, "steam", trophies, "boilerback")
	if _f < 10:
		return false
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("saved ", _out, " ", img.get_size())
	return true
