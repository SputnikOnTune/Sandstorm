extends Node
## Autoload "PlayerInput": merges the touch controls (written by the HUD) and
## the keyboard into one input state that the car reads every physics frame.

# Written by the touch HUD.
var touch_steer: float = 0.0
var touch_throttle: float = 0.0   # Joystick up/down: 1 = full gas, -1 = full brake / reverse.
var touch_gas: bool = false
var touch_brake: bool = false
var touch_boost: bool = false
var _touch_special_queued: bool = false

# Read by the car.
var steer: float = 0.0     # -1 = full left, 1 = full right
var throttle: float = 0.0  # 1 = gas, -1 = brake / reverse
var boost: bool = false

var _special_now: bool = false
var _special_key_was_down: bool = false


func queue_special() -> void:
	_touch_special_queued = true


## Returns true once per press of the special-weapon button.
func consume_special() -> bool:
	var pressed := _special_now
	_special_now = false
	return pressed


func _physics_process(_delta: float) -> void:
	var key_steer := 0.0
	if _key(KEY_A) or _key(KEY_LEFT):
		key_steer -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT):
		key_steer += 1.0
	steer = clampf(touch_steer + key_steer, -1.0, 1.0)

	var gas := touch_gas or _key(KEY_W) or _key(KEY_UP)
	var brake := touch_brake or _key(KEY_S) or _key(KEY_DOWN)
	throttle = clampf(touch_throttle + (1.0 if gas else 0.0) - (1.0 if brake else 0.0), -1.0, 1.0)

	boost = touch_boost or _key(KEY_SHIFT) or _key(KEY_SPACE)

	var special_key := _key(KEY_E)
	if (special_key and not _special_key_was_down) or _touch_special_queued:
		_special_now = true
	_special_key_was_down = special_key
	_touch_special_queued = false


func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)
