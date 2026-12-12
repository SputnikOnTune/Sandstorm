class_name Enemy
extends AnimatableBody3D
## Base for everything the player can shoot or ram: health, hit flash,
## destruction, scrap value. Subclasses build their look in _build() and
## move themselves; they set `velocity` so ramming can use relative speed.

signal destroyed(enemy: Enemy)

@export var max_health: float = 30.0
@export var scrap_value: int = 5
## Multiplier for auto-gun damage (armoured trucks take less, so ramming matters).
@export var gun_damage_factor: float = 1.0
## Relative speed (m/s) a ram needs to count; <= 0 uses the car's default.
@export var ram_threshold: float = -1.0
## Multiplier for ram damage (light bikes take more).
@export var ram_damage_factor: float = 1.0
## Multiplier for special-weapon damage (steam blast, rockets): chrome locks shrug them off.
@export var special_damage_factor: float = 1.0
## Rockets lock onto this before the gun's target (structures such as relay pylons).
@export var rocket_priority: bool = false
## Size of the wreck fireball (1 = bike or buggy); <= 0 picks one from max_health.
@export var explosion_size: float = -1.0
## Enemies with at least this much health get a health bar over them (bikes don't).
const HEALTH_BAR_MIN_HEALTH := 60.0

var health: float
## World-space velocity this frame (m/s), set by subclasses that move.
var velocity: Vector3 = Vector3.ZERO

var _alive: bool = true
var _flash: float = 0.0
var _flashing: bool = false
var _materials: Array[StandardMaterial3D] = []
var _health_bar: HealthBar
## Gun hits land many times a second: sparks at most this often per enemy.
const SPARK_GAP := 0.12
var _spark_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	_build()
	if max_health >= HEALTH_BAR_MIN_HEALTH:
		_add_health_bar()


func is_alive() -> bool:
	return _alive


func take_hit(amount: float, _at: Vector3) -> void:
	if not _alive:
		return
	health -= amount
	_flash = 0.05
	if _health_bar:
		_health_bar.set_fill(health / max_health)
	if health <= 0.0:
		health = 0.0
		_alive = false
		if _health_bar:
			_health_bar.gone = true
		Sfx.play("explosion", global_position)
		Sfx.stop_loops(self)
		Fx.explosion(_fx_parent(), global_position, wreck_size())
		destroyed.emit(self)
		_on_destroyed()
	else:
		Sfx.play("enemy_hit", global_position)
		if _spark_cooldown <= 0.0:
			_spark_cooldown = SPARK_GAP
			Fx.sparks(_fx_parent(), _at, clampf(amount / 12.0, 0.5, 1.6))


## How big this one goes up: bikes ~0.7, buggies 1, big trucks and rigs up to 2.6.
func wreck_size() -> float:
	if explosion_size > 0.0:
		return explosion_size
	return clampf(sqrt(max_health / 40.0), 0.6, 2.6)


func _fx_parent() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_parent()


func _physics_process(delta: float) -> void:
	if _spark_cooldown > 0.0:
		_spark_cooldown -= delta
	if _flash > 0.0:
		_flash -= delta
	_set_flash(_flash > 0.0)


## A health bar just above the enemy's model, as wide as the model (within limits).
func _add_health_bar() -> void:
	var box := AABB()
	var first := true
	for c in get_children():
		if c is MeshInstance3D:
			var b: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		box = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	_health_bar = HealthBar.new()
	add_child(_health_bar)
	_health_bar.setup(clampf(maxf(box.size.x, box.size.z * 0.4), 1.2, 2.6))
	_health_bar.position = Vector3(0, box.end.y + 0.7, box.get_center().z)


## Override: build meshes and collision shapes.
func _build() -> void:
	pass


## Override for custom behaviour. Default: burst into debris and vanish.
func _on_destroyed() -> void:
	spawn_debris(6, 1.0)
	visible = false
	collision_layer = 0


func spawn_debris(count: int, size_scale: float) -> void:
	var scene := get_tree().current_scene
	for i in count:
		var piece := RigidBody3D.new()
		piece.collision_layer = 2   # Debris never blocks the car or the gun.
		piece.collision_mask = 1
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(0.4, 0.3, 0.5) * size_scale
		shape.shape = box_shape
		piece.add_child(shape)
		var color := Art.RUST if i % 2 == 0 else Art.RUSTBORN_RED
		Art.box(piece, box_shape.size, Vector3.ZERO, Art.mat(color))
		scene.add_child(piece)
		piece.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.5 + randf(), randf_range(-0.5, 0.5))
		piece.linear_velocity = velocity * 0.6
		piece.apply_central_impulse(Vector3(randf_range(-4, 4), randf_range(5, 9), randf_range(-4, 4)) * size_scale)
		piece.apply_torque_impulse(Vector3(randf(), randf(), randf()) * 2.0)
		get_tree().create_timer(3.0).timeout.connect(piece.queue_free)


func _set_flash(on: bool) -> void:
	if on == _flashing:
		return
	_flashing = on
	for m in _materials:
		m.emission = Color(0.45, 0.3, 0.15) if on else Color.BLACK


## A material that flashes when this enemy is hit.
func _material(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := Art.mat(color, roughness, metallic)
	m.emission_enabled = true
	m.emission = Color.BLACK
	_materials.append(m)
	return m


func _add_box_collision(size: Vector3, offset: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = offset
	add_child(shape)


## Rustborn raider bike: red paint, rust, spikes. Origin 0.9 m above ground.
func _build_bike_visual() -> void:
	var red := _material(Art.RUSTBORN_RED, 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	Art.box(self, Vector3(0.6, 0.5, 1.8), Vector3(0, -0.1, 0), red)        # frame
	Art.box(self, Vector3(0.5, 0.8, 0.5), Vector3(0, 0.5, 0.2), dark)       # rider
	Art.box(self, Vector3(0.4, 0.4, 0.4), Vector3(0, 1.1, 0.2), rust)       # helmet
	for z: float in [-0.75, 0.75]:
		var wheel := Art.cylinder(self, 0.4, 0.25, Vector3(0, -0.5, z), dark, 8)
		wheel.rotation.z = PI / 2.0
	for x: float in [-0.35, 0.35]:
		var spike := Art.cone(self, 0.1, 0.6, Vector3(x, 0.0, -1.1), rust)  # front spikes
		spike.rotation.x = -PI / 2.0
	_add_box_collision(Vector3(1.0, 1.6, 2.0), Vector3(0, 0.2, 0))
