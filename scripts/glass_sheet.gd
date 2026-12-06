class_name GlassSheet
extends Node3D
## A sheet of fused glass on the Glass Road (zone 2): the sand melted smooth in
## some old fire. Bright, bluish and mirror-glossy. No grip: driving over it
## the car slides like on oil (the mission sets car.oil_timer). Origin on the
## road, facing along the track.

const SLIDE_TIME := 0.5          ## Seconds of no grip after touching it.

var half_length: float = 8.0
var half_width: float = 5.0


func _ready() -> void:
	add_to_group("glass")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.72, 0.86, 0.9)
	glass.metallic = 0.6
	glass.roughness = 0.05
	glass.emission_enabled = true
	glass.emission = Color(0.35, 0.5, 0.55)
	var sheet := Art.box(self, Vector3(half_width * 2.0, 0.05, half_length * 2.0), Vector3(0, 0.04, 0), glass)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cracks.
	var crack := Art.mat(Color(0.95, 0.98, 1.0))
	crack.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 4:
		var c := Art.box(self, Vector3(0.08, 0.06, randf_range(2.0, half_length * 1.4)),
			Vector3(randf_range(-0.7, 0.7) * half_width, 0.05, randf_range(-0.5, 0.5) * half_length), crack)
		c.rotation.y = randf_range(-0.8, 0.8)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func contains(pos: Vector3) -> bool:
	var local := global_transform.affine_inverse() * pos
	return absf(local.z) < half_length and absf(local.x) < half_width and local.y < 3.0
