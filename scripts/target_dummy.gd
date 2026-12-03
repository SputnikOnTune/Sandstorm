class_name TargetDummy
extends Enemy
## Test-arena target. "bike": a Rustborn raider bike driving in a loop.
## "barrels": a static stack of scrap barrels. Both respawn after being wrecked.

@export_enum("bike", "barrels") var kind: String = "bike"
@export var loop_radius: float = 0.0
@export var loop_speed: float = 0.0     ## Radians per second; negative = clockwise.
@export var respawn_time: float = 5.0

var _home: Vector3
var _angle: float = 0.0
var _respawn_timer: Timer


func _build() -> void:
	_home = global_position
	_angle = randf() * TAU
	_respawn_timer = Timer.new()
	_respawn_timer.one_shot = true
	_respawn_timer.timeout.connect(_respawn)
	add_child(_respawn_timer)
	if kind == "bike":
		_build_bike_visual()
	else:
		_build_barrels()


func _physics_process(delta: float) -> void:
	super(delta)
	if not _alive or loop_radius <= 0.0 or is_zero_approx(loop_speed):
		velocity = Vector3.ZERO
		return
	_angle += loop_speed * delta
	var pos := _home + Vector3(cos(_angle), 0.0, sin(_angle)) * loop_radius
	var heading := Vector3(-sin(_angle), 0.0, cos(_angle)) * signf(loop_speed)
	velocity = heading * absf(loop_speed) * loop_radius
	global_transform = Transform3D(Basis.looking_at(heading), pos)


func _on_destroyed() -> void:
	super()
	_respawn_timer.start(respawn_time)


func _respawn() -> void:
	health = max_health
	_alive = true
	visible = true
	collision_layer = 1


## Stack of scrap barrels. Origin 0.6 m above ground.
func _build_barrels() -> void:
	var rust := _material(Art.RUST)
	var brass := _material(Art.BRASS, 0.4, 0.7)
	var red := _material(Art.RUSTBORN_RED)
	Art.cylinder(self, 0.45, 1.2, Vector3(-0.5, 0, -0.3), rust)
	Art.cylinder(self, 0.45, 1.2, Vector3(0.5, 0, -0.3), red)
	Art.cylinder(self, 0.45, 1.2, Vector3(0, 0, 0.5), brass)
	_add_box_collision(Vector3(2.0, 1.2, 2.0), Vector3.ZERO)
