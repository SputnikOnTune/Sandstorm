class_name SiphonRaider
extends Enemy
## Rustborn siphon buggy: catches up with the water tanker, latches onto its
## side and drains it through a hose. A hard hit (a ram or the steam blast)
## knocks it off; it falls back and tries again until it's wrecked.

signal latched
signal knocked_off

enum State { APPROACH, LATCHED, KNOCKED }

const HEIGHT := 1.0
const MAX_SPEED := 34.0
const SIDE_GAP := 3.6           ## Lane distance from the tanker's centre when latched.
const DRAIN_PER_SEC := 7.0      ## Tanker health per second while latched.
const KNOCK_DAMAGE := 8.0       ## A single hit this strong knocks it off.
const KNOCKED_TIME := 2.5

var track: Track
## What it latches onto: the WaterTanker, or Chrome Scar's Strongbox on the
## way back (anything with progress, lane, speed, is_alive(), take_damage()
## and side_point()).
var tanker
## Hull health per second while latched (the mission can change it).
var drain_per_sec: float = DRAIN_PER_SEC
var progress: float = 0.0
var lane: float = 0.0
var side: float = 1.0
var active: bool = false
var state: int = State.APPROACH

var _speed: float = 30.0
var _state_time: float = 0.0
var _hose: MeshInstance3D
var _siphon_sound: AudioStreamPlayer3D


func _build() -> void:
	ram_threshold = 3.0
	ram_damage_factor = 2.0
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	Art.box(self, Vector3(1.9, 0.6, 3.4), Vector3(0, -0.1, 0), red)                # body
	Art.box(self, Vector3(1.4, 0.6, 1.0), Vector3(0, 0.45, -0.4), dark)            # seat / roll bar
	var drum := Art.cylinder(self, 0.55, 1.4, Vector3(0, 0.6, 1.0), rust, 8)       # siphon drum
	drum.rotation.z = PI / 2.0
	Art.cylinder(self, 0.12, 1.0, Vector3(0.5, 1.2, 1.0), _material(Art.COPPER, 0.5, 0.6), 6)  # pump pipe
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.1, 1.1]:
			var wheel := Art.cylinder(self, 0.5, 0.4, Vector3(x, -0.5, z), dark, 8)
			wheel.rotation.z = PI / 2.0
	var spike := Art.cone(self, 0.2, 0.8, Vector3(0, -0.1, -1.95), rust)
	spike.rotation.x = -PI / 2.0
	_add_box_collision(Vector3(2.0, 1.4, 3.6), Vector3(0, 0.1, 0))
	_hose = MeshInstance3D.new()
	var hose_mesh := BoxMesh.new()
	hose_mesh.size = Vector3.ONE
	hose_mesh.material = Art.mat(Art.OIL, 0.6)
	_hose.mesh = hose_mesh
	_hose.top_level = true
	_hose.visible = false
	add_child(_hose)
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func take_hit(amount: float, at: Vector3) -> void:
	super(amount, at)
	if _alive and state == State.LATCHED and amount >= KNOCK_DAMAGE:
		_set_state(State.KNOCKED)
		knocked_off.emit()


func _on_destroyed() -> void:
	_hose.visible = false
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null or tanker == null or not _alive:
		velocity = Vector3.ZERO
		return
	var old := global_position
	_state_time += delta
	var tanker_lane: float = tanker.lane
	match state:
		State.APPROACH:
			if active:
				var target_s: float = tanker.progress + 1.0
				_drive_to(target_s, tanker.speed, delta)
				var want_lane := tanker_lane + side * SIDE_GAP
				# Stay wide until close, so it doesn't drive through the tanker.
				if absf(progress - target_s) > 8.0:
					want_lane = tanker_lane + side * (SIDE_GAP + 3.0)
				lane = move_toward(lane, want_lane, 5.0 * delta)
				if absf(progress - target_s) < 1.5 and absf(lane - (tanker_lane + side * SIDE_GAP)) < 0.6 and tanker.is_alive():
					_set_state(State.LATCHED)
					latched.emit()
		State.LATCHED:
			_speed = tanker.speed
			progress = tanker.progress + 1.0
			lane = tanker_lane + side * SIDE_GAP
			if active and tanker.is_alive():
				tanker.take_damage(drain_per_sec * delta)
			else:
				_set_state(State.KNOCKED)
		State.KNOCKED:
			_speed = move_toward(_speed, maxf(tanker.speed - 12.0, 0.0), 20.0 * delta)
			progress += _speed * delta
			lane = move_toward(lane, tanker_lane + side * (SIDE_GAP + 4.0), 4.0 * delta)
			if _state_time > KNOCKED_TIME:
				_set_state(State.APPROACH)
	var edge := Track.WIDTH * 0.5 - 1.5
	lane = clampf(lane, -edge, edge)
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO
	_update_hose()


func _set_state(new_state: int) -> void:
	state = new_state
	_state_time = 0.0
	if state == State.LATCHED:
		_siphon_sound = Sfx.loop("siphon_loop", self)
		Sfx.play("harpoon_hit", global_position, -6.0)
	elif _siphon_sound != null:
		_siphon_sound.queue_free()
		_siphon_sound = null


func _drive_to(target_s: float, base_speed: float, delta: float) -> void:
	var want := clampf(base_speed + (target_s - progress) * 1.2, 0.0, MAX_SPEED)
	_speed = move_toward(_speed, want, 25.0 * delta)
	progress += _speed * delta


func _update_hose() -> void:
	if state != State.LATCHED:
		_hose.visible = false
		return
	var from := global_transform * Vector3(0, 0.6, 1.0)
	var to: Vector3 = tanker.side_point(side)
	var d := to - from
	if d.length() < 0.1:
		_hose.visible = false
		return
	_hose.visible = true
	_hose.global_transform = Transform3D(Basis.looking_at(d.normalized()) * Basis.from_scale(Vector3(0.18, 0.18, d.length())), (from + to) * 0.5)
