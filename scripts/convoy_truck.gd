class_name ConvoyTruck
extends Enemy
## A Rustborn convoy truck driving along the track.
## "escort": a rear turret that winds up (glows), then fires a dodgeable burst;
##           also drops obstacles (wrecks, spike strips, oil) when you chase it.
## "cargo":  carries the stolen Brass Covenant water pump. Its harpoon shows an
##           aim line, then fires; if it hooks you, it drags you and hurts until
##           you break free with boost.

signal harpoon_hit
signal harpoon_released(broke_free: bool)

enum Attack { IDLE, WINDUP, FIRING }

const HEIGHT := 1.6   # Origin above the road.

@export_enum("escort", "cargo") var kind: String = "escort"
## How far it weaves left and right (m). 0 for Old Mother's train cars, which run on a line.
@export var sway: float = 3.5

@export_group("Escort turret")
@export var turret_range: float = 60.0
@export var turret_windup: float = 1.2
@export var burst_shots: int = 3
@export var bolt_speed: float = 45.0
@export var bolt_damage: float = 3.0

@export_group("Cargo harpoon")
@export var harpoon_range: float = 40.0
@export var harpoon_windup: float = 1.2
@export var hook_speed: float = 50.0
@export var harpoon_pull: float = 30.0
@export var harpoon_damage_per_sec: float = 5.0
@export var boost_to_break: float = 0.5   ## Seconds of boosting needed to break free.

var track: Track
var car: Car
var progress: float = 0.0
var base_lane: float = 0.0
var speed: float = 18.0
var active: bool = false

var attack_state: int = Attack.IDLE
var harpoon_attached: bool = false

var _attack_timer: float = 3.0
var _burst_left: int = 0
var _burst_timer: float = 0.0
var _drop_timer: float = 5.0
var _time: float = 0.0
var _phase: float = 0.0
var _lane: float = 0.0

var _weapon_pivot: Node3D
var _muzzle: Node3D
var _weapon_glow: StandardMaterial3D

var _aim_line: MeshInstance3D
var _cable: MeshInstance3D
var _hook: MeshInstance3D
var _hook_flying: bool = false
var _hook_dir: Vector3
var _hook_travel: float = 0.0
var _break_progress: float = 0.0
var _attached_time: float = 0.0


func _build() -> void:
	Sfx.loop("engine_low", self, -3.0, 0.7 if kind == "cargo" else 0.85)
	_phase = randf() * TAU
	_lane = base_lane
	if kind == "cargo":
		_build_cargo()
	else:
		_build_escort()
	_aim_line = _line_mesh(Art.neon(Color(1.0, 0.15, 0.1), 3.0))
	_cable = _line_mesh(Art.mat(Art.OIL, 0.6, 0.6))
	_hook = MeshInstance3D.new()
	var hook_mesh := CylinderMesh.new()
	hook_mesh.top_radius = 0.0
	hook_mesh.bottom_radius = 0.35
	hook_mesh.height = 0.9
	hook_mesh.radial_segments = 4
	hook_mesh.material = Art.mat(Art.BRASS, 0.4, 0.8)
	_hook.mesh = hook_mesh
	_hook.top_level = true
	_hook.visible = false
	add_child(_hook)
	if track != null:
		global_transform = track.transform_at(progress, _lane, HEIGHT)


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null:
		return
	_time += delta
	var old := global_position
	if _alive:
		if active:
			progress += speed * delta
		_lane = base_lane + sin(_time * 0.35 + _phase) * sway
	else:
		# The wreck rolls to the roadside and stops.
		speed = move_toward(speed, 0.0, 10.0 * delta)
		progress += speed * delta
		var side := signf(base_lane) if base_lane != 0.0 else 1.0
		_lane = move_toward(_lane, side * (track.width_at(progress) * 0.5 - 2.5), 4.0 * delta)
	global_transform = track.transform_at(progress, _lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO

	var can_attack := _alive and active and car != null and not car.is_wrecked and car.controls_enabled
	if can_attack:
		if kind == "escort":
			_escort_attacks(delta)
		else:
			_cargo_attacks(delta)
	elif attack_state != Attack.IDLE and not harpoon_attached:
		_reset_attack(2.0)
	_update_harpoon(delta)


func _on_destroyed() -> void:
	spawn_debris(10, 1.6)
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.6)
	_weapon_glow.emission_energy_multiplier = 0.0
	_aim_line.visible = false
	_release_harpoon(false)
	var smoke := CPUParticles3D.new()
	smoke.amount = 24
	smoke.lifetime = 2.5
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 4.0
	smoke.gravity = Vector3(0, 1.0, 0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.5
	var puff := SphereMesh.new()
	puff.radius = 0.6
	puff.height = 1.2
	puff.radial_segments = 6
	puff.rings = 3
	puff.material = Art.mat(Color(0.15, 0.13, 0.12))
	smoke.mesh = puff
	smoke.position = Vector3(0, 1.5, -2.5)
	add_child(smoke)


# --- Escort: turret + obstacles --------------------------------------------

func _escort_attacks(delta: float) -> void:
	var to_player := car.model.global_position - global_position
	var dist := to_player.length()
	var behind := to_player.dot(-global_basis.z) < 0.0

	_drop_timer -= delta
	if _drop_timer <= 0.0 and behind and dist < 110.0:
		_drop_timer = randf_range(7.0, 10.0)
		_drop_obstacle()

	match attack_state:
		Attack.IDLE:
			_aim_weapon(global_position + global_basis.z * 10.0, delta)   # rest: pointing back
			_attack_timer -= delta
			if _attack_timer <= 0.0 and behind and dist < turret_range:
				attack_state = Attack.WINDUP
				_attack_timer = turret_windup
		Attack.WINDUP:
			_aim_weapon(car.model.global_position, delta)
			_attack_timer -= delta
			_weapon_glow.emission_energy_multiplier = (1.0 - _attack_timer / turret_windup) * 8.0
			if _attack_timer <= 0.0:
				attack_state = Attack.FIRING
				_burst_left = burst_shots
				_burst_timer = 0.0
		Attack.FIRING:
			_aim_weapon(car.model.global_position, delta)
			_burst_timer -= delta
			if _burst_timer <= 0.0:
				_burst_timer = 0.15
				_burst_left -= 1
				_fire_bolt()
				if _burst_left <= 0:
					_reset_attack(randf_range(3.5, 5.5))


func _fire_bolt() -> void:
	Sfx.play("bolt_fire", _muzzle.global_position)
	var bolt := Bolt.new()
	bolt.car = car
	bolt.damage = bolt_damage
	get_tree().current_scene.add_child(bolt)
	# Aimed where the car is now (no lead), so steering sideways dodges it.
	bolt.launch(_muzzle.global_position, car.model.global_position, bolt_speed)


func _drop_obstacle() -> void:
	Sfx.play("obstacle_drop", global_position)
	var obstacle := Obstacle.new()
	obstacle.kind = ["wreck", "spikes", "oil"][randi() % 3]
	obstacle.car = car
	get_tree().current_scene.add_child(obstacle)
	obstacle.global_transform = track.transform_at(progress - 7.0, _lane, 0.0)


# --- Cargo: harpoon --------------------------------------------------------

func _cargo_attacks(delta: float) -> void:
	if harpoon_attached or _hook_flying:
		return
	var to_player := car.model.global_position - global_position
	var dist := to_player.length()
	var behind := to_player.dot(-global_basis.z) < 0.0
	match attack_state:
		Attack.IDLE:
			_aim_weapon(global_position + global_basis.z * 10.0, delta)
			_aim_line.visible = false
			_attack_timer -= delta
			if _attack_timer <= 0.0 and behind and dist < harpoon_range:
				attack_state = Attack.WINDUP
				_attack_timer = harpoon_windup
		Attack.WINDUP:
			_aim_weapon(car.model.global_position, delta)
			_place_line(_aim_line, _muzzle.global_position, car.model.global_position, 0.12)
			_attack_timer -= delta
			_weapon_glow.emission_energy_multiplier = (1.0 - _attack_timer / harpoon_windup) * 8.0
			if _attack_timer <= 0.0:
				_aim_line.visible = false
				attack_state = Attack.FIRING
				_hook_flying = true
				_hook_travel = 0.0
				_hook_dir = (car.model.global_position - _muzzle.global_position).normalized()
				_hook.global_position = _muzzle.global_position
				_hook.visible = true
				Sfx.play("harpoon_fire", _muzzle.global_position)


func _update_harpoon(delta: float) -> void:
	if _hook_flying:
		var step := _hook_dir * hook_speed * delta
		var from := _hook.global_position
		var to := from + step
		_hook_travel += step.length()
		_hook.global_transform = Transform3D(Basis.looking_at(_hook_dir) * Basis(Vector3.RIGHT, -PI / 2.0), to)
		_place_line(_cable, _muzzle.global_position, to, 0.08)
		var c := car.model.global_position
		if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) < 2.2 and not car.is_wrecked:
			_hook_flying = false
			harpoon_attached = true
			_break_progress = 0.0
			_attached_time = 0.0
			Sfx.play("harpoon_hit", c)
			harpoon_hit.emit()
		elif _hook_travel > harpoon_range * 1.3 or not _alive:
			_release_harpoon(false)
	elif harpoon_attached:
		_attached_time += delta
		var target := car.model.global_position
		_hook.global_position = target + Vector3.UP * 0.8
		_place_line(_cable, _muzzle.global_position, target + Vector3.UP * 0.8, 0.08)
		var pull := global_position - target
		pull.y = 0.0
		car.external_accel += pull.normalized() * harpoon_pull
		car.take_damage(harpoon_damage_per_sec * delta, "harpoon")
		if car.is_boosting:
			_break_progress += delta
		if _break_progress >= boost_to_break:
			_release_harpoon(true)
		elif _attached_time > 6.0 or not _alive or car.is_wrecked:
			_release_harpoon(false)


func _release_harpoon(broke_free: bool) -> void:
	var was_attached := harpoon_attached
	harpoon_attached = false
	_hook_flying = false
	_hook.visible = false
	_cable.visible = false
	_reset_attack(5.0)
	if was_attached:
		if broke_free:
			Sfx.play("harpoon_break", car.model.global_position)
		harpoon_released.emit(broke_free)


# --- Shared ----------------------------------------------------------------

func _reset_attack(cooldown: float) -> void:
	attack_state = Attack.IDLE
	_attack_timer = cooldown
	_weapon_glow.emission_energy_multiplier = 0.0
	_aim_line.visible = false


func _aim_weapon(target: Vector3, delta: float) -> void:
	var local := global_basis.inverse() * (target - _weapon_pivot.global_position)
	var desired := atan2(-local.x, -local.z)
	_weapon_pivot.rotation.y = lerp_angle(_weapon_pivot.rotation.y, desired, clampf(8.0 * delta, 0.0, 1.0))


func _line_mesh(material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.top_level = true
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _place_line(mi: MeshInstance3D, from: Vector3, to: Vector3, thickness: float) -> void:
	var d := to - from
	var l := d.length()
	if l < 0.05:
		mi.visible = false
		return
	mi.visible = true
	var basis := Basis.looking_at(d / l) * Basis.from_scale(Vector3(thickness, thickness, l))
	mi.global_transform = Transform3D(basis, (from + to) * 0.5)


func _weapon(pivot_pos: Vector3, body_color: Color, barrel_len: float) -> void:
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = pivot_pos
	_weapon_pivot.rotation.y = PI   # rest: pointing backwards
	add_child(_weapon_pivot)
	Art.cylinder(_weapon_pivot, 0.55, 0.5, Vector3.ZERO, _material(body_color, 0.4, 0.8), 8)
	var barrel := Art.cylinder(_weapon_pivot, 0.16, barrel_len, Vector3(0, 0.25, -barrel_len * 0.5), _material(Art.OIL), 6)
	barrel.rotation.x = PI / 2.0
	_weapon_glow = Art.neon(Color(1.0, 0.45, 0.1), 0.0)
	Art.box(_weapon_pivot, Vector3(0.45, 0.45, 0.3), Vector3(0, 0.25, -barrel_len), _weapon_glow)
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.25, -barrel_len - 0.3)
	_weapon_pivot.add_child(_muzzle)


func _wheels(xs: Array[float], zs: Array[float]) -> void:
	var dark := _material(Art.OIL)
	for x in xs:
		for z in zs:
			var wheel := Art.cylinder(self, 0.8, 0.6, Vector3(x, -0.8, z), dark, 8)
			wheel.rotation.z = PI / 2.0


## Rustborn escort truck: red cab, rusty bed, spiked bumper, rear turret.
func _build_escort() -> void:
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	var rust := _material(Art.RUST)
	Art.box(self, Vector3(3.0, 2.2, 2.6), Vector3(0, 0.5, -2.6), red)
	Art.box(self, Vector3(3.0, 1.4, 5.0), Vector3(0, 0.1, 1.2), rust)
	Art.box(self, Vector3(2.6, 0.6, 0.5), Vector3(0, 0.7, -3.9), _material(Art.OIL))   # windscreen slit
	for x: float in [-1.0, 0.0, 1.0]:
		var spike := Art.cone(self, 0.18, 0.9, Vector3(x, -0.2, -4.3), rust)
		spike.rotation.x = -PI / 2.0
	_wheels([-1.55, 1.55], [-2.6, 0.6, 2.8])
	_weapon(Vector3(0, 1.1, 2.8), Art.BRASS, 1.6)
	_add_box_collision(Vector3(3.2, 3.0, 8.6), Vector3(0, 0.4, 0))


## Cargo truck carrying the stolen brass water pump; harpoon launcher at the back.
func _build_cargo() -> void:
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	var rust := _material(Art.RUST)
	var brass := _material(Art.BRASS, 0.35, 0.85)
	var copper := _material(Art.COPPER, 0.45, 0.7)
	Art.box(self, Vector3(3.4, 2.6, 2.8), Vector3(0, 0.6, -3.6), red)
	Art.box(self, Vector3(3.4, 0.6, 7.0), Vector3(0, -0.2, 1.4), rust)
	var pump := Art.cylinder(self, 1.1, 4.5, Vector3(0, 1.2, 1.0), brass, 10)
	pump.rotation.x = PI / 2.0
	for z: float in [-0.5, 1.0, 2.5]:
		Art.cylinder(self, 0.18, 1.4, Vector3(0.6, 2.4, z), copper, 6)   # pipes
	Art.box(self, Vector3(3.6, 0.5, 0.5), Vector3(0, -0.4, -5.0), rust)  # bumper
	_wheels([-1.75, 1.75], [-3.6, -0.6, 1.6, 3.8])
	_weapon(Vector3(0, 0.9, 4.6), Art.COPPER, 1.2)
	_add_box_collision(Vector3(3.6, 3.4, 10.4), Vector3(0, 0.5, 0))
