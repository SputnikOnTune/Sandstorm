extends SceneTree
## Bakes the cloud layer for the mission skies (art/sky/clouds.png): an
## equirectangular map, white with alpha, used as the ProceduralSkyMaterial's
## sky_cover (scripts/world.gd). Long thin desert streaks low over the horizon,
## a few soft banks higher up, nothing below the horizon. From the repo root:
##   godot --headless --path . -s tools/render_clouds.gd

const W := 2048
const H := 1024
const OUT := "res://art/sky/clouds.png"


func _initialize() -> void:
	var streaks := FastNoiseLite.new()
	streaks.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	streaks.seed = 11
	streaks.fractal_octaves = 5
	streaks.frequency = 0.9
	var banks := FastNoiseLite.new()
	banks.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	banks.seed = 29
	banks.fractal_octaves = 4
	banks.frequency = 0.8
	var img := Image.create(W, H, false, Image.FORMAT_LA8)
	for y in H:
		var v := float(y) / H                     # 0 = zenith, 0.5 = horizon
		var elev := (0.5 - v) * PI                # radians above the horizon
		for x in W:
			if v >= 0.5:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
				continue
			var a := float(x) / W * TAU
			# Seamless around: sample on a cylinder. Streaks squashed vertically.
			var cx := cos(a)
			var cz := sin(a)
			var s := streaks.get_noise_3d(cx * 1.0, elev * 9.0, cz * 1.0) * 0.5 + 0.5
			var b := banks.get_noise_3d(cx * 1.4, elev * 2.2, cz * 1.4) * 0.5 + 0.5
			var low := smoothstep(0.0, 0.05, elev) * (1.0 - smoothstep(0.25, 0.6, elev))
			var high := smoothstep(0.25, 0.5, elev) * (1.0 - smoothstep(1.1, 1.4, elev))
			var alpha := smoothstep(0.5, 0.78, s) * low * 0.9 + smoothstep(0.5, 0.85, b) * high * 0.45
			img.set_pixel(x, y, Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/sky"))
	img.save_png(ProjectSettings.globalize_path(OUT))
	print("saved ", OUT)
	quit(0)
