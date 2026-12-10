extends Control
## Zone 2 map (docs/zone2.md): pins for the towns, lines for the roads. Tap a road
## that starts where you are, read what it tests, and drive it. Roads that aren't
## built yet are dashed. Built in code; touch targets are at least 64 px.

const TOWN_SCENE := "res://scenes/town.tscn"
const TEXT := Color(1.0, 0.96, 0.88)
const PANEL := Color(0.12, 0.10, 0.09, 0.9)
const LAND := Color("8a6a45")
const BUTTON_H := 64

var _here: String
var _selected: String = ""
var _map: MapView
var _road_buttons: Dictionary = {}   # road id -> Button
var _title: Label
var _route: Label
var _tests: Label
var _desc: Label
var _stars: Label
var _warn: Label
var _drive: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_here = GameState.map_start()
	Sfx.play_music("town")
	_build()
	var roads := TradeData.map_roads_from(_here)
	for id in roads:
		if TradeData.map_road_built(id, _here):
			_select(id)
			break
	if _selected == "" and not roads.is_empty():
		_select(roads[0])


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = LAND.darkened(0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(_label("PAST THE SUNRISE GATE", 40, Art.BRASS.lightened(0.2)))
	titles.add_child(_label("You are at %s. Every road out here is hard." % TradeData.town_name(_here), 18, TEXT.darkened(0.15)))
	var xmr := _label("%d XMR" % GameState.xmr, 32, Art.BRASS.lightened(0.2))
	xmr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(xmr)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(24, 0)
	header.add_child(gap)
	var back := _button("BACK", func() -> void: get_tree().change_scene_to_file(TOWN_SCENE))
	back.custom_minimum_size = Vector2(120, BUTTON_H)
	header.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	_map = MapView.new()
	_map.here = _here
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	body.add_child(_map)
	# A button on every road that starts here (the lines themselves are too thin for thumbs).
	for id in TradeData.map_roads_from(_here):
		var b := _button(String(TradeData.map_road_info(id, _here)["name"]).to_upper(), _select.bind(id))
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 18)
		_map.add_child(b)
		_road_buttons[id] = b
	_map.resized.connect(_place_road_buttons)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Art.BRASS.darkened(0.3)
	style.set_border_width_all(2)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(360, 0)
	body.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title = _label("", 28, Art.BRASS.lightened(0.25))
	box.add_child(_title)
	_route = _label("", 18, TEXT)
	box.add_child(_route)
	_tests = _label("", 18, Art.NEON_CYAN.lightened(0.3))
	box.add_child(_tests)
	_desc = _label("", 16, TEXT.darkened(0.1))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_desc)
	_stars = _label("", 16, Art.BRASS.lightened(0.2))
	box.add_child(_stars)
	_warn = _label("", 15, Art.NEON_MAGENTA.lightened(0.3))
	_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_warn)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	_drive = _button("DRIVE", _drive_selected)
	_drive.custom_minimum_size = Vector2(0, 84)
	_drive.add_theme_font_size_override("font_size", 30)
	box.add_child(_drive)
	# Prototype: zone 2 is unfinished, so don't leave a player stuck in a town with no built road.
	if TradeData.TOWNS.has(_here) and not _any_built_road():
		var proto := _button("BACK TO CINDER CROSS\n(prototype)", func() -> void:
			GameState.prototype_back_to_zone1()
			get_tree().change_scene_to_file(TOWN_SCENE))
		proto.add_theme_font_size_override("font_size", 16)
		proto.custom_minimum_size = Vector2(0, 72)
		box.add_child(proto)


func _any_built_road() -> bool:
	for id in TradeData.map_roads_from(_here):
		if TradeData.map_road_built(id, _here):
			return true
	return false


func _place_road_buttons() -> void:
	for id in _road_buttons:
		var r: Dictionary = TradeData.MAP_ROADS[id]
		var mid := (_map.pin_pos(r["from"]) + _map.pin_pos(r["to"])) * 0.5
		var b: Button = _road_buttons[id]
		b.size = Vector2(maxf(b.get_minimum_size().x, 150.0), BUTTON_H)
		b.position = mid - b.size * 0.5


func _select(id: String) -> void:
	_selected = id
	_map.selected = id
	_map.queue_redraw()
	for rid in _road_buttons:
		(_road_buttons[rid] as Button).set_pressed_no_signal(rid == id)
	var r := TradeData.map_road_info(id, _here)
	var to := TradeData.map_road_end(id, _here)
	var built := TradeData.map_road_built(id, _here)
	_title.text = String(r["name"]).to_upper()
	_route.text = "%s  →  %s" % [TradeData.town_name(_here), TradeData.town_name(to)]
	_tests.text = "Tests: %s" % r["tests"]
	_desc.text = r["desc"]
	var best := int(GameState.best_stars.get(TradeData.map_road_key(id, _here), 0))
	_stars.text = ("Best: " + "★".repeat(best) + "☆".repeat(3 - best)) if best > 0 else ""
	if not built and not r.get("one_way", false) and TradeData.map_road_built(id, to):
		_warn.text = "Only built from %s so far. The way back comes later." % TradeData.town_name(to)
	elif not built:
		_warn.text = "This road isn't built yet."
	elif _here == TradeData.ENTRY_NODE:
		_warn.text = "No road leads back to Cinder Cross yet. Once you're through, you stay out here."
	else:
		_warn.text = ""
	_drive.disabled = not built
	_drive.text = "DRIVE" if built else "NOT BUILT YET"


func _drive_selected() -> void:
	if _selected == "" or not TradeData.map_road_built(_selected, _here):
		return
	GameState.select_map_road(_selected, _here)
	get_tree().change_scene_to_file(String(TradeData.map_road_info(_selected, _here)["scene"]))


func _label(text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, BUTTON_H)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(on_press)
	return b


## The drawn map: land, the river, roads (solid if built, dashed if not), pins.
class MapView extends Control:
	var here := ""
	var selected := ""

	func pin_pos(id: String) -> Vector2:
		var p: Vector2 = TradeData.MAP_NODES[id]["pos"]
		return Vector2(lerpf(70.0, size.x - 70.0, p.x), lerpf(60.0, size.y - 60.0, p.y))

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), LAND.darkened(0.2))
		draw_rect(Rect2(Vector2.ZERO, size), Art.BRASS.darkened(0.3), false, 2.0)
		# The dry riverbed under the Spillway, and the dam's reservoir.
		var dam := pin_pos("holdfast_dam")
		draw_circle(dam + Vector2(60, -20), 42.0, Color(0.25, 0.4, 0.5, 0.7))
		draw_polyline(PackedVector2Array([pin_pos("sunrise_gate") + Vector2(0, 30), (pin_pos("sunrise_gate") + dam) * 0.5 + Vector2(0, 40), dam + Vector2(0, 26)]), LAND.darkened(0.45), 10.0)
		for id in TradeData.MAP_ROADS:
			var r: Dictionary = TradeData.MAP_ROADS[id]
			var a := pin_pos(r["from"])
			var b := pin_pos(r["to"])
			var built := TradeData.map_road_built(id, r["from"])
			var col := Art.BRASS.lightened(0.15) if built else TEXT.darkened(0.45)
			if id == selected:
				draw_line(a, b, Art.NEON_CYAN.darkened(0.2), 12.0)
			if built:
				draw_line(a, b, col, 6.0)
			else:
				draw_dashed_line(a, b, col, 4.0, 16.0)
			# An arrow while only one direction can be driven.
			if r.get("one_way", false) or (built and not TradeData.map_road_built(id, r["to"])):
				var dir := (b - a).normalized()
				var tip := a + (b - a) * 0.75
				draw_colored_polygon(PackedVector2Array([tip + dir * 14.0, tip - dir * 8.0 + dir.orthogonal() * 10.0, tip - dir * 8.0 - dir.orthogonal() * 10.0]), col)
		for id in TradeData.MAP_NODES:
			var p := pin_pos(id)
			var is_town := TradeData.TOWNS.has(id)
			var is_gate: bool = id == TradeData.ENTRY_NODE
			var col := Art.BRASS if is_town else (Art.RUST.lightened(0.2) if is_gate else TEXT.darkened(0.5))
			if id == here:
				draw_arc(p, 30.0, 0.0, TAU, 40, Art.NEON_CYAN, 4.0)
			draw_circle(p, 18.0, col)
			draw_arc(p, 18.0, 0.0, TAU, 32, TEXT.darkened(0.2), 2.0)
			var name := String(TradeData.MAP_NODES[id]["name"])
			if not is_town and not is_gate:
				name += "  (not built yet)"
			draw_string(font, p + Vector2(-140, 48), name, HORIZONTAL_ALIGNMENT_CENTER, 280, 20, TEXT if is_town or is_gate else TEXT.darkened(0.4))
			if id == here:
				draw_string(font, p + Vector2(-100, -38), "YOU ARE HERE", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Art.NEON_CYAN)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()
