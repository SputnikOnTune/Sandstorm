class_name ChromeLock
extends Enemy
## One of the Strongbox's chrome locks (docs/zone2.md, Chrome Scar): a heavy
## clamp with a magenta core, riding on the hauler at `offset` (its local
## space). The auto-gun's job: chrome plating shrugs off most of a steam blast
## or a rocket (special_damage_factor, set by the mission).

var box: Strongbox
var offset: Vector3 = Vector3.ZERO
## Which way the lock's core faces (its local -Z), in the hauler's space.
var facing: Vector3 = Vector3.BACK

var _core: StandardMaterial3D


func _build() -> void:
	var chrome := _material(Strongbox.CHROME, 0.3, 0.45)
	_core = Art.neon(Art.NEON_MAGENTA, 3.0)
	Art.box(self, Vector3(1.3, 1.3, 0.6), Vector3.ZERO, chrome)
	Art.box(self, Vector3(0.6, 0.6, 0.2), Vector3(0, 0, -0.38), _core)
	for y: float in [-0.75, 0.75]:
		Art.box(self, Vector3(1.6, 0.25, 0.5), Vector3(0, y, 0.1), chrome)
	_add_box_collision(Vector3(1.4, 1.6, 0.8), Vector3.ZERO)
	_follow()


func _physics_process(delta: float) -> void:
	super(delta)
	_follow()


func _follow() -> void:
	if box == null or not is_instance_valid(box):
		return
	global_transform = box.global_transform * Transform3D(Basis.looking_at(facing), offset)
	velocity = box.velocity


func _on_destroyed() -> void:
	spawn_debris(5, 0.8)
	visible = false
	collision_layer = 0
	if box != null and is_instance_valid(box):
		box._on_lock_broken(self)
