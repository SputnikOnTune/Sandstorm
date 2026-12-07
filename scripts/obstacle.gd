class_name Obstacle
extends Node3D
## Dropped by escort trucks. Origin on the road surface.
## "wreck":  a solid scrap pile; hitting it fast hurts.
## "spikes": a spike strip across the lane; driving over it hurts.
## "oil":    a slick; the car loses grip and steering for a moment.

@export_enum("wreck", "spikes", "oil") var kind: String = "spikes"
@export var lifetime: float = 25.0

var car: Car
var _used: bool = false


func _ready() -> void:
	add_to_group("obstacles")
	match kind:
		"wreck":
			_build_wreck()
		"spikes":
			_build_spikes()
		_:
			_build_oil()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if car == null or car.is_wrecked:
		return
	var local := global_transform.affine_inverse() * car.model.global_position
	if absf(local.y) > 2.5:
		return   # Jumping over it is fine.
	var flat := Vector2(local.x, local.z).length()
	if car.has_spiked_plough() and kind != "oil" and not _used:
		var reach := 3.8 if kind == "wreck" else 1.8
		if (kind == "wreck" and flat < reach) or (kind == "spikes" and absf(local.x) < 3.3 and absf(local.z) < reach):
			_smash()
			return
	match kind:
		"spikes":
			if not _used and absf(local.x) < 3.3 and absf(local.z) < 1.6:
				_used = true
				car.take_damage(8.0, "spikes")
		"oil":
			if flat < 3.5:
				car.oil_timer = 1.6
		"wreck":
			if not _used and flat < 3.0 and car.get_speed() > 8.0:
				_used = true
				car.take_damage(8.0, "wreck")


## The spiked plough goes straight through: the obstacle flies apart, no damage.
func _smash() -> void:
	_used = true
	Sfx.play("ram", global_position, 0.0, 0.8)
	for c in get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 0
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.4, 0.05, 1.4), 0.15)
	tween.tween_callback(queue_free)


func _build_wreck() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.4, 2.4)
	shape.shape = box
	shape.position = Vector3(0, 0.7, 0)
	body.add_child(shape)
	add_child(body)
	var rust := Art.mat(Art.RUST)
	Art.box(body, Vector3(2.4, 1.0, 2.0), Vector3(0, 0.5, 0), rust).rotation.y = 0.4
	Art.box(body, Vector3(1.4, 0.8, 1.2), Vector3(0.3, 1.2, 0.2), Art.mat(Art.RUSTBORN_RED)).rotation.y = -0.3
	var wheel := Art.cylinder(body, 0.6, 0.4, Vector3(-1.0, 0.6, 0.9), Art.mat(Art.OIL), 8)
	wheel.rotation.z = PI / 2.0


func _build_spikes() -> void:
	Art.box(self, Vector3(6.6, 0.12, 0.9), Vector3(0, 0.06, 0), Art.mat(Art.OIL))
	var metal := Art.mat(Art.BRASS.darkened(0.3), 0.5, 0.7)
	var x := -3.0
	while x <= 3.0:
		Art.cone(self, 0.14, 0.5, Vector3(x, 0.35, 0), metal)
		x += 0.6


func _build_oil() -> void:
	var slick := Art.mat(Color(0.05, 0.04, 0.05), 0.08, 0.4)
	var mesh := Art.cylinder(self, 3.5, 0.04, Vector3(0, 0.05, 0), slick, 12)
	mesh.scale = Vector3(1.0, 1.0, 0.7)
