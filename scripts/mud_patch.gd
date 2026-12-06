class_name MudPatch
extends Node3D
## A patch of deep mud on the Spillway's riverbed (zone 2). Driving through it
## drags the car back hard; nitro pushes through with half the drag. Seen from
## far away: dark, wet and glossy. The mission applies the drag (contains()).
## Origin on the road, facing along the track.

const DRAG := 20.0               ## m/s² against the car's motion.
const BOOST_FACTOR := 0.5        ## Share of the drag while the nitro burns.

var half_length: float = 7.0     ## Along the road.
var half_width: float = 4.5


func _ready() -> void:
	add_to_group("mud")
	# Unshaded: lit, the flat patch picked up the pale sky and looked like sand.
	var mud := Art.mat(Color("2e2014"))
	mud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var patch := Art.box(self, Vector3(half_width * 2.0, 0.06, half_length * 2.0), Vector3(0, 0.04, 0), mud)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wet rims so the edge reads from a distance.
	var rim := Art.mat(Color("4a3424"))
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for z: float in [-half_length, half_length]:
		var r := Art.box(self, Vector3(half_width * 2.0 + 1.0, 0.1, 0.8), Vector3(0, 0.05, z), rim)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func contains(pos: Vector3) -> bool:
	var local := global_transform.affine_inverse() * pos
	return absf(local.z) < half_length and absf(local.x) < half_width and local.y < 3.0
