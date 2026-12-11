class_name Strongbox
extends AnimatableBody3D
## Chrome Scar (docs/zone2.md): the Neon Remnant's armoured hauler, carrying
## the Vault's coolant along the old corporate road. The hauler itself can't be
## hurt: it's sealed by LOCKS chrome locks (ChromeLock), two on the back doors
## and one on each flank. Shoot them all off and the strongbox is cracked: the
## doors blow open and it rolls to a stop at the roadside.
## Its defence: stay close beside it and its hull charges up (ARC_WARN, blue
## crackle), then discharges (ARC_DAMAGE and a shove away). So: shoot it from
## range, don't hug it.
## Escort mode (Chrome Scar back, "The Custody Run"): the board hires you to
## see it home. No locks and no arc at you; it has a hull (max_health) that
## clan cutters burn through, it waits at the checkpoint until you're close
## (`held`), and slows down when you fall more than ESCORT_WAIT_GAP behind.
## Origin HEIGHT above the road.

signal cracked
signal arc_warned
signal wrecked

const HEIGHT := 1.7
const HALF_WIDTH := 1.9
const HALF_LENGTH := 6.5
## Each lock that breaks makes it put its foot down (m/s).
const SPEED_PER_LOCK := 1.0
## More than EASE_GAP metres behind it: it eases off, so a slow start isn't the end.
const EASE_GAP := 80.0
const EASE_SPEED := 5.0
## The hull discharge: within ARC_REACH (along the road) and ARC_SIDE (across) of it.
const ARC_REACH := 10.0
const ARC_SIDE := 7.0
const ARC_WARN := 0.9
const ARC_DAMAGE := 14.0
const ARC_SHOVE := 8.0
const ARC_COOLDOWN := 3.0
const ARC_COLOR := Color(0.35, 0.8, 1.0)
const CHROME := Color("d4dce6")
const ESCORT_WAIT_GAP := 50.0
const ESCORT_SLOW_SPEED := 8.0

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var speed: float = 32.0   ## Cruising speed (set by the mission).
var active: bool = false
var is_cracked: bool = false
var current_speed: float = 0.0
var locks: Array = []     # ChromeLock
var velocity: Vector3 = Vector3.ZERO
## Escort mode (see above).
var escort: bool = false
var held: bool = false
var max_health: float = 400.0
var health: float = 400.0
## Escort: "behind" while it's slowed down for you.
var waiting_for: String = ""

var _time: float = 0.0
var _arc_timer: float = 0.0      # > 0: charging up; counts down to the discharge
var _arc_cooldown: float = 2.0
var _hull_glow: StandardMaterial3D
var _doors: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _stop_lane: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	add_to_group("strongbox")
	_build()
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func locks_left() -> int:
	var n := 0
	for l in locks:
		if is_instance_valid(l) and l.is_alive():
			n += 1
	return n


func arc_warning() -> bool:
	return _arc_timer > 0.0


func _physics_process(delta: float) -> void:
	if track == null:
		return
	_time += delta
	var old := global_position
	if is_cracked or (escort and health <= 0.0):
		current_speed = move_toward(current_speed, 0.0, 7.0 * delta)
		lane = move_toward(lane, _stop_lane, 3.0 * delta)
	elif active and escort:
		current_speed = move_toward(current_speed, 0.0 if held else _escort_speed(), 6.0 * delta)
		lane = sin(_time * 0.3) * 2.0
	elif active:
		current_speed = move_toward(current_speed, _target_speed(), 6.0 * delta)
		lane = sin(_time * 0.3) * 2.5
		_arc(delta)
	else:
		current_speed = 0.0
	progress += current_speed * delta
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO
	for w in _wheels:
		w.rotate_x(-current_speed * delta / 0.9)
	if escort:
		_flash -= delta
		_hull_glow.emission_energy_multiplier = 0.0 if health <= 0.0 else (4.0 if _flash > 0.0 else 0.6)
		return
	_hull_glow.emission_energy_multiplier = (1.0 - _arc_timer / ARC_WARN) * 6.0 * (0.6 + 0.4 * sin(_time * 40.0)) if _arc_timer > 0.0 else 0.6


# --- Escort mode ----------------------------------------------------------------

func is_alive() -> bool:
	return health > 0.0


func health_fraction() -> float:
	return clampf(health / max_health, 0.0, 1.0)


## Where a cutter's cable meets the hull.
func side_point(side: float) -> Vector3:
	return global_transform * Vector3(side * HALF_WIDTH, 0.4, 1.0)


func take_damage(amount: float) -> void:
	if health <= 0.0:
		return
	health -= amount
	_flash = 0.08
	if health <= 0.0:
		health = 0.0
		_stop_lane = lane
		Sfx.play("explosion", global_position)
		for i in _doors.size():
			var d := _doors[i]
			d.create_tween().tween_property(d, "rotation:y", (-1.0 if i == 0 else 1.0) * 1.9, 0.5).set_trans(Tween.TRANS_BACK)
		wrecked.emit()


func _escort_speed() -> float:
	waiting_for = ""
	if car == null:
		return speed
	var gap := progress - _car_progress()
	if gap > ESCORT_WAIT_GAP:
		waiting_for = "behind"
		return lerpf(speed, ESCORT_SLOW_SPEED, clampf((gap - ESCORT_WAIT_GAP) / 50.0, 0.0, 1.0))
	return speed


func _car_progress() -> float:
	return track.closest_offset(car.model.global_position)


func _target_speed() -> float:
	var target := speed + SPEED_PER_LOCK * (locks.size() - locks_left())
	if car != null and progress - _car_progress() > EASE_GAP:
		target -= EASE_SPEED
	return target


func _arc(delta: float) -> void:
	if car == null or car.is_wrecked or not car.controls_enabled:
		_arc_timer = 0.0
		return
	var pos := car.model.global_position
	var cs := track.closest_offset(pos)
	var near := absf(cs - progress) < ARC_REACH and absf(track.lane_of(pos, cs) - lane) < ARC_SIDE
	if _arc_timer > 0.0:
		_arc_timer -= delta
		if _arc_timer <= 0.0:
			_arc_timer = 0.0
			_arc_cooldown = ARC_COOLDOWN
			_discharge(near, cs)
		return
	_arc_cooldown -= delta
	if near and _arc_cooldown <= 0.0:
		_arc_timer = ARC_WARN
		Sfx.play("special_ready", global_position, 2.0)
		arc_warned.emit()


func _discharge(hit: bool, car_s: float) -> void:
	Sfx.play("steam_blast", global_position, -2.0)
	_spawn_arc_fx()
	if hit:
		var side := signf(track.lane_of(car.model.global_position, car_s) - lane)
		if side == 0.0:
			side = 1.0
		car.take_damage(ARC_DAMAGE, "arc")
		car.shove(track.right_at(car_s) * side * ARC_SHOVE + Vector3.UP * 1.0)


func _spawn_arc_fx() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(ARC_COLOR.r, ARC_COLOR.g, ARC_COLOR.b, 0.55)
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = material
	var fx := MeshInstance3D.new()
	fx.mesh = mesh
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fx)
	fx.scale = Vector3(2.0, 1.5, 5.0)
	var tween := fx.create_tween()
	tween.tween_property(fx, "scale", Vector3(ARC_SIDE + 1.0, 3.0, ARC_REACH), 0.3)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(fx.queue_free)


## Called by a lock when it breaks.
func _on_lock_broken(_lock) -> void:
	if is_cracked or locks_left() > 0:
		return
	is_cracked = true
	_arc_timer = 0.0
	_hull_glow.emission_energy_multiplier = 0.0
	var side := 1.0 if lane >= 0.0 else -1.0
	_stop_lane = side * (track.width_at(progress) * 0.5 - 3.0)
	Sfx.play("explosion", global_position)
	# The back doors blow open.
	for i in _doors.size():
		var d := _doors[i]
		var tween := d.create_tween()
		tween.tween_property(d, "rotation:y", (-1.0 if i == 0 else 1.0) * 1.9, 0.5).set_trans(Tween.TRANS_BACK)
	cracked.emit()


func _build() -> void:
	var chrome := Art.mat(CHROME, 0.3, 0.45)
	var dark := Art.mat(Color("23262b"), 0.5, 0.6)
	_hull_glow = Art.neon(ARC_COLOR, 0.6)
	# Cab and the long box.
	Art.box(self, Vector3(3.6, 2.6, 3.2), Vector3(0, 0.4, -5.0), chrome)
	Art.box(self, Vector3(3.2, 0.7, 0.3), Vector3(0, 1.0, -6.6), Art.neon(Art.NEON_MAGENTA, 2.0))   # visor
	Art.box(self, Vector3(3.8, 3.4, 9.6), Vector3(0, 0.9, 1.6), chrome)
	for z: float in [-1.6, 1.6, 4.8]:
		Art.box(self, Vector3(3.9, 0.25, 0.25), Vector3(0, 2.0, z), _hull_glow)           # charge ribs
	Art.box(self, Vector3(3.9, 0.2, 9.0), Vector3(0, -0.75, 1.6), _hull_glow)
	# Back doors (they swing open when it's cracked), hinged at the outer edges.
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 1.9, 0.9, 6.45)
		add_child(hinge)
		Art.box(hinge, Vector3(1.9, 3.2, 0.2), Vector3(-side * 0.95, 0, 0), dark)
		_doors.append(hinge)
	# Remnant logo on the flanks.
	for side: float in [-1.0, 1.0]:
		var logo := Label3D.new()
		logo.text = "LUMEN\nCUSTODY"
		logo.font_size = 64
		logo.pixel_size = 0.012
		logo.modulate = Art.NEON_MAGENTA
		logo.position = Vector3(side * 1.95, 1.6, -1.2)
		logo.rotation.y = side * PI / 2.0
		add_child(logo)
	for x: float in [-1.85, 1.85]:
		for z: float in [-5.0, -1.0, 2.6, 5.2]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, -0.8, z)
			add_child(pivot)
			var wheel := Art.cylinder(pivot, 0.9, 0.7, Vector3.ZERO, dark, 10)
			wheel.rotation.z = PI / 2.0
			_wheels.append(pivot)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF_WIDTH * 2.0, 3.6, HALF_LENGTH * 2.0)
	shape.shape = box
	shape.position = Vector3(0, 0.6, 0)
	add_child(shape)
