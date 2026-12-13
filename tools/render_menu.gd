extends Node3D
## Renders the title picture behind the main menu (art/menu/title.jpg): the
## Boilerback on the old road at dusk, a sandstorm wall rolling in from the
## west, mesas on the horizon, a rust town's neon in the distance. Built from
## the game's own pieces (CarVisuals, the mission sky and Horizon). From the
## repo root:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 1920x1080 \
##       res://tools/render_menu.tscn
## (A scene, not a -s script: the car needs the game's autoloads.)
## The menu's buttons sit in the middle: keep the interest at the sides.

const W := 1920
const H := 1080
const OUT := "res://art/menu/title.jpg"

var _scene: Node3D
var _frame := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	get_window().size = Vector2i(W, H)
	_rng.seed = 21
	_scene = self
	_build()


func _process(_d: float) -> void:
	_frame += 1
	if _frame != 40:   # let the horizon build, particles and glow settle
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/menu"))
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT), 0.9)
	print("saved ", OUT)
	get_tree().quit(0)


func _build() -> void:
	var env := World.add_environment(_scene)
	World.set_sky_colors(env.sky.sky_material, Color("3c3250"), Color("e0905c"), Color("3a2a22"))
	env.fog_light_color = Color("b77a58")
	env.fog_density = 0.0045
	env.ambient_light_energy = 0.6
	env.glow_intensity = 1.0
	env.glow_bloom = 0.1
	var sun: DirectionalLight3D
	for c in _scene.get_children():
		if c is DirectionalLight3D:
			sun = c
	sun.rotation_degrees = Vector3(-9, 200, 0)   # low, ahead of the camera, right
	sun.light_color = Color(1.0, 0.62, 0.36)
	sun.light_energy = 1.4
	sun.directional_shadow_max_distance = 120.0
	World.add_horizon(_scene, env, "mesas")

	# Sand, and dunes rolling away on both sides of the road.
	var ground := PlaneMesh.new()
	ground.size = Vector2(3000, 3000)
	ground.material = Art.mat(Color("9a6a46"), 1.0)
	var g := MeshInstance3D.new()
	g.mesh = ground
	_scene.add_child(g)
	var dune := Art.mat(Color("a8744c"), 1.0)
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -_rng.randf_range(5.0, 260.0)
		var x := side * _rng.randf_range(9.0, 60.0) + z * 0.1
		var r := _rng.randf_range(5.0, 16.0)
		var d := Art.lumpy_sphere(_scene, r, r * 0.5, Vector3(x, -r * 0.08, z), dune)
		d.scale = Vector3(1.6, 0.35, 1.0)

	# The old road, cracked, towards the vanishing point left of centre.
	var asphalt := Art.mat(Color("3a302c"), 0.95)
	var paint := Art.mat(Color("c9a24a"), 0.8)
	var road := Node3D.new()
	road.rotation.y = 0.1
	_scene.add_child(road)
	Art.box(road, Vector3(8.0, 0.06, 700.0), Vector3(0, 0.03, -330.0), asphalt)
	for k in 70:
		Art.box(road, Vector3(0.22, 0.07, 2.6), Vector3(0, 0.04, 12.0 - k * 9.0), paint)

	# The Boilerback, right third, coming at us with its lamps lit.
	var car := CarVisuals.new()
	_scene.add_child(car)
	car.position = Vector3(1.9, 1.0, 0.6)
	car.rotation_degrees.y = 145.0
	car.set_upgrade_look({"armour": 2, "engine": 3, "gun": 2, "spikes": 2, "cargo": 1}, "steam")
	car.set_crates(4)
	var neon := OmniLight3D.new()
	neon.light_color = Art.NEON_CYAN
	neon.light_energy = 1.2
	neon.omni_range = 4.0
	neon.position = Vector3(1.9, 0.3, 0.6)
	_scene.add_child(neon)

	# The storm wall on the left: a dark rolling front, lit orange at its crest.
	var storm := Art.mat(Color("4a2c1e"), 1.0)
	var crest := Art.mat(Color("7a4a30"), 1.0)
	for i in 90:
		var t := float(i) / 89.0
		var x := lerpf(-700.0, -110.0, t) + _rng.randf_range(-30, 30)
		var z := lerpf(-330.0, -620.0, t) + _rng.randf_range(-40, 40)
		var r := _rng.randf_range(40.0, 95.0)
		var y := _rng.randf_range(0.0, 230.0) * (1.0 - t * 0.75)
		Art.lumpy_sphere(_scene, r, r * 1.3, Vector3(x, y, z), crest if y > 150.0 else storm)

	# A rust town far down the road on the right: stacks, a water tower, neon.
	var rust := Art.mat(Color("4a3026"), 0.9, 0.3)
	var town := Vector3(70.0, 0.0, -330.0)
	for i in 9:
		var p := town + Vector3(_rng.randf_range(-40, 40), 0, _rng.randf_range(-25, 25))
		var h := _rng.randf_range(10.0, 34.0)
		Art.box(_scene, Vector3(_rng.randf_range(6, 14), h, _rng.randf_range(6, 12)), p + Vector3(0, h * 0.5, 0), rust)
	for i in 3:
		var p := town + Vector3(-30.0 + i * 11.0, 0, -20)
		Art.cylinder(_scene, 1.6, 46.0, p + Vector3(0, 23, 0), rust, 8)
	Art.box(_scene, Vector3(16, 3.0, 0.6), town + Vector3(-6, 30, 30), Art.neon(Art.NEON_MAGENTA, 3.5))
	Art.box(_scene, Vector3(0.8, 10.0, 0.6), town + Vector3(22, 22, 32), Art.neon(Art.NEON_CYAN, 3.0))
	for i in 12:
		var p := town + Vector3(_rng.randf_range(-40, 40), _rng.randf_range(4, 24), 34)
		Art.box(_scene, Vector3(1.2, 1.2, 0.3), p, Art.neon(Color("ffb060"), 2.5))

	# Roadside wreckage and a leaning sign.
	var wreck := Art.mat(Color("5a3424"), 0.8, 0.4)
	var a := Art.box(_scene, Vector3(2.2, 1.2, 4.0), Vector3(-9.0, 0.5, -16.0), wreck)
	a.rotation = Vector3(0.1, 0.7, 0.35)
	var b := Art.box(_scene, Vector3(1.6, 0.9, 2.6), Vector3(10.5, 0.4, -34.0), wreck)
	b.rotation = Vector3(0.0, -0.4, -0.25)
	var post := Art.cylinder(_scene, 0.12, 4.2, Vector3(-11.2, 2.0, -4.0), rust, 6)
	post.rotation.z = 0.12
	var plate := Art.box(_scene, Vector3(2.2, 0.8, 0.1), Vector3(-11.0, 3.8, -4.0), Art.mat(Art.BRASS.darkened(0.3), 0.6, 0.6))
	plate.rotation = Vector3(0.0, 0.3, 0.12)
	var words := Label3D.new()
	words.text = "CINDER CROSS  12"
	words.font_size = 64
	words.pixel_size = 0.0028
	words.modulate = Color("2a1c14")
	words.outline_size = 0
	words.position = Vector3(0, 0, 0.06)
	plate.add_child(words)

	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	_scene.add_child(cam)
	cam.look_at_from_position(Vector3(-3.6, 1.6, 9.5), Vector3(-3.7, 3.0, -20.0))
	cam.current = true
