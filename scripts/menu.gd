extends Control
## Start menu: continue the journey, start a new one, or the driving test arena.

const TOWN := "res://scenes/town.tscn"
const TEST_ARENA := "res://scenes/test_arena.tscn"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.play_music("menu")
	var bg := ColorRect.new()
	bg.color = Art.OIL
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	var title := Label.new()
	title.text = "SANDSTORM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Art.BRASS)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Prototype"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Art.SKY)
	column.add_child(subtitle)

	if GameState.has_save():
		var where := "CONTINUE  ·  %s  ·  %d XMR" % [TradeData.town_name(GameState.town).to_upper(), GameState.xmr]
		column.add_child(_button(where, TOWN))
	var new_game := _button("NEW GAME", TOWN)
	new_game.pressed.connect(func() -> void: GameState.new_game(), CONNECT_ONE_SHOT)
	column.add_child(new_game)
	column.add_child(_button("TEST ARENA", TEST_ARENA))


func _button(label: String, scene: String) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(520, 96)   # Far above the 48 px touch minimum.
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(func() -> void: get_tree().change_scene_to_file(scene))
	return button
