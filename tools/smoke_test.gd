extends SceneTree
## Headless smoke test for the prototype. Run from the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/smoke_test.gd
## Drives the car with simulated input and checks that driving, the auto-gun,
## the steam blast, ramming and wrecking all work. Exit code 0 = pass.

var _frame := 0
var _main: Node3D
var _car
var _input: Node
var _start: Vector3
var _failures: Array[String] = []
var _scrap_seen := 0


func _initialize() -> void:
	_main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_input = root.get_node("PlayerInput")


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		_car = _main.get("car")
		if _car == null:
			printerr("FAIL: test arena did not load")
			quit(1)
			return false
		_start = _car.model.global_position
		_input.set("touch_gas", true)
	elif _frame == 180:   # 3 s of gas
		var speed: float = _car.get_speed()
		_check(speed > 25.0, "car reaches speed under gas (%.1f m/s)" % speed)
		_check(_car.model.global_position.distance_to(_start) > 20.0, "car moved forward")
		_input.set("touch_steer", 1.0)
	elif _frame == 240:
		var fwd: Vector3 = _car.get_forward()
		_check(fwd.x > 0.2, "steering right turns the car right (forward=%s)" % fwd)
		_input.set("touch_steer", 0.0)
		_input.set("touch_boost", true)
	elif _frame == 300:
		_check(_car.boost_meter < _car.boost_max, "boost drains the meter (%.0f)" % _car.boost_meter)
		_input.set("touch_boost", false)
		_input.call("queue_special")
	elif _frame == 303:
		_check(_car.weapons.special_remaining > 0.0, "steam blast starts its cooldown")
	elif _frame == 1200:   # 20 s of driving around
		var hud = _main.get("hud")
		_scrap_seen = hud.scrap
		_check(_scrap_seen > 0, "targets destroyed and scrap collected (scrap=%d)" % _scrap_seen)
		_car.take_damage(1000.0)
		_check(_car.is_wrecked, "car can be wrecked")
	elif _frame == 1201:
		_input.set("touch_gas", false)
		for f in _failures:
			printerr("FAIL: ", f)
		print("SMOKE TEST ", "PASSED" if _failures.is_empty() else "FAILED")
		quit(0 if _failures.is_empty() else 1)
	return false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures.append(what)
