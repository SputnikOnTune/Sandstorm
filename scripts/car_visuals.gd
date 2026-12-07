class_name CarVisuals
extends Node3D
## The player buggy's look: a code-built low-poly model that moves like a car.
## - Body on a spring: pitches when accelerating/braking, rolls in turns,
##   bounces on landings. Wheels spin with speed; the front wheels steer.
## - Dust from the rear wheels, steam from the exhaust stacks, a cyan neon
##   flame on boost, smoke and sparks when the armour is low.
## - Upgrades show on the car (armour plates, gun, exhaust stacks, boiler,
##   cargo racks).
## Origin = the physics ball's centre; the ground is 1 m below.

const WHEEL_RADIUS := 0.5
const STEER_ANGLE := 0.45
## Up to 10 small crates: 4 in the bed's corners, 2 in the middle, 4 on the rack shelf.
const CRATE_SIZE := Vector3(0.36, 0.3, 0.34)
const CRATE_SPOTS: Array[Vector3] = [
	Vector3(-0.42, 0.21, 1.15), Vector3(0.42, 0.21, 1.15),
	Vector3(-0.42, 0.21, 1.65), Vector3(0.42, 0.21, 1.65),
	Vector3(0.0, 0.21, 1.15), Vector3(0.0, 0.21, 1.65),       # bed middle (cargo racks)
	Vector3(-0.24, 0.65, 1.2), Vector3(0.24, 0.65, 1.2),     # on the rack shelf
	Vector3(-0.24, 0.65, 1.64), Vector3(0.24, 0.65, 1.64),
]
const WOOD := Color("8a6a3e")
const STEAM := Color(0.92, 0.9, 0.85)

var turret: Node3D
var muzzle: Node3D

var _body: Node3D               # pitches / rolls / bounces
var _upgrade_parts: Node3D       # rebuilt by set_upgrade_look()
var _gun_parts: Node3D           # gun upgrades, on the turret (rebuilt too)
var _front_wheels: Array[Node3D] = []   # steer (yaw)
var _wheel_spin: Array[Node3D] = []     # spin (around X)
var _crates: Array[MeshInstance3D] = []
var _rust: StandardMaterial3D
var _dark: StandardMaterial3D
var _brass: StandardMaterial3D
var _copper: StandardMaterial3D

var _dust: Array[CPUParticles3D] = []
var _steam: Array[CPUParticles3D] = []
var _flames: Array[MeshInstance3D] = []
var _smoke: CPUParticles3D
var _sparks: CPUParticles3D

var _pitch := 0.0
var _pitch_vel := 0.0
var _roll := 0.0
var _roll_vel := 0.0
var _bounce := 0.0
var _bounce_vel := 0.0
var _prev_speed := 0.0
var _prev_vy := 0.0
var _was_on_ground := true
var _time := 0.0


func _ready() -> void:
	_rust = Art.mat(Art.RUST, 0.85, 0.3)
	_dark = Art.mat(Art.OIL, 0.9)
	_brass = Art.mat(Art.BRASS, 0.35, 0.8)
	_copper = Art.mat(Art.COPPER, 0.45, 0.7)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_build_body()
	_build_wheels()
	_build_effects()
	_upgrade_parts = Node3D.new()
	_upgrade_parts.name = "UpgradeParts"
	_body.add_child(_upgrade_parts)
	_gun_parts = Node3D.new()
	_gun_parts.name = "GunParts"
	turret.add_child(_gun_parts)


# --- Animation ------------------------------------------------------------------

## Called every physics frame by the Car.
func animate(delta: float, forward_speed: float, steer: float, on_ground: bool,
		vertical_speed: float, boosting: bool, health_share: float, wrecked: bool) -> void:
	_time += delta
	# Wheels: spin with speed, front ones steer.
	for w in _wheel_spin:
		w.rotation.x -= forward_speed / WHEEL_RADIUS * delta
	for w in _front_wheels:
		w.rotation.y = lerp_angle(w.rotation.y, -steer * STEER_ANGLE, clampf(10.0 * delta, 0.0, 1.0))

	# Body springs: nose up when accelerating, down when braking; roll out of turns; bounce on landing.
	var long_accel := (forward_speed - _prev_speed) / maxf(delta, 0.001)
	_prev_speed = forward_speed
	var target_pitch := clampf(long_accel * 0.006, -0.1, 0.1) if on_ground else 0.0
	var target_roll := clampf(steer * absf(forward_speed) * 0.004, -0.12, 0.12) if on_ground else 0.0
	if on_ground and not _was_on_ground and _prev_vy < -3.0:
		_bounce_vel -= absf(_prev_vy) * 0.12
	_was_on_ground = on_ground
	_prev_vy = vertical_speed
	_pitch_vel += ((target_pitch - _pitch) * 90.0 - _pitch_vel * 12.0) * delta
	_pitch += _pitch_vel * delta
	_roll_vel += ((target_roll - _roll) * 90.0 - _roll_vel * 12.0) * delta
	_roll += _roll_vel * delta
	_bounce_vel += (-_bounce * 140.0 - _bounce_vel * 10.0) * delta
	_bounce = clampf(_bounce + _bounce_vel * delta, -0.35, 0.25)
	var idle_shake := 0.012 * sin(_time * 40.0) if absf(forward_speed) > 1.0 and on_ground and not wrecked else 0.0
	_body.position.y = _bounce + idle_shake
	_body.rotation = Vector3(_pitch, 0.0, _roll)

	# Effects.
	var dusty := on_ground and absf(forward_speed) > 6.0 and not wrecked
	for d in _dust:
		d.emitting = dusty
		d.speed_scale = clampf(absf(forward_speed) / 25.0, 0.5, 1.6)
	for s in _steam:
		s.emitting = not wrecked
		s.speed_scale = 2.5 if boosting else 0.8
	for f in _flames:
		f.visible = boosting and not wrecked
		if f.visible:
			f.scale = Vector3.ONE * (0.8 + 0.4 * absf(sin(_time * 37.0 + f.position.x * 5.0)))
	_smoke.emitting = health_share < 0.4 or wrecked
	_smoke.speed_scale = 1.5 if wrecked else clampf((0.4 - health_share) / 0.4 + 0.5, 0.5, 1.5)
	_sparks.emitting = health_share < 0.2 and not wrecked and absf(forward_speed) > 3.0


# --- Cargo ----------------------------------------------------------------------

## Show `count` crates on the back (4, up to 10 with cargo racks).
func set_crates(count: int) -> void:
	for c in _crates:
		c.queue_free()
	_crates.clear()
	var wood := Art.mat(WOOD, 0.9)
	for i in mini(count, CRATE_SPOTS.size()):
		var crate := Art.box(_body, CRATE_SIZE, CRATE_SPOTS[i], wood)
		crate.rotation.y = randf_range(-0.12, 0.12)
		Art.box(crate, CRATE_SIZE + Vector3(0.02, -0.25, 0.02), Vector3(0, 0.07, 0), _brass)   # strap
		_crates.append(crate)


## Remove one crate and scatter splinters (moving with `velocity`).
func break_crate(velocity: Vector3) -> void:
	if _crates.is_empty():
		return
	var crate: MeshInstance3D = _crates.pop_back()
	var at := crate.global_position
	crate.queue_free()
	Sfx.play("crate_break", at)
	var scene := get_tree().current_scene
	for i in 5:
		var piece := RigidBody3D.new()
		piece.collision_layer = 2
		piece.collision_mask = 1
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.35, 0.08, 0.15)
		shape.shape = box
		piece.add_child(shape)
		Art.box(piece, box.size, Vector3.ZERO, Art.mat(WOOD))
		scene.add_child(piece)
		piece.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3))
		piece.linear_velocity = velocity * 0.8
		piece.apply_central_impulse(Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)) * 0.2)
		get_tree().create_timer(2.5).timeout.connect(piece.queue_free)


# --- Upgrades ---------------------------------------------------------------------

## Rebuild the parts that show the upgrades. `levels`: upgrade id -> level;
## `special`: the equipped special weapon ("steam" boiler or "rockets" pod).
func set_upgrade_look(levels: Dictionary, special: String = "steam", trophies: Array[String] = [], model: String = "old") -> void:
	for c in _upgrade_parts.get_children() + _gun_parts.get_children():
		c.queue_free()
	for spin in _wheel_spin:
		for c in spin.get_children():
			if c.name == "HubBlades":
				c.queue_free()
	var p := _upgrade_parts
	var armour := int(levels.get("armour", 0))
	var engine := int(levels.get("engine", 0))
	var gun := int(levels.get("gun", 0))
	var steam := int(levels.get("steam", 0))
	var racks := int(levels.get("racks", 0))

	# Armour: riveted side plates, then bonnet plate, then spiked skirts.
	if armour >= 1:
		for x: float in [-1.0, 1.0]:
			Art.box(p, Vector3(0.08, 0.42, 2.6), Vector3(x, -0.12, -0.1), _rust)
			_rivets(p, Vector3(x * 1.05, -0.12, -0.1), 2.6, 5)
	if armour >= 2:
		var plate := Art.box(p, Vector3(1.7, 0.08, 1.3), Vector3(0, 0.27, -1.2), _dark)
		plate.rotation.x = -0.18
		_rivets(p, Vector3(0, 0.33, -1.2), 1.0, 3, true)
	if armour >= 3:
		for x: float in [-1.08, 1.08]:
			for z: float in [-0.9, -0.1, 0.7]:
				var spike := Art.cone(p, 0.09, 0.4, Vector3(x, -0.2, z), _brass)
				spike.rotation.z = -signf(x) * PI / 2.0

	# Engine: extra exhaust stacks, then a supercharger on the bonnet.
	for i in mini(engine, 2):
		for x: float in [-0.85, 0.85]:
			Art.cylinder(p, 0.1, 0.8, Vector3(x, 0.45, 1.15 - i * 0.3), _copper, 6)
	if engine >= 3:
		Art.box(p, Vector3(0.6, 0.35, 0.7), Vector3(0, 0.45, -1.0), _brass)          # blower
		Art.box(p, Vector3(0.5, 0.18, 0.25), Vector3(0, 0.7, -1.1), _dark)           # intake

	# Gun: longer barrel, then twin barrels, then an ammo drum and a neon sight.
	var g := _gun_parts
	if gun >= 1:
		var brake := Art.cylinder(g, 0.14, 0.25, Vector3(0, 0.05, -1.55), _brass, 6)   # muzzle brake
		brake.rotation.x = PI / 2.0
	if gun >= 2:
		var b2 := Art.cylinder(g, 0.08, 1.4, Vector3(0.22, 0.05, -0.7), _dark, 6)      # twin barrel
		b2.rotation.x = PI / 2.0
	if gun >= 3:
		var drum := Art.cylinder(g, 0.25, 0.3, Vector3(-0.35, 0.05, 0.05), _brass, 8)  # ammo drum
		drum.rotation.z = PI / 2.0
		Art.box(g, Vector3(0.08, 0.08, 0.3), Vector3(0, 0.28, -0.3), Art.neon(Art.NEON_CYAN, 3.0))   # neon sight

	# Rocket launcher: a pod of four tubes on the roll cage (more brass per special level).
	if special == "rockets":
		var pod := Node3D.new()
		pod.position = Vector3(0.55, 1.2, -0.1)
		p.add_child(pod)
		Art.box(pod, Vector3(0.62, 0.5, 0.9), Vector3.ZERO, _dark)
		for x: float in [-0.14, 0.14]:
			for y: float in [-0.12, 0.12]:
				var tube := Art.cylinder(pod, 0.1, 0.95, Vector3(x, y, 0.0), _rust, 8)
				tube.rotation.x = PI / 2.0
				var tip := Art.cone(pod, 0.08, 0.2, Vector3(x, y, -0.55), Art.mat(Art.RUSTBORN_RED))
				tip.rotation.x = -PI / 2.0
		Art.box(pod, Vector3(0.66, 0.08, 0.94), Vector3(0, 0.29, 0), _brass)
		if steam >= 2:
			Art.box(pod, Vector3(0.68, 0.06, 0.2), Vector3(0, 0, 0.3), _brass)
		if steam >= 3:
			Art.box(pod, Vector3(0.05, 0.05, 0.6), Vector3(0.33, 0.2, 0), Art.neon(Art.NEON_MAGENTA, 2.5))
	# Steam blast: the boiler behind the seat grows; level 3 gets a glowing gauge.
	if special == "steam" and steam >= 1:
		var r := 0.22 + 0.06 * steam
		var boiler := Art.cylinder(p, r, 0.9, Vector3(0, 0.45, 0.85), _copper, 10)
		boiler.rotation.z = PI / 2.0
		for x: float in [-0.3, 0.3]:
			var band := Art.cylinder(p, r + 0.02, 0.06, Vector3(x, 0.45, 0.85), _brass, 10)
			band.rotation.z = PI / 2.0
		if steam >= 3:
			Art.cylinder(p, 0.1, 0.04, Vector3(0, 0.45 + r, 0.85), Art.neon(Art.NEON_MAGENTA, 2.5), 8)

	if model == "boilerback":
		_boilerback_parts(p, int(levels.get("spikes", 0)), int(levels.get("boiler", 0)))

	# Trophy: Old Mother's skull on the bonnet (for beating Gearjaw).
	if trophies.has("old_mother"):
		var bone := Art.mat(Color("e6dcc0"), 0.8)
		var skull := Art.lumpy_sphere(p, 0.24, 0.42, Vector3(0, 0.5, -1.72), bone)
		Art.box(skull, Vector3(0.3, 0.12, 0.2), Vector3(0, -0.2, -0.05), bone)             # jaw
		for x: float in [-0.09, 0.09]:
			Art.box(skull, Vector3(0.08, 0.08, 0.05), Vector3(x, 0.02, -0.2), Art.neon(Art.NEON_MAGENTA, 2.0))   # glowing eyes
			var horn := Art.cone(skull, 0.06, 0.3, Vector3(x * 2.2, 0.16, 0), Art.mat(Art.BRASS, 0.4, 0.8))
			horn.rotation.z = -signf(x) * 0.7

	# Cargo racks: a brass frame over the bed for extra crates.
	if racks >= 1:
		for x: float in [-0.7, 0.7]:
			for z: float in [1.0, 1.85]:
				Art.box(p, Vector3(0.06, 0.6, 0.06), Vector3(x, 0.55, z), _brass)
			Art.box(p, Vector3(0.06, 0.06, 0.95), Vector3(x, 0.86, 1.42), _brass)
		Art.box(p, Vector3(1.46, 0.05, 0.9), Vector3(0, 0.47, 1.42), Art.mat(WOOD.darkened(0.2)))


## The Boilerback (built at Rustcradle): the old buggy inside an iron frame, Old
## Mother's brass boiler across the tail, copper pipes to the stacks, and the
## spikes: a ram plough (level 1), hub blades on the wheels (2), a spiked plough (3).
## The boiler upgrade adds pressure bands and, at level 3, a glowing gauge.
func _boilerback_parts(p: Node3D, spikes: int, boiler: int) -> void:
	var iron := Art.mat(Color("3a3430"), 0.75, 0.5)
	# Iron frame rails along the sides, and a raised tail deck.
	for x: float in [-1.12, 1.12]:
		Art.box(p, Vector3(0.14, 0.3, 4.6), Vector3(x, -0.05, 0.25), iron)
		_rivets(p, Vector3(x * 1.03, -0.05, 0.25), 4.4, 7)
	Art.box(p, Vector3(2.1, 0.16, 0.9), Vector3(0, 0.0, 2.45), iron)
	# Old Mother's boiler, across the tail.
	var boiler_r := 0.42
	var tank := Art.cylinder(p, boiler_r, 1.9, Vector3(0, 0.5, 2.45), _brass, 12)
	tank.rotation.z = PI / 2.0
	for x: float in [-0.95, 0.95]:
		var cap := Art.cylinder(p, boiler_r * 0.7, 0.12, Vector3(x, 0.5, 2.45), _copper, 10)
		cap.rotation.z = PI / 2.0
	for i in 1 + boiler:
		var band := Art.cylinder(p, boiler_r + 0.03, 0.07, Vector3(-0.6 + i * (1.2 / maxf(boiler, 1)), 0.5, 2.45), _dark, 12)
		band.rotation.z = PI / 2.0
	for x: float in [-0.85, 0.85]:   # pipes up to the stacks
		var pipe := Art.cylinder(p, 0.07, 0.9, Vector3(x, 0.75, 2.0), _copper, 6)
		pipe.rotation.x = 0.9
	Art.cylinder(p, 0.12, 0.2, Vector3(0.3, 0.98, 2.45), _copper, 8)   # valve
	if boiler >= 3:
		Art.cylinder(p, 0.13, 0.05, Vector3(-0.3, 0.95, 2.45), Art.neon(Art.NEON_CYAN, 3.0), 10)   # gauge
	if spikes <= 0:
		return
	# Ram plough: a wide iron wedge in front of the old ram, studded with spikes.
	var plough := Art.box(p, Vector3(2.5, 0.6, 0.3), Vector3(0, -0.25, -2.3), iron)
	plough.rotation.x = 0.35
	var count := 5 if spikes < 3 else 7
	var spike_len := 0.6 if spikes < 3 else 0.85
	for i in count:
		var x := -1.1 + 2.2 * i / (count - 1)
		var spike := Art.cone(p, 0.12, spike_len, Vector3(x, -0.2, -2.5 - spike_len * 0.4), _brass)
		spike.rotation.x = -PI / 2.0
	if spikes >= 3:
		for x: float in [-1.3, 1.3]:   # side horns on the spiked plough
			var horn := Art.cone(p, 0.15, 0.9, Vector3(x, -0.1, -2.2), _brass)
			horn.rotation = Vector3(-PI / 2.0, 0, -signf(x) * 0.6)
	if spikes >= 2:
		# Hub blades: three-bladed spikes on every wheel hub (they spin with the wheels).
		for spin in _wheel_spin:
			var side := signf(spin.get_parent().position.x)
			var blades := Node3D.new()
			blades.name = "HubBlades"
			spin.add_child(blades)
			for k in 3:
				var blade := Art.cone(blades, 0.07, 0.55, Vector3(side * 0.3, 0, 0), _brass)
				blade.rotation = Vector3(k * TAU / 3.0, 0, -side * PI / 2.0)


func _rivets(parent: Node3D, center: Vector3, length: float, count: int, across: bool = false) -> void:
	for i in count:
		var t := (i + 0.5) / count - 0.5
		var pos := center + (Vector3(t * length, 0, 0) if across else Vector3(0, 0.12, t * length))
		var rivet := Art.cylinder(parent, 0.04, 0.04, pos, _brass, 6)
		if not across:
			rivet.rotation.z = PI / 2.0


# --- Building ---------------------------------------------------------------------

## The base buggy: rust tub, wedge bonnet, roll cage, driver, ram, lights, stacks, spare wheel.
func _build_body() -> void:
	var b := _body
	Art.box(b, Vector3(1.9, 0.45, 3.9), Vector3(0, -0.25, 0), _rust)                   # lower tub
	var bonnet := Art.box(b, Vector3(1.75, 0.32, 1.5), Vector3(0, 0.08, -1.2), _rust)   # wedge bonnet
	bonnet.rotation.x = -0.18
	Art.box(b, Vector3(1.8, 0.06, 2.6), Vector3(0, -0.5, 0), Art.neon(Art.NEON_CYAN, 3.0))   # neon underglow strip
	Art.box(b, Vector3(1.6, 0.12, 1.0), Vector3(0, -0.0, 1.4), Art.mat(WOOD.darkened(0.35)))  # cargo bed floor

	# Driver: seat, body, helmet with brass goggles.
	Art.box(b, Vector3(0.6, 0.45, 0.55), Vector3(0, 0.15, 0.25), _dark)
	Art.box(b, Vector3(0.5, 0.45, 0.4), Vector3(0, 0.5, 0.2), Art.mat(Color("5a4636")))
	Art.lumpy_sphere(b, 0.22, 0.4, Vector3(0, 0.88, 0.15), _dark)
	Art.box(b, Vector3(0.36, 0.08, 0.08), Vector3(0, 0.9, -0.05), _brass)

	# Roll cage: two hoops and top rails.
	for z: float in [-0.45, 0.75]:
		for x: float in [-0.72, 0.72]:
			Art.cylinder(b, 0.05, 1.05, Vector3(x, 0.45, z), _dark, 6)
		Art.box(b, Vector3(1.5, 0.08, 0.08), Vector3(0, 0.97, z), _dark)
	for x: float in [-0.72, 0.72]:
		Art.box(b, Vector3(0.08, 0.08, 1.25), Vector3(x, 0.97, 0.15), _dark)

	# Front: riveted ram with spikes, headlights.
	Art.box(b, Vector3(2.15, 0.45, 0.25), Vector3(0, -0.2, -2.05), _brass)
	for x: float in [-0.7, 0.0, 0.7]:
		var spike := Art.cone(b, 0.12, 0.5, Vector3(x, -0.2, -2.35), _rust)
		spike.rotation.x = -PI / 2.0
	for x: float in [-0.6, 0.6]:
		var lamp := Art.cylinder(b, 0.13, 0.12, Vector3(x, 0.15, -1.98), _brass, 8)
		lamp.rotation.x = PI / 2.0
		var glass := Art.cylinder(b, 0.1, 0.04, Vector3(x, 0.15, -2.05), Art.neon(Color(1.0, 0.85, 0.5), 2.0), 8)
		glass.rotation.x = PI / 2.0

	# Back: two brass exhaust stacks, spare wheel.
	for x: float in [-0.85, 0.85]:
		Art.cylinder(b, 0.12, 1.1, Vector3(x, 0.5, 1.5), _brass, 6)
	var spare := Art.cylinder(b, 0.42, 0.22, Vector3(0, 0.3, 2.05), _dark, 10)
	spare.rotation.x = PI / 2.0
	var spare_hub := Art.cylinder(b, 0.15, 0.24, Vector3(0, 0.3, 2.05), _brass, 6)
	spare_hub.rotation.x = PI / 2.0

	# Turret on the roll cage.
	turret = Node3D.new()
	turret.name = "Turret"
	turret.position = Vector3(0, 1.1, 0.25)
	# The turret sits on the frame, not the sprung body: it shouldn't wobble when aiming.
	add_child(turret)
	Art.cylinder(turret, 0.32, 0.25, Vector3.ZERO, _brass, 8)
	var barrel := Art.cylinder(turret, 0.09, 1.4, Vector3(0, 0.05, -0.7), _dark, 6)
	barrel.rotation.x = PI / 2.0
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0.05, -1.45)
	turret.add_child(muzzle)


func _build_wheels() -> void:
	for z: float in [-1.3, 1.3]:
		for x: float in [-1.08, 1.08]:
			var pivot := Node3D.new()        # steers (front only)
			pivot.position = Vector3(x, -0.5, z)
			add_child(pivot)
			var spin := Node3D.new()         # spins around X
			pivot.add_child(spin)
			var tyre := Art.cylinder(spin, WHEEL_RADIUS, 0.42, Vector3.ZERO, _dark, 10)
			tyre.rotation.z = PI / 2.0
			var hub := Art.cylinder(spin, 0.2, 0.44, Vector3.ZERO, _brass, 6)
			hub.rotation.z = PI / 2.0
			# Two spokes on the outside so the spin is visible.
			for a: float in [0.0, PI / 2.0]:
				var spoke := Art.box(spin, Vector3(0.05, 0.75, 0.1), Vector3(signf(x) * 0.22, 0, 0), _rust)
				spoke.rotation.x = a
			_wheel_spin.append(spin)
			if z < 0.0:
				_front_wheels.append(pivot)


func _build_effects() -> void:
	# Dust behind the rear wheels (world space, so it trails behind).
	for x: float in [-1.0, 1.0]:
		var d := _particles(Art.SAND.lightened(0.1), 0.18, 20, 0.7)
		d.position = Vector3(x, -0.9, 1.5)
		d.direction = Vector3(0, 0.6, 1)
		d.spread = 30.0
		d.initial_velocity_min = 1.5
		d.initial_velocity_max = 3.5
		d.gravity = Vector3(0, 0.6, 0)
		d.scale_amount_max = 1.6
		add_child(d)
		_dust.append(d)
	# Steam from the stacks, and a neon boost flame.
	for x: float in [-0.85, 0.85]:
		var s := _particles(STEAM, 0.09, 8, 0.7)
		s.position = Vector3(x, 1.1, 1.5)
		s.direction = Vector3(0, 1, 0.4)
		s.spread = 15.0
		s.initial_velocity_min = 1.0
		s.initial_velocity_max = 2.0
		s.gravity = Vector3(0, 0.8, 0)
		s.scale_amount_max = 1.6
		_body.add_child(s)
		_steam.append(s)
		var flame_mat := Art.neon(Art.NEON_CYAN, 4.0)
		flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var flame := Art.cone(_body, 0.16, 0.6, Vector3(x, 1.35, 1.55), flame_mat)
		flame.rotation.x = 0.4
		flame.visible = false
		_flames.append(flame)
	# Damage: dark smoke from the bonnet, then sparks.
	_smoke = _particles(Color(0.18, 0.16, 0.15), 0.16, 14, 1.2)
	_smoke.position = Vector3(0, 0.3, -1.2)
	_smoke.direction = Vector3(0, 1, 0.3)
	_smoke.initial_velocity_min = 1.0
	_smoke.initial_velocity_max = 2.5
	_smoke.gravity = Vector3(0, 1.0, 0)
	_smoke.scale_amount_max = 2.0
	_body.add_child(_smoke)
	var spark_mat := Art.neon(Color(1.0, 0.6, 0.2), 4.0)
	_sparks = _particles(Color(1.0, 0.6, 0.2), 0.05, 16, 0.4, spark_mat)
	_sparks.position = Vector3(0, -0.5, 0.5)
	_sparks.direction = Vector3(0, 0.5, 1)
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 3.0
	_sparks.initial_velocity_max = 6.0
	_sparks.gravity = Vector3(0, -9.0, 0)
	add_child(_sparks)


func _particles(color: Color, size: float, amount: int, lifetime: float, material: Material = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emitting = false
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = material if material != null else Art.mat(color, 1.0)
	p.mesh = mesh
	p.scale_amount_min = 1.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.6))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = fade
	return p
