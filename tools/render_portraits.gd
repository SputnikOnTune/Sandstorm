extends SceneTree
## Renders the trader portraits for the town screens (art/portraits/<town>.jpg):
## low-poly busts built from the game's own primitives (Art), lit like their
## towns, in front of their market (art/markets, darkened). From the repo root:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 640x480 \
##       -s tools/render_portraits.gd -- [town_id ...]
## No ids: every town. Lore: docs/lore.md; style: docs/art-style.md ("Trader portraits").

const W := 640
const H := 480
const OUT_DIR := "res://art/portraits"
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
	if _frame < 10:
		return false
	var id: String = _queue.pop_front()
	var path := ProjectSettings.globalize_path("%s/%s.jpg" % [OUT_DIR, id])
	root.get_viewport().get_texture().get_image().save_jpg(path, 0.9)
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
	_rng.seed = 3
	call("_build_" + String(_queue[0]))


# --- The traders -----------------------------------------------------------------

## Ma Tallow, Cinder Cross: an old jerky trader, grey bun, apron, a string of
## jerky over her shoulder and the ledger she never shows anyone. Fire light.
func _build_cinder_cross() -> void:
	_stage("cinder_cross", Color("ffc890"), Color("ff9a4a"), 0.35)
	var skin := Color("a8704a")
	var b := _bust(Color("8a4a2a"), skin, 1.0)
	Art.box(b, Vector3(0.8, 0.8, 0.06), Vector3(0, 0.4, 0.37), Art.mat(Color("8a7458"), 0.95))   # apron
	for k in 7:   # jerky string over the left shoulder
		var t := k / 6.0
		Art.box(b, Vector3(0.07, 0.24, 0.04), Vector3(-0.72 + t * 0.5, 0.95 - sin(t * PI) * 0.12, 0.25 + t * 0.12), Art.mat(Color("6a2414"), 0.9)).rotation.z = 0.3
	var h := _head(b, skin, {"smile": true, "wrinkles": true, "brows": Color("9a948a")})
	var grey := Art.mat(Color("8e8c8c"), 0.95)
	Art.box(h, Vector3(0.52, 0.16, 0.52), Vector3(0, 0.3, -0.02), grey)                     # hair
	Art.box(h, Vector3(0.08, 0.36, 0.4), Vector3(-0.26, 0.1, -0.06), grey)
	Art.box(h, Vector3(0.08, 0.36, 0.4), Vector3(0.26, 0.1, -0.06), grey)
	Art.lumpy_sphere(h, 0.17, 0.17, Vector3(0, 0.36, -0.26), grey)                          # the bun
	Art.cylinder(h, 0.04, 0.02, Vector3(0.29, -0.06, 0.02), Art.mat(Art.BRASS, 0.3, 0.9), 8).rotation.z = PI / 2.0   # earring
	# The ledger, held close.
	var ledger := Art.box(b, Vector3(0.42, 0.55, 0.08), Vector3(0.42, 0.55, 0.45), Art.mat(Color("4a2a1a"), 0.8))
	ledger.rotation = Vector3(-0.3, -0.3, 0.15)
	_camera()


## Clerk Ordway, Sump City: a guild quartermaster who weighs everything twice.
## High-collared coat with brass buttons, a brass monocle, neatly parted hair.
func _build_sump_city() -> void:
	_stage("sump_city", Color("fff0c8"), Color("e8c060"), 0.45)
	var skin := Color("d0a888")
	var b := _bust(Color("3e4a34"), skin, 0.85)
	var brass := Art.mat(Art.BRASS, 0.3, 0.9)
	Art.box(b, Vector3(0.62, 0.32, 0.5), Vector3(0, 1.08, 0.02), Art.mat(Color("34402c"), 0.9))   # high collar
	for k in 4:
		Art.cylinder(b, 0.04, 0.03, Vector3(0.12, 0.85 - k * 0.2, 0.37), brass, 8).rotation.x = PI / 2.0
	Art.box(b, Vector3(0.06, 0.9, 0.02), Vector3(0.0, 0.5, 0.37), Art.mat(Color("2a3424"), 0.9))
	_badge(b, Vector3(-0.35, 0.8, 0.37), brass)
	var h := _head(b, skin, {"thin": true, "brows": Color("2a2420")})
	var hair := Art.mat(Color("2a2420"), 0.6)
	Art.box(h, Vector3(0.5, 0.1, 0.5), Vector3(0, 0.3, -0.02), hair)
	Art.box(h, Vector3(0.3, 0.06, 0.1), Vector3(-0.1, 0.33, 0.2), hair)                       # the parting
	Art.box(h, Vector3(0.07, 0.24, 0.42), Vector3(-0.24, 0.16, -0.04), hair)
	Art.box(h, Vector3(0.07, 0.24, 0.42), Vector3(0.24, 0.16, -0.04), hair)
	# The monocle over his right eye, on a chain.
	var ring := Art.cylinder(h, 0.085, 0.03, Vector3(0.11, 0.06, 0.27), brass, 14)
	ring.rotation.x = PI / 2.0
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.9, 1.0, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.6
	glass.roughness = 0.05
	Art.cylinder(h, 0.075, 0.01, Vector3(0.11, 0.06, 0.285), glass, 14).rotation.x = PI / 2.0
	for k in 6:
		Art.box(h, Vector3(0.015, 0.06, 0.015), Vector3(0.18 + k * 0.02, -0.02 - k * 0.07, 0.24 - k * 0.02), brass)
	_steam_wisp(Vector3(-0.9, 1.9, -0.6))
	_camera()


## Vex-9, Static Mile: a smiling chip broker with a glowing jaw implant,
## dyed spiky hair and a dark chrome jacket trimmed in neon.
func _build_static_mile() -> void:
	_stage("static_mile", Color("9080d0"), Art.NEON_MAGENTA, 0.25, 2.2)
	var skin := Color("c89a80")
	var b := _bust(Color("1e1e26"), skin, 0.9, 0.3, 0.8)
	Art.box(b, Vector3(0.04, 0.95, 0.04), Vector3(-0.16, 0.5, 0.37), Art.neon(Art.NEON_MAGENTA, 3.0))   # jacket trim
	Art.box(b, Vector3(0.04, 0.95, 0.04), Vector3(0.16, 0.5, 0.37), Art.neon(Art.NEON_MAGENTA, 3.0))
	Art.box(b, Vector3(0.5, 0.25, 0.45), Vector3(0, 1.06, 0.0), Art.mat(Color("16161c"), 0.3, 0.8))
	var h := _head(b, skin, {"smile": true, "wide_smile": true, "brows": Color("e8e8f0")})
	var jaw := Art.neon(Art.NEON_CYAN, 3.5)
	Art.box(h, Vector3(0.05, 0.05, 0.3), Vector3(-0.245, -0.17, 0.08), jaw)                  # the jaw implant
	Art.box(h, Vector3(0.3, 0.05, 0.05), Vector3(-0.1, -0.29, 0.24), jaw)
	Art.box(h, Vector3(0.05, 0.12, 0.05), Vector3(-0.245, -0.08, 0.2), jaw)
	var hair := Art.mat(Color("b8bccc"), 0.5)
	Art.box(h, Vector3(0.5, 0.1, 0.5), Vector3(0, 0.3, -0.02), hair)
	for k in 7:
		var spike := Art.cone(h, 0.07, 0.3, Vector3(-0.2 + k * 0.066, 0.42, _rng.randf_range(-0.15, 0.1)), hair)
		spike.rotation = Vector3(_rng.randf_range(-0.5, 0.2), 0, _rng.randf_range(-0.4, 0.4))
	Art.cone(h, 0.07, 0.3, Vector3(0.0, 0.42, 0.14), Art.neon(Art.NEON_MAGENTA, 2.0)).rotation.x = 0.4   # one dyed spike
	_light(Vector3(-0.6, 1.2, 0.9), Art.NEON_CYAN, 1.2, 2.0)
	_camera()


## Warden Pell, Holdfast Dam: a broad sluice warden in an oilskin coat and a
## brimmed hat, grey beard, the great sluice key over the shoulder.
func _build_holdfast_dam() -> void:
	_stage("holdfast_dam", Color("e8f0ff"), Color("ffd8a0"), 0.45)
	var skin := Color("b88a6a")
	var b := _bust(Color("6a6236"), skin, 1.15, 0.15, 0.1)
	Art.box(b, Vector3(0.56, 0.26, 0.5), Vector3(0, 1.04, 0.0), Art.mat(Color("5a5230"), 0.25, 0.1))   # turned-up oilskin collar
	var h := _head(b, skin, {"brows": Color("8a8478")})
	var grey := Art.mat(Color("9a948a"), 0.95)
	Art.box(h, Vector3(0.46, 0.26, 0.2), Vector3(0, -0.2, 0.2), grey)                       # the beard
	Art.box(h, Vector3(0.3, 0.12, 0.16), Vector3(0, -0.36, 0.22), grey)
	Art.box(h, Vector3(0.2, 0.05, 0.05), Vector3(0, -0.1, 0.3), grey)                        # moustache
	var hat := Art.mat(Color("4e482a"), 0.3, 0.1)
	Art.cylinder(h, 0.48, 0.04, Vector3(0, 0.3, 0.02), hat, 14)                              # brim
	Art.cylinder(h, 0.27, 0.16, Vector3(0, 0.4, -0.02), hat, 12)
	Art.cylinder(h, 0.275, 0.04, Vector3(0, 0.34, -0.02), Art.mat(Art.BRASS, 0.3, 0.9), 12)   # brass band
	# The sluice key: a long iron shaft with a T-handle, over the right shoulder.
	var key := Node3D.new()
	key.position = Vector3(0.55, 1.05, 0.0)
	key.rotation = Vector3(0.25, 0, -0.55)
	b.add_child(key)
	Art.cylinder(key, 0.05, 1.8, Vector3(0, 0.5, 0), Art.mat(Color("3a3a36"), 0.5, 0.7), 8)
	Art.cylinder(key, 0.06, 0.8, Vector3(0, 1.4, 0), Art.mat(Art.BRASS, 0.3, 0.9), 8).rotation.z = PI / 2.0
	_camera()


## Gristle, Rustcradle: the clan mechanic. Shaved head, soot, welding goggles
## pushed up, mutton chops, a scorched leather vest and a big spanner.
func _build_rustcradle() -> void:
	_stage("rustcradle", Color("ffb880"), Color("ff7a2a"), 0.3, 1.8)
	var skin := Color("9a6448")
	var b := _bust(Color("6a3a22"), skin, 1.1, 0.25, 0.1)
	Art.box(b, Vector3(0.34, 0.6, 0.05), Vector3(0, 0.6, 0.36), Art.mat(Color("3a3632"), 0.9))   # shirt under the vest
	for k in 5:   # burns and patches
		Art.box(b, Vector3(_rng.randf_range(0.1, 0.2), _rng.randf_range(0.08, 0.16), 0.02), Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.2, 0.9), 0.38), Art.mat(Color("2a1a14"), 0.95))
	var h := _head(b, skin, {"grin": true, "brows": Color("3a2418")})
	var soot := Art.mat(Color("3a2a22"), 0.95)
	Art.box(h, Vector3(0.5, 0.06, 0.5), Vector3(0, 0.3, -0.02), Art.mat(skin.darkened(0.1), 0.6))  # shaved head
	Art.box(h, Vector3(0.08, 0.04, 0.012), Vector3(-0.15, -0.05, 0.258), soot)                 # soot smudges
	Art.box(h, Vector3(0.05, 0.06, 0.012), Vector3(0.17, 0.19, 0.258), soot)
	var hair := Art.mat(Color("4a2a1a"), 0.95)
	Art.box(h, Vector3(0.08, 0.26, 0.16), Vector3(-0.25, -0.1, 0.12), hair)                  # mutton chops
	Art.box(h, Vector3(0.08, 0.26, 0.16), Vector3(0.25, -0.1, 0.12), hair)
	# Welding goggles pushed up on the forehead.
	var brass := Art.mat(Art.BRASS, 0.3, 0.9)
	Art.box(h, Vector3(0.54, 0.05, 0.5), Vector3(0, 0.24, -0.02), Art.mat(Color("2a2420"), 0.8))
	for x: float in [-0.1, 0.1]:
		var g := Art.cylinder(h, 0.075, 0.08, Vector3(x, 0.24, 0.27), brass, 12)
		g.rotation.x = PI / 2.0
		Art.cylinder(h, 0.06, 0.01, Vector3(x, 0.24, 0.315), Art.mat(Color("1a3a2a"), 0.1, 0.5), 12).rotation.x = PI / 2.0
	# The spanner over the left shoulder.
	var sp := Node3D.new()
	sp.position = Vector3(-0.55, 1.05, 0.1)
	sp.rotation = Vector3(0.2, 0, 0.6)
	b.add_child(sp)
	Art.box(sp, Vector3(0.1, 1.2, 0.05), Vector3(0, 0.4, 0), Art.mat(Color("8a8a84"), 0.4, 0.8))
	Art.box(sp, Vector3(0.3, 0.12, 0.05), Vector3(0, 1.0, 0), Art.mat(Color("8a8a84"), 0.4, 0.8))
	Art.box(sp, Vector3(0.08, 0.16, 0.05), Vector3(-0.11, 1.12, 0), Art.mat(Color("8a8a84"), 0.4, 0.8))
	Art.box(sp, Vector3(0.08, 0.16, 0.05), Vector3(0.11, 1.12, 0), Art.mat(Color("8a8a84"), 0.4, 0.8))
	_camera()


## Liaison Oriel, Lumen Vault: the board's liaison never comes in person. A
## cyan hologram of a sleek executive, scan lines, a flicker, an emitter ring.
func _build_lumen_vault() -> void:
	_stage("lumen_vault", Color("9ab0d0"), Art.NEON_CYAN, 0.25, 0.8)
	var holo := StandardMaterial3D.new()
	holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.albedo_color = Color(0.3, 0.95, 1.0, 0.42)
	holo.cull_mode = BaseMaterial3D.CULL_BACK
	var bright := Art.neon(Art.NEON_CYAN, 2.5)
	var b := Node3D.new()
	_scene.add_child(b)
	Art.box(b, Vector3(1.0, 0.95, 0.6), Vector3(0, 0.45, 0), holo)                           # suit
	for side: float in [-1.0, 1.0]:
		Art.box(b, Vector3(0.45, 0.28, 0.58), Vector3(side * 0.42, 0.86, 0), holo).rotation.z = -side * 0.35
	Art.cylinder(b, 0.12, 0.32, Vector3(0, 1.08, 0), holo, 8)                                # neck
	Art.box(b, Vector3(0.3, 0.6, 0.02), Vector3(-0.14, 0.62, 0.31), bright).rotation.z = 0.35   # lapels
	Art.box(b, Vector3(0.3, 0.6, 0.02), Vector3(0.14, 0.62, 0.31), bright).rotation.z = -0.35
	var h := _head(b, Color(0.3, 0.95, 1.0), {"holo": holo, "brows": Color(0.6, 1.0, 1.0)})
	Art.box(h, Vector3(0.52, 0.14, 0.52), Vector3(0, 0.3, -0.02), holo)                     # a sleek bob
	Art.box(h, Vector3(0.07, 0.42, 0.46), Vector3(-0.26, 0.06, -0.03), holo)
	Art.box(h, Vector3(0.07, 0.42, 0.46), Vector3(0.26, 0.06, -0.03), holo)
	var scan := Art.neon(Art.NEON_CYAN, 0.5)
	for k in 8:   # scan lines across the suit and the face
		Art.box(b, Vector3(1.02, 0.012, 0.62), Vector3(0, 0.05 + k * 0.12, 0), scan)
	for k in 5:
		Art.box(h, Vector3(0.5, 0.01, 0.52), Vector3(0, -0.24 + k * 0.12, 0), scan)
	Art.box(b, Vector3(0.9, 0.03, 0.02), Vector3(0.1, 0.7, 0.31), bright)   # a flicker, slipped sideways
	Art.cylinder(_scene, 0.7, 0.04, Vector3(0, -0.05, 0), bright, 24)                        # the emitter ring
	_light(Vector3(0, 0.8, 0.8), Art.NEON_CYAN, 1.5, 3.0)
	_camera()


# --- Building blocks --------------------------------------------------------------

## The scene: the town's market far behind (darkened), a key light, a coloured rim.
func _stage(town: String, key_color: Color, rim_color: Color, ambient: float, rim_energy: float = 1.5) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = key_color.lerp(Color.WHITE, 0.5)
	env.ambient_light_energy = ambient * 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	_scene.add_child(we)
	var tex: Texture2D = load("res://art/markets/%s.jpg" % town)
	if tex != null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = tex
		mat.albedo_color = Color(0.42, 0.42, 0.42)
		var quad := QuadMesh.new()
		quad.size = Vector2(9.6, 5.4)
		quad.material = mat
		var back := MeshInstance3D.new()
		back.mesh = quad
		back.position = Vector3(-0.4, 1.4, -4.0)
		_scene.add_child(back)
	var key := DirectionalLight3D.new()
	key.light_color = key_color
	key.light_energy = 1.0
	_scene.add_child(key)
	key.look_at_from_position(Vector3(-1.2, 2.2, 3.5), Vector3(0, 1.2, 0))
	var rim := DirectionalLight3D.new()
	rim.light_color = rim_color
	rim.light_energy = rim_energy
	_scene.add_child(rim)
	rim.look_at_from_position(Vector3(2.5, 2.0, -2.5), Vector3(0, 1.2, 0))


func _camera() -> void:
	var cam := Camera3D.new()
	cam.fov = 30.0
	_scene.add_child(cam)
	cam.look_at_from_position(Vector3(0.45, 1.62, 2.9), Vector3(0.05, 1.42, 0))
	cam.current = true


func _light(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	_scene.add_child(l)


## Shoulders and chest in a coat; `width` scales the build. Returns the bust root.
func _bust(coat: Color, skin: Color, width: float, roughness: float = 0.9, metallic: float = 0.0) -> Node3D:
	var b := Node3D.new()
	_scene.add_child(b)
	var m := Art.mat(coat, roughness, metallic)
	Art.box(b, Vector3(1.0 * width, 0.95, 0.7), Vector3(0, 0.45, 0), m)                   # chest
	for side: float in [-1.0, 1.0]:                                                          # sloped shoulders
		var sh := Art.box(b, Vector3(0.45 * width, 0.3, 0.68), Vector3(side * 0.42 * width, 0.86, 0), m)
		sh.rotation.z = -side * 0.35
		Art.box(b, Vector3(0.32, 0.9, 0.6), Vector3(side * (0.5 * width + 0.12), 0.4, 0), Art.mat(coat.darkened(0.12), roughness, metallic))   # upper arms
	Art.cylinder(b, 0.13, 0.3, Vector3(0, 1.08, 0), Art.mat(skin, 0.9), 8)                  # neck
	return b


## A chunky low-poly head on the bust, facing the camera (+Z). Options:
## smile / wide_smile / grin / thin / wrinkles / brows (Color) / holo (a material for all of it).
func _head(bust: Node3D, skin: Color, o: Dictionary) -> Node3D:
	var h := Node3D.new()
	h.position = Vector3(0, 1.42, 0.02)
	h.rotation.y = 0.12
	bust.add_child(h)
	var holo: Material = o.get("holo", null)
	var face: Material = holo if holo else Art.mat(skin, 0.85)
	var w := 0.44 if o.get("thin", false) else 0.48
	Art.box(h, Vector3(w, 0.5, 0.5), Vector3(0, 0.05, 0), face)                              # skull
	Art.box(h, Vector3(w - 0.1, 0.16, 0.42), Vector3(0, -0.24, 0.02), face)                  # jaw
	Art.box(h, Vector3(0.07, 0.15, 0.2), Vector3(0, 0.0, 0.27), face).rotation.x = -0.15     # nose
	for side: float in [-1.0, 1.0]:
		Art.box(h, Vector3(0.06, 0.14, 0.1), Vector3(side * (w * 0.5 + 0.02), 0.02, -0.02), face)   # ears
	var eye_white: Material = holo if holo else Art.mat(Color("e8e2d8"), 0.6)
	var pupil: Material = Art.neon(Color(0.7, 1.0, 1.0), 3.0) if holo else Art.mat(Color("1a1410"), 0.4)
	var brow_mat: Material = holo if holo else Art.mat(o.get("brows", Color("2a2420")), 0.95)
	for side: float in [-1.0, 1.0]:
		Art.box(h, Vector3(0.1, 0.05, 0.02), Vector3(side * 0.11, 0.07, 0.25), eye_white)
		Art.box(h, Vector3(0.04, 0.045, 0.02), Vector3(side * 0.11 + 0.012, 0.07, 0.258), pupil)
		var brow := Art.box(h, Vector3(0.13, 0.035, 0.03), Vector3(side * 0.11, 0.15, 0.255), brow_mat)
		brow.rotation.z = side * (0.18 if o.get("grin", false) else -0.08)
	var lips: Material = holo if holo else Art.mat(skin.darkened(0.45), 0.8)
	if o.get("wide_smile", false) or o.get("grin", false):
		Art.box(h, Vector3(0.2, 0.035, 0.02), Vector3(0, -0.15, 0.255), lips)
		Art.box(h, Vector3(0.05, 0.035, 0.02), Vector3(-0.115, -0.13, 0.255), lips).rotation.z = 0.5
		Art.box(h, Vector3(0.05, 0.035, 0.02), Vector3(0.115, -0.13, 0.255), lips).rotation.z = -0.5
		if o.get("grin", false):
			Art.box(h, Vector3(0.16, 0.03, 0.02), Vector3(0, -0.175, 0.255), Art.mat(Color("e8e2c8"), 0.6))   # teeth
	elif o.get("smile", false):
		Art.box(h, Vector3(0.14, 0.03, 0.02), Vector3(0, -0.15, 0.255), lips)
		Art.box(h, Vector3(0.04, 0.03, 0.02), Vector3(-0.085, -0.135, 0.255), lips).rotation.z = 0.5
		Art.box(h, Vector3(0.04, 0.03, 0.02), Vector3(0.085, -0.135, 0.255), lips).rotation.z = -0.5
	else:
		Art.box(h, Vector3(0.14, 0.03, 0.02), Vector3(0, -0.15, 0.255), lips)
	if o.get("wrinkles", false):
		for side: float in [-1.0, 1.0]:
			Art.box(h, Vector3(0.05, 0.012, 0.01), Vector3(side * 0.19, 0.06, 0.252), lips).rotation.z = side * 0.4
			Art.box(h, Vector3(0.012, 0.08, 0.01), Vector3(side * 0.12, -0.1, 0.255), lips).rotation.z = side * 0.3
	return h


## A guild badge: a little brass gauge on the chest.
func _badge(parent: Node3D, pos: Vector3, brass: Material) -> void:
	Art.cylinder(parent, 0.09, 0.03, pos, brass, 14).rotation.x = PI / 2.0
	Art.cylinder(parent, 0.07, 0.01, pos + Vector3(0, 0, 0.02), Art.mat(Color("e8e2d0"), 0.6), 14).rotation.x = PI / 2.0
	Art.box(parent, Vector3(0.012, 0.06, 0.01), pos + Vector3(0.01, 0.015, 0.03), Art.mat(Art.RUSTBORN_RED)).rotation.z = -0.6


func _steam_wisp(pos: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		Art.lumpy_sphere(_scene, 0.25 + i * 0.12, 0.2 + i * 0.1, pos + Vector3(i * 0.2, i * 0.3, 0), mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
