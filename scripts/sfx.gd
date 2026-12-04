extends Node
## Sound effects and music (autoload "Sfx"). All sounds are CC0, see audio/SOURCES.md.
##
##   Sfx.play("gun", position)          one-shot in 3D (fades with distance from the camera)
##   Sfx.play("ui_click")               one-shot without position (UI, stingers)
##   Sfx.loop("drone_hum", self)        looping 3D sound that follows a node; stops with it
##   Sfx.play_music("storm")            crossfades to another music track
##
## Every Button gets a click sound automatically. Fine-tune the mix in VOLUME_DB.

const SFX_DIR := "res://audio/sfx/"
const MUSIC_DIR := "res://audio/music/"

## Sounds with several takes (files name_1 … name_N); one is picked at random.
const VARIANTS := {"ram": 3, "crate_break": 2, "enemy_hit": 3, "explosion": 3, "coins": 2}
## Sounds that loop.
const LOOPING := ["engine_low", "engine_high", "siphon_loop", "drone_hum", "wind_loop", "nitro_burn"]

## Mix: volume in dB per sound (all files are normalized to the same peak level).
const VOLUME_DB := {
	# Player car
	"engine_low": -9.0, "engine_high": -11.0, "nitro_ignite": -6.0, "nitro_burn": -8.0,
	"ram": -5.0, "crate_break": -6.0, "explosion_big": 0.0,
	# Player weapons
	"gun": -15.0, "steam_blast": -3.0, "rocket_launch": -4.0, "special_ready": -10.0,
	# Enemies
	"enemy_hit": -17.0, "explosion": -4.0, "bolt_fire": -12.0,
	"harpoon_fire": -5.0, "harpoon_hit": -4.0, "harpoon_break": -4.0,
	"siphon_loop": -12.0, "drone_hum": -14.0,
	"charge_drop": -10.0, "charge_beep": -15.0, "charge_explode": -2.0,
	"obstacle_drop": -6.0,
	# World
	"wind_loop": -4.0,
	# UI and towns
	"ui_click": -12.0, "ui_tick": -6.0, "ui_go": -6.0, "ui_win": -4.0, "ui_lose": -4.0,
	"coins": -6.0, "repair": -6.0,
}
## Shortest time (s) between two plays of the same sound, so rapid hits don't pile up.
const MIN_GAP := {"enemy_hit": 0.07, "ram": 0.15, "crate_break": 0.1, "ui_click": 0.05}
## Random pitch variation (±) so repeated sounds don't sound like a machine gun of copies.
const PITCH_JITTER := 0.06

const MUSIC_BUS_DB := -8.0
const SFX_BUS_DB := 0.0
const POOL_3D := 20
const POOL_2D := 8
## 3D falloff: full volume within UNIT_SIZE metres of the camera, silent after MAX_DISTANCE.
const UNIT_SIZE := 12.0
const MAX_DISTANCE := 160.0

var _streams: Dictionary = {}       # file name -> AudioStream
var _last_played: Dictionary = {}   # sound name -> time (ms)
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []
var _music_current: int = 0
var _music_name: String = ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = UNIT_SIZE
		p.max_distance = MAX_DISTANCE
		add_child(p)
		_pool_3d.append(p)
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool_2d.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		add_child(m)
		_music.append(m)
	get_tree().node_added.connect(_on_node_added)


## Play a one-shot. `at` = world position for a 3D sound, or null for a flat (UI) sound.
func play(sound: String, at: Variant = null, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var now := Time.get_ticks_msec()
	if MIN_GAP.has(sound) and now - int(_last_played.get(sound, -100000)) < int(float(MIN_GAP[sound]) * 1000.0):
		return
	_last_played[sound] = now
	var stream := get_stream(sound)
	if stream == null:
		return
	var db := float(VOLUME_DB.get(sound, 0.0)) + volume_db
	var p_scale := pitch * randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	if at is Vector3:
		var p := _free_player(_pool_3d) as AudioStreamPlayer3D
		p.global_position = at
		p.stream = stream
		p.volume_db = db
		p.pitch_scale = p_scale
		p.play()
	else:
		var p := _free_player(_pool_2d) as AudioStreamPlayer
		p.stream = stream
		p.volume_db = db
		p.pitch_scale = p_scale
		p.play()


## A looping 3D sound attached to `parent` (it moves and is freed with it).
func loop(sound: String, parent: Node3D, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = "Sfx_" + sound
	p.bus = "SFX"
	p.stream = get_stream(sound)
	p.volume_db = float(VOLUME_DB.get(sound, 0.0)) + volume_db
	p.pitch_scale = pitch
	p.unit_size = UNIT_SIZE
	p.max_distance = MAX_DISTANCE
	p.autoplay = true
	parent.add_child(p)
	return p


## A looping flat sound (e.g. wind around the player), child of `parent`.
func loop_2d(sound: String, parent: Node, volume_db: float = 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = "Sfx_" + sound
	p.bus = "SFX"
	p.stream = get_stream(sound)
	p.volume_db = float(VOLUME_DB.get(sound, 0.0)) + volume_db
	p.autoplay = true
	parent.add_child(p)
	return p


## Base volume of a sound from the mix table (for code that sets volume_db itself).
func base_db(sound: String) -> float:
	return float(VOLUME_DB.get(sound, 0.0))


## Stop every looping sound under `node` (e.g. when an enemy is wrecked).
func stop_loops(node: Node) -> void:
	for child in node.get_children():
		if child is AudioStreamPlayer3D or child is AudioStreamPlayer:
			child.stop()
		elif child.get_child_count() > 0:
			stop_loops(child)


## Crossfade to a music track from audio/music ("" fades out).
func play_music(track: String, fade: float = 1.5) -> void:
	if track == _music_name:
		return
	_music_name = track
	if _music_tween != null:
		_music_tween.kill()
	var old := _music[_music_current]
	_music_current = 1 - _music_current
	var new := _music[_music_current]
	_music_tween = create_tween().set_parallel(true)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -60.0, fade)
		_music_tween.chain().tween_callback(old.stop)
	if track != "":
		var stream := _load(MUSIC_DIR + track + ".ogg")
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		new.stream = stream
		new.volume_db = -60.0
		new.play()
		_music_tween.tween_property(new, "volume_db", 0.0, fade)


func get_stream(sound: String) -> AudioStream:
	var file := sound
	if VARIANTS.has(sound):
		file = "%s_%d" % [sound, randi_range(1, int(VARIANTS[sound]))]
	var stream := _load(SFX_DIR + file + ".ogg")
	if stream is AudioStreamOggVorbis and sound in LOOPING:
		(stream as AudioStreamOggVorbis).loop = true
	return stream


func _load(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
		if _streams[path] == null:
			push_warning("Sfx: missing sound " + path)
	return _streams[path]


## A player that isn't busy, or else the one that started longest ago.
func _free_player(pool: Array) -> Node:
	var oldest: Node = pool[0]
	var oldest_pos := -1.0
	for p in pool:
		if not p.playing:
			return p
		var pos: float = p.get_playback_position()
		if pos > oldest_pos:
			oldest_pos = pos
			oldest = p
	return oldest


func _setup_buses() -> void:
	# A limiter on the master bus keeps stacked explosions from clipping on phone speakers.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limiter)
	for bus in [["Music", MUSIC_BUS_DB], ["SFX", SFX_BUS_DB]]:
		if AudioServer.get_bus_index(bus[0]) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus[0])
			AudioServer.set_bus_send(i, "Master")
			AudioServer.set_bus_volume_db(i, bus[1])


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).pressed.connect(play.bind("ui_click"))
