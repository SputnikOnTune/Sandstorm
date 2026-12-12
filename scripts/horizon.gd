class_name Horizon
extends Node
## Far-off silhouettes all round the road, drawn by the sky shader
## (shaders/desert_sky.gdshader): three layers of ridges with landmarks per
## region (mesas, a ruined city, glass spires, smelter stacks). Being part of
## the sky, they never get closer however far you drive. Their colours come
## from the sky the mission set up, so dusk roads get dusk silhouettes; thick
## dust or smoke (a sandstorm closing in) swallows them.

## "mesas" (Zone 1 desert), "ruins" (corporate road), "spires" (Glass Road),
## "stacks" (the Smelter's country). Set before the first frame.
var style: String = "mesas"
var environment: Environment

const WIDTH := 4096
## How far each layer is pulled towards the horizon colour (far → near).
const LAYER_HAZE := [0.45, 0.28, 0.1]
## Fog density at which the silhouettes start to vanish, and are gone.
const HAZE_FROM := 0.009
const HAZE_FULL := 0.02
## How much of the dust haze lies over the sky on a clear day.
const SKY_FOG := 0.15
const LIGHTS := {"mesas": Color("ffb060"), "ruins": Color("ff4fd8"), "spires": Color("5ff2ff"), "stacks": Color("ff7a2a")}

var _built := false
var _sky: ShaderMaterial
var _haze := -1.0
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Per layer, height in degrees for each texel; plus the light heights.
var _h: Array[PackedFloat32Array] = []
var _lights := PackedFloat32Array()


func _process(_delta: float) -> void:
	if environment == null or environment.sky == null:
		return
	_sky = environment.sky.sky_material as ShaderMaterial
	if _sky == null:
		return
	if not _built:
		_build()
	var haze := clampf((environment.fog_density - HAZE_FROM) / (HAZE_FULL - HAZE_FROM), 0.0, 1.0)
	if absf(haze - _haze) > 0.01:
		_haze = haze
		_sky.set_shader_parameter("haze", haze)
		environment.fog_sky_affect = lerpf(SKY_FOG, 1.0, haze)


func _build() -> void:
	_built = true
	_rng.seed = hash(style)
	_noise.seed = _rng.randi()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 3
	_noise.frequency = 1.0
	var sky_horizon: Color = _sky.get_shader_parameter("horizon_color")
	var sky_top: Color = _sky.get_shader_parameter("top_color")
	var ground: Color = _sky.get_shader_parameter("ground_bottom_color")
	# The silhouette ink: the ground's colour, cooled by the sky above, and
	# clearly darker than the horizon even on pale roads.
	var ink := ground.lerp(sky_top, 0.3).darkened(0.25)
	var limit := sky_horizon.get_luminance() * 0.5
	if ink.get_luminance() > limit:
		ink = ink.darkened(1.0 - limit / maxf(ink.get_luminance(), 0.01))
	for layer in 3:
		_sky.set_shader_parameter(["ink_far", "ink_mid", "ink_near"][layer], ink.lerp(sky_horizon, LAYER_HAZE[layer]))
	_sky.set_shader_parameter("light_color", LIGHTS.get(style, Color.WHITE))
	_sky.set_shader_parameter("cloud_tint", Color(sky_horizon.lightened(0.5), 0.55))

	_h.clear()
	for layer in 3:
		var a := PackedFloat32Array()
		a.resize(WIDTH)
		_h.append(a)
		_ridge(layer)
		call("_" + style, layer)
	_lights.resize(WIDTH)
	_lights.fill(0.0)
	_place_lights()
	var img := Image.create(WIDTH, 1, false, Image.FORMAT_RGBA8)
	for x in WIDTH:
		img.set_pixel(x, 0, Color(_h[0][x] / 16.0, _h[1][x] / 16.0, _h[2][x] / 16.0, _lights[x] / 16.0))
	_sky.set_shader_parameter("profile", ImageTexture.create_from_image(img))
	_sky.set_shader_parameter("has_profile", true)


# --- shapes (angles and heights in degrees) ------------------------------------

func _x(a_deg: float) -> int:
	return posmod(int(round(a_deg / 360.0 * WIDTH)), WIDTH)


func _n(a_deg: float, freq: float, seed_layer: int) -> float:
	var a := deg_to_rad(a_deg)
	return _noise.get_noise_3d(cos(a) * freq, seed_layer * 7.0, sin(a) * freq) * 0.5 + 0.5


## Raise the layer to at least a straight line from (a0, h0) to (a1, h1).
func _raise(layer: int, a0: float, a1: float, h0: float, h1: float) -> void:
	var x0 := int(round(a0 / 360.0 * WIDTH))
	var x1 := int(round(a1 / 360.0 * WIDTH))
	for x in range(x0, maxi(x1, x0 + 1)):
		var t := 0.0 if x1 == x0 else float(x - x0) / float(x1 - x0)
		var i := posmod(x, WIDTH)
		_h[layer][i] = maxf(_h[layer][i], lerpf(h0, h1, t))


## Low rolling dunes all the way round; the far layer highest, like real ranges.
func _ridge(layer: int) -> void:
	for x in WIDTH:
		var a := float(x) / WIDTH * 360.0
		_h[layer][x] = 0.3 + _n(a, 2.5, layer) * (1.6 - layer * 0.4) + _n(a, 9.0, layer + 20) * 0.15


## Flat-topped mesas and buttes with steep sides.
func _mesas(layer: int) -> void:
	for x in WIDTH:
		var a := float(x) / WIDTH * 360.0
		var plateau := clampf((_n(a, 1.6, layer + 3) - 0.55) * 16.0, 0.0, 1.0)
		var top := 2.0 + _n(a, 0.6, layer + 9) * (3.6 - layer * 0.7) + _n(a, 20.0, layer + 30) * 0.08
		_h[layer][x] = maxf(_h[layer][x], plateau * top)


## A dead corporate skyline: clusters of towers, some broken off.
func _ruins(layer: int) -> void:
	if layer == 0:
		_mesas(layer)
	var a := _rng.randf_range(0.0, 20.0)
	while a < 360.0:
		var w := _rng.randf_range(0.5, 2.2) * (1.0 + layer * 0.3)
		if _n(a, 1.2, layer + 5) > 0.47:
			var h := _rng.randf_range(1.5, 7.0) * (0.7 + layer * 0.2)
			var drop := _rng.randf_range(0.8, 2.5) if _rng.randf() < 0.35 else 0.0
			_raise(layer, a, a + w, h, h - drop)
			if _rng.randf() < 0.3:   # an antenna
				_raise(layer, a + w * 0.4, a + w * 0.4 + 0.08, h + 1.2, h + 1.2)
		a += w + _rng.randf_range(0.05, 1.5)


## Glass spires and relay masts rising from the salt flats, in clusters: a few
## tall leaning shards with smaller ones around them.
func _spires(layer: int) -> void:
	var a := _rng.randf_range(0.0, 20.0)
	while a < 360.0:
		if _n(a, 1.1, layer + 5) > 0.55:
			for k in _rng.randi_range(1, 4):
				var x := a + _rng.randf_range(-2.0, 2.0)
				var w := _rng.randf_range(0.3, 1.0)
				var h := (_rng.randf_range(5.0, 10.0) if k == 0 else _rng.randf_range(1.5, 4.5)) * (0.6 + layer * 0.2)
				var lean := _rng.randf_range(-0.4, 0.4) * w
				_raise(layer, x - w, x + lean, 0.0, h)
				_raise(layer, x + lean, x + w * 0.7, h, 0.0)
		a += _rng.randf_range(5.0, 16.0)
	# A relay mast here and there: thin, with a beacon.
	if layer == 2:
		for m in 10:
			var x := _rng.randf_range(0.0, 360.0)
			_raise(layer, x, x + 0.12, 3.8, 3.8)


## Smelter country: slag mesas, smoke stacks over the works.
func _stacks(layer: int) -> void:
	_mesas(layer)
	var a := _rng.randf_range(0.0, 30.0)
	while a < 360.0:
		if _n(a, 1.0, layer + 11) > 0.5:
			_raise(layer, a - 0.5, a + 4.5, 1.8, 1.8)   # the works
			for k in _rng.randi_range(2, 5):
				var w := _rng.randf_range(0.2, 0.4)
				var h := _rng.randf_range(3.5, 8.0) * (0.7 + layer * 0.15)
				var x := a + k * _rng.randf_range(0.6, 1.1)
				_raise(layer, x, x + w, h, h)
		a += _rng.randf_range(4.0, 14.0)


## Lit windows and beacons on the near layer's tallest bits.
func _place_lights() -> void:
	var near := _h[2]
	var count := {"mesas": 6, "ruins": 70, "spires": 30, "stacks": 40}.get(style, 0) as int
	var tries := 0
	while count > 0 and tries < 4000:
		tries += 1
		var x := _rng.randi_range(0, WIDTH - 1)
		var h := near[x]
		if h < 2.0:
			continue
		var at := h - 0.2 if style != "ruins" else _rng.randf_range(0.8, h - 0.4)
		if style == "mesas":
			at = _rng.randf_range(0.6, h - 0.4)   # a camp fire in a cliff house
		for dx in 5:
			_lights[posmod(x + dx - 2, WIDTH)] = at
		count -= 1
