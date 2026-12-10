extends SceneTree
## Headless test: the chase camera next to the tall buildings of Mission 1's
## canyon (WallDressing, ChaseCamera):
##   godot --headless --path . -s tools/camera_wall_test.gd
## Parks the car right beside the wall, facing away from it, so the camera
## "behind the car" is inside the buildings. Checks the camera is behind the
## wall and that the building shader is told where the car is (it cuts a
## see-through hole around the car). SCREENSHOTS=<dir> also saves the view
## (render with xvfb-run and --rendering-driver opengl3).

const PARK_AT := 230.0          ## Track metres: in the canyon (12 m buildings).
const FROM_EDGE := 2.5

var _f := 0
var _gs: Node
var _backup := ""
var _mission: Node
var _camera: Camera3D
var _failures: Array[String] = []
var _shots := ""
var _side := 1.0


func _process(_d: float) -> bool:
	_f += 1
	if _f == 1:
		_gs = root.get_node("GameState")
		if FileAccess.file_exists(_gs.save_path()):
			_backup = FileAccess.get_file_as_string(_gs.save_path())
		_shots = OS.get_environment("SCREENSHOTS")
		_gs.new_game(false)
		_mission = load("res://scenes/mission1.tscn").instantiate()
		root.add_child(_mission)
		current_scene = _mission
	elif _f == 5:
		_camera = root.get_viewport().get_camera_3d()
		_check(_camera != null and _camera.get("occlusion_target") != null, "the chase camera feeds the building shader")
		for side: float in [-1.0, 1.0]:
			_park(side)
		_park(1.0)
	elif _f == 90:
		var track = _mission.track
		var s: float = track.closest_offset(_camera.global_position)
		var lane: float = track.lane_of(_camera.global_position, s)
		var half: float = track.width_at(s) * 0.5
		_check(absf(lane) > half, "the scene puts the camera behind the wall (lane %.1f, edge %.1f)" % [lane, half])
		var target: Vector3 = _camera.get("occlusion_target")
		var car_pos: Vector3 = _mission.car.model.global_position
		_check(target.distance_to(car_pos) < 0.5, "the building shader knows where the car is")
		var walls := 0
		for c in track.get_children():
			if c is MultiMeshInstance3D and String(c.name).begins_with("Dressing_"):
				walls += c.multimesh.instance_count
		_check(walls > 500, "buildings and ruins along the road (%d pieces)" % walls)
		_shot("camera_wall")
		_finish()
		return true
	return false


## The car beside the wall on that side, facing the middle of the road.
func _park(side: float) -> void:
	_side = side
	var track = _mission.track
	var car = _mission.car
	car.controls_enabled = false
	var half: float = track.width_at(PARK_AT) * 0.5
	var pos: Vector3 = track.point_at(PARK_AT) + track.right_at(PARK_AT) * side * (half - FROM_EDGE) + Vector3.UP * 1.0
	var facing: Vector3 = -track.right_at(PARK_AT) * side
	facing.y = 0.0
	car.reset_to(Transform3D(Basis.looking_at(facing.normalized(), Vector3.UP), pos), 0.0)
	_camera.call("snap")


func _shot(name: String) -> void:
	if _shots == "":
		return
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_shots, name])


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	print("\ncamera wall: %s" % ("ALL PASSED" if _failures.is_empty() else "%d FAILED: %s" % [_failures.size(), ", ".join(_failures)]))
