class_name TargetDummy
extends AnimatableBody3D
## Prototype enemy. "bike": a Rustborn raider bike driving in a loop.
## "barrels": a static stack of scrap barrels. Both respawn after being wrecked.

signal destroyed(target: TargetDummy)

@export_enum("bike", "barrels") var kind: String = "bike"
@export var max_health: float = 30.0
@export var loop_radius: float = 0.0
@export var loop_speed: float = 0.0     ## Radians per second; negative = clockwise.
@export var respawn_time: float = 5.0
@export var scrap_value: int = 5

var health: float

var _home: Vector3
var _angle: float = 0.0
var _alive: bool = true
var _flash: float = 0.0
var _flashing: bool = false
var _materials: Array[StandardMaterial3D] = []
var _respawn_timer: Timer


func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	_home = global_position
	_angle = randf() * TAU
	_respawn_timer = Timer.new()
	_respawn_timer.one_shot = true
	_respawn_timer.timeout.connect(_respawn)
	add_child(_respawn_timer)
	if kind == "bike":
		_build_bike()
	else:
		_build_barrels()


func is_alive() -> bool:
	return _alive


func take_hit(amount: float, _at: Vector3) -> void:
	if not _alive:
		return
	health -= amount
	_flash = 0.08
	if health <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
	_set_flash(_flash > 0.0)

	if not _alive or loop_radius <= 0.0 or is_zero_approx(loop_speed):
		return
	_angle += loop_speed * delta
	var pos := _home + Vector3(cos(_angle), 0.0, sin(_angle)) * loop_radius
	var heading := Vector3(-sin(_angle), 0.0, cos(_angle)) * signf(loop_speed)
	global_transform = Transform3D(Basis.looking_at(heading), pos)


func _set_flash(on: bool) -> void:
	if on == _flashing:
		return
	_flashing = on
	for m in _materials:
		m.emission = Color(1.0, 0.8, 0.5) if on else Color.BLACK


func _die() -> void:
	_alive = false
	destroyed.emit(self)
	_spawn_debris()
	visible = false
	collision_layer = 0
	_respawn_timer.start(respawn_time)


func _respawn() -> void:
	health = max_health
	_alive = true
	visible = true
	collision_layer = 1


func _spawn_debris() -> void:
	var scene := get_tree().current_scene
	for i in 6:
		var piece := RigidBody3D.new()
		piece.collision_layer = 2   # Debris never blocks the car or the gun.
		piece.collision_mask = 1
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(0.4, 0.3, 0.5)
		shape.shape = box_shape
		piece.add_child(shape)
		var color := Art.RUST if i % 2 == 0 else Art.RUSTBORN_RED
		Art.box(piece, box_shape.size, Vector3.ZERO, Art.mat(color))
		scene.add_child(piece)
		piece.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.5, 0.5))
		piece.apply_central_impulse(Vector3(randf_range(-4, 4), randf_range(5, 9), randf_range(-4, 4)))
		piece.apply_torque_impulse(Vector3(randf(), randf(), randf()) * 2.0)
		get_tree().create_timer(3.0).timeout.connect(piece.queue_free)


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
func _build_bike() -> void:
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


## Stack of scrap barrels. Origin 0.6 m above ground.
func _build_barrels() -> void:
	var rust := _material(Art.RUST)
	var brass := _material(Art.BRASS, 0.4, 0.7)
	var red := _material(Art.RUSTBORN_RED)
	Art.cylinder(self, 0.45, 1.2, Vector3(-0.5, 0, -0.3), rust)
	Art.cylinder(self, 0.45, 1.2, Vector3(0.5, 0, -0.3), red)
	Art.cylinder(self, 0.45, 1.2, Vector3(0, 0, 0.5), brass)
	_add_box_collision(Vector3(2.0, 1.2, 2.0), Vector3.ZERO)
