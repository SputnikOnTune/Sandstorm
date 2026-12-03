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
const STICK := Vector2(160, 570)   # Left half of the screen, in viewport pixels.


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
		# Drive with the on-screen joystick, like a thumb would.
		_touch(true, STICK)
	elif _frame == 3:
		_drag(STICK + Vector2(0, -120))   # push up = gas
	elif _frame == 5:
		var t: float = _input.get("throttle")
		_check(t > 0.95, "joystick up gives full gas (throttle=%.2f)" % t)
	elif _frame == 180:   # 3 s of gas
		var speed: float = _car.get_speed()
		_check(speed > 25.0, "car reaches speed under gas (%.1f m/s)" % speed)
		_check(_car.model.global_position.distance_to(_start) > 20.0, "car moved forward")
		_drag(STICK + Vector2(120, -120))   # up-right = gas + steer right
	elif _frame == 240:
		var fwd: Vector3 = _car.get_forward()
		_check(fwd.x > 0.2, "joystick right turns the car right (forward=%s)" % fwd)
		_drag(STICK + Vector2(0, 120))   # pull down = brake
	elif _frame == 242:
		var t: float = _input.get("throttle")
		_check(t < -0.95, "joystick down brakes (throttle=%.2f)" % t)
		_touch(false, STICK)
	elif _frame == 244:
		var t: float = _input.get("throttle")
		var s: float = _input.get("steer")
		_check(absf(t) < 0.01 and absf(s) < 0.01, "releasing the joystick centres it")
		_input.set("touch_gas", true)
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


func _touch(pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = pressed
	ev.position = _to_window(pos)
	root.push_input(ev)


func _drag(pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = _to_window(pos)
	root.push_input(ev)


## Screen (viewport) position -> window position, which push_input expects.
## In headless mode the window is tiny, so this scale matters.
func _to_window(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos
