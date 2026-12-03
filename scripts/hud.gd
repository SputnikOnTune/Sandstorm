class_name Hud
extends Control
## Touch controls + HUD, drawn in code. Handles multi-touch itself:
## left half of the screen = steering (drag left/right),
## right side = GAS, BRAKE, BOOST and STEAM (special weapon) buttons.
## Mouse clicks work too (touch is emulated from the mouse).

const STEER_RANGE := 110.0      # Pixels of drag for full steering lock.
const GAS_RADIUS := 75.0        # Every button is far above the 48 px minimum.
const BUTTON_RADIUS := 52.0
const TEXT := Color(1.0, 0.96, 0.88)
const PANEL := Color(0.17, 0.14, 0.13, 0.75)   # dark oil, semi-transparent

var car: Car
var weapons: CarWeapons
var scrap: int = 0
## In a mission the mission handles wrecking and restarts (no tap-to-restart overlay).
var mission_mode: bool = false

var _steer_finger: int = -1
var _steer_origin := Vector2.ZERO
var _steer_pos := Vector2.ZERO
var _button_fingers: Dictionary = {}   # finger index -> button name


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Clear touch state left over from before a restart.
	PlayerInput.touch_steer = 0.0
	PlayerInput.touch_gas = false
	PlayerInput.touch_brake = false
	PlayerInput.touch_boost = false


func _process(_delta: float) -> void:
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		elif key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_press(touch.index, touch.position)
		else:
			_on_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _steer_finger:
			_steer_pos = drag.position
			_update_steer()


func _buttons() -> Dictionary:
	var s := size
	return {
		"GAS": {"center": Vector2(s.x - 110.0, s.y - 110.0), "radius": GAS_RADIUS},
		"BRAKE": {"center": Vector2(s.x - 265.0, s.y - 75.0), "radius": BUTTON_RADIUS},
		"BOOST": {"center": Vector2(s.x - 110.0, s.y - 275.0), "radius": BUTTON_RADIUS},
		"STEAM": {"center": Vector2(s.x - 255.0, s.y - 215.0), "radius": BUTTON_RADIUS},
	}


func _on_press(index: int, pos: Vector2) -> void:
	if car != null and car.is_wrecked and not mission_mode:
		get_tree().reload_current_scene()
		return
	var buttons := _buttons()
	for key: String in buttons:
		var b: Dictionary = buttons[key]
		var center: Vector2 = b["center"]
		var radius: float = b["radius"]
		if pos.distance_to(center) <= radius * 1.2:
			_button_fingers[index] = key
			_set_button(key, true)
			return
	if pos.x < size.x * 0.5 and _steer_finger == -1:
		_steer_finger = index
		_steer_origin = pos
		_steer_pos = pos
		_update_steer()


func _on_release(index: int) -> void:
	if _button_fingers.has(index):
		var key: String = _button_fingers[index]
		_button_fingers.erase(index)
		_set_button(key, false)
	if index == _steer_finger:
		_steer_finger = -1
		PlayerInput.touch_steer = 0.0


func _update_steer() -> void:
	PlayerInput.touch_steer = clampf((_steer_pos.x - _steer_origin.x) / STEER_RANGE, -1.0, 1.0)


func _set_button(key: String, down: bool) -> void:
	match key:
		"GAS":
			PlayerInput.touch_gas = down
		"BRAKE":
			PlayerInput.touch_brake = down
		"BOOST":
			PlayerInput.touch_boost = down
		"STEAM":
			if down:
				PlayerInput.queue_special()


func _is_held(key: String) -> bool:
	return _button_fingers.values().has(key)


func _draw() -> void:
	if car == null:
		return
	var font := ThemeDB.fallback_font

	# Top-left: armour and boost bars on a riveted-panel strip.
	_bar(Vector2(24, 24), "ARMOR", car.health / car.max_health, Art.RUSTBORN_RED.lightened(0.2))
	_bar(Vector2(24, 64), "BOOST", car.boost_meter / car.boost_max, Art.NEON_CYAN)

	# Top-right: speed, scrap, FPS.
	var right_x := size.x - 24.0
	draw_string(font, Vector2(right_x - 300, 48), "%d km/h" % int(car.get_speed() * 3.6),
		HORIZONTAL_ALIGNMENT_RIGHT, 300, 30, TEXT)
	draw_string(font, Vector2(right_x - 300, 84), "SCRAP %d" % scrap,
		HORIZONTAL_ALIGNMENT_RIGHT, 300, 24, Art.BRASS.lightened(0.3))
	draw_string(font, Vector2(right_x - 300, 112), "FPS %d" % Engine.get_frames_per_second(),
		HORIZONTAL_ALIGNMENT_RIGHT, 300, 16, TEXT)

	# Steering pad (left thumb).
	var rest := Vector2(150, size.y - 130)
	var base := _steer_origin if _steer_finger != -1 else rest
	draw_circle(base, 90.0, PANEL)
	draw_arc(base, 90.0, 0.0, TAU, 32, Art.BRASS, 3.0)
	var knob := base + Vector2(PlayerInput.touch_steer * STEER_RANGE * 0.7, 0)
	draw_circle(knob, 38.0, Art.BRASS.lightened(0.2) if _steer_finger != -1 else Art.BRASS)
	draw_string(font, base + Vector2(-90, 125), "STEER", HORIZONTAL_ALIGNMENT_CENTER, 180, 18, TEXT)

	# Buttons (right thumb).
	var buttons := _buttons()
	for key: String in buttons:
		var b: Dictionary = buttons[key]
		var center: Vector2 = b["center"]
		var radius: float = b["radius"]
		var held := _is_held(key)
		draw_circle(center, radius, Art.COPPER.darkened(0.2) if held else PANEL)
		var ring := Art.NEON_CYAN if key == "BOOST" else Art.BRASS
		draw_arc(center, radius, 0.0, TAU, 32, ring, 3.0)
		draw_string(font, center + Vector2(-radius, 7), key, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 20, TEXT)

	# Steam cooldown ring.
	if weapons != null and weapons.special_remaining > 0.0:
		var steam: Dictionary = buttons["STEAM"]
		var c: Vector2 = steam["center"]
		var share := weapons.special_remaining / weapons.special_cooldown
		draw_circle(c, BUTTON_RADIUS, Color(0, 0, 0, 0.45))
		draw_arc(c, BUTTON_RADIUS - 6.0, -PI / 2.0, -PI / 2.0 + TAU * share, 32, Art.NEON_MAGENTA, 6.0)

	# Target marker hint.
	if weapons != null and weapons.current_target != null:
		draw_string(font, Vector2(0, 125), "TARGET LOCKED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Art.NEON_MAGENTA)

	# Desktop hint.
	draw_string(font, Vector2(0, size.y - 16),
		"Keys: WASD/arrows drive · Shift/Space boost · E steam blast · R restart · Esc menu",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, TEXT.darkened(0.2))

	if car.is_wrecked and not mission_mode:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(0, size.y * 0.5), "WRECKED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, Art.RUSTBORN_RED.lightened(0.3))
		draw_string(font, Vector2(0, size.y * 0.5 + 50), "Tap to restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, TEXT)


func _bar(pos: Vector2, label: String, share: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var bar_size := Vector2(260, 24)
	draw_rect(Rect2(pos - Vector2(6, 6), bar_size + Vector2(92, 12)), PANEL)
	draw_string(font, pos + Vector2(0, 19), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TEXT)
	var bar_pos := pos + Vector2(80, 0)
	draw_rect(Rect2(bar_pos, bar_size), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(bar_pos, Vector2(bar_size.x * clampf(share, 0.0, 1.0), bar_size.y)), color)
	draw_rect(Rect2(bar_pos, bar_size), Art.BRASS, false, 2.0)
	for x: float in [bar_pos.x - 3.0, bar_pos.x + bar_size.x + 3.0]:   # rivets
		draw_circle(Vector2(x, bar_pos.y + bar_size.y * 0.5), 3.0, Art.BRASS)
