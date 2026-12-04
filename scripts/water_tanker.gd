class_name WaterTanker
extends AnimatableBody3D
## The Brass Covenant water tanker you escort to Static Mile. Drives the road
## on its own at a steady speed and waits for the player: if you fall far
## behind or race far ahead, it slows down (and is exposed to the raiders).
## Not an enemy: the auto-gun ignores it and rams don't hurt it.

signal destroyed

const HEIGHT := 1.7
const BASE_SPEED := 19.0
const WAIT_GAP := 45.0        ## Metres between tanker and player before it starts slowing.
const SLOW_SPEED_BEHIND := 7.0
const SLOW_SPEED_AHEAD := 9.0

@export var max_health: float = 300.0

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var active: bool = false
var health: float
var speed: float = BASE_SPEED
var velocity: Vector3 = Vector3.ZERO
## "" while driving normally, "behind" if waiting for a player who fell back,
## "ahead" if the player raced off.
var waiting_for: String = ""

var _alive: bool = true
var _flash: float = 0.0
var _materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	health = max_health
	_build()
	Sfx.loop("engine_low", self, -2.0, 0.6)
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func is_alive() -> bool:
	return _alive


func health_fraction() -> float:
	return health / max_health


## World positions where siphon raiders latch on (left / right side).
func side_point(side: float) -> Vector3:
	return global_transform * Vector3(side * 1.9, 0.4, 1.0)


func take_damage(amount: float) -> void:
	if not _alive:
		return
	health = maxf(health - amount, 0.0)
	if amount >= 1.0:
		_flash = 0.06
		Sfx.play("enemy_hit", global_position, 4.0, 0.7)
	if health <= 0.0:
		_alive = false
		_wreck()
		destroyed.emit()


func _physics_process(delta: float) -> void:
	_flash -= delta
	for m in _materials:
		m.emission = Color(0.5, 0.25, 0.1) if _flash > 0.0 else Color.BLACK
	if track == null:
		return
	var old := global_position
	if _alive and active and car != null:
		var gap := progress - track.closest_offset(car.model.global_position)   # > 0: tanker ahead
		var target := BASE_SPEED
		waiting_for = ""
		if gap > WAIT_GAP:
			target = lerpf(BASE_SPEED, SLOW_SPEED_BEHIND, clampf((gap - WAIT_GAP) / 60.0, 0.0, 1.0))
			waiting_for = "behind"
		elif gap < -WAIT_GAP:
			target = lerpf(BASE_SPEED, SLOW_SPEED_AHEAD, clampf((-gap - WAIT_GAP) / 60.0, 0.0, 1.0))
			waiting_for = "ahead"
		speed = move_toward(speed, target, 6.0 * delta)
		progress += speed * delta
	elif not _alive:
		speed = move_toward(speed, 0.0, 8.0 * delta)
		progress += speed * delta
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO


func _wreck() -> void:
	Sfx.play("explosion_big", global_position)
	Sfx.stop_loops(self)
	for m in _materials:
		m.albedo_color = m.albedo_color.darkened(0.6)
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
	smoke.position = Vector3(0, 2.0, 0)
	add_child(smoke)


func _material(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var m := Art.mat(color, roughness, metallic)
	m.emission_enabled = true
	m.emission = Color.BLACK
	_materials.append(m)
	return m


## Brass Covenant tanker: copper cab, a big brass water tank with gauge rings,
## a glass sight-gauge showing the water (the only cool colour on it).
func _build() -> void:
	var copper := _material(Art.COPPER, 0.45, 0.7)
	var brass := _material(Art.BRASS, 0.35, 0.85)
	var dark := _material(Art.OIL)
	Art.box(self, Vector3(3.0, 2.4, 2.6), Vector3(0, 0.5, -4.2), copper)          # cab
	Art.box(self, Vector3(2.6, 0.6, 0.4), Vector3(0, 1.0, -5.5), dark)            # windscreen
	Art.box(self, Vector3(3.2, 0.5, 8.6), Vector3(0, -0.6, 0.8), dark)            # chassis
	var tank := Art.cylinder(self, 1.6, 7.6, Vector3(0, 1.0, 1.0), brass, 12)
	tank.rotation.x = PI / 2.0
	for z: float in [-1.8, 1.0, 3.8]:
		var ring := Art.cylinder(self, 1.68, 0.25, Vector3(0, 1.0, z), copper, 12)
		ring.rotation.x = PI / 2.0
	var gauge := Art.box(self, Vector3(0.25, 1.6, 0.25), Vector3(1.62, 1.0, 1.0), Art.neon(Color("4fa3c7"), 1.5))
	gauge.name = "SightGauge"
	Art.cylinder(self, 0.18, 1.2, Vector3(0.7, 2.9, -1.0), copper, 6)             # steam stack
	for x: float in [-1.55, 1.55]:
		for z: float in [-4.2, -0.8, 2.0, 4.2]:
			var wheel := Art.cylinder(self, 0.85, 0.6, Vector3(x, -0.85, z), dark, 8)
			wheel.rotation.z = PI / 2.0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 3.6, 11.6)
	shape.shape = box
	shape.position = Vector3(0, 0.6, 0)
	add_child(shape)
