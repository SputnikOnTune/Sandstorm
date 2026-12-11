class_name ClanCutter
extends SiphonRaider
## A Rustcradle clan cutter on Chrome Scar's way back (docs/zone2.md): drives
## like a siphon raider, but instead of a hose it clamps a cutting torch to the
## Remnant hauler's hull and burns through it. Orange clan paint, a gas bottle
## and a torch arm. A hard hit (a ram or the steam blast) knocks it off.


func _build() -> void:
	ram_threshold = 3.0
	ram_damage_factor = 2.0
	var paint := _material(Color("c9782a"), 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	Art.box(self, Vector3(1.9, 0.6, 3.4), Vector3(0, -0.1, 0), paint)              # body
	Art.box(self, Vector3(1.4, 0.6, 1.0), Vector3(0, 0.45, -0.4), dark)            # seat / roll bar
	for x: float in [-0.35, 0.35]:                                                  # gas bottles
		Art.cylinder(self, 0.3, 1.3, Vector3(x, 0.75, 1.0), _material(Color("5a6a5a"), 0.6, 0.3), 8)
	Art.box(self, Vector3(1.6, 0.15, 0.15), Vector3(0, 1.0, 0.2), rust)            # torch arm
	Art.box(self, Vector3(0.3, 0.3, 0.3), Vector3(0, 1.0, 0.2), Art.neon(Color(1.0, 0.55, 0.15), 2.5))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.1, 1.1]:
			var wheel := Art.cylinder(self, 0.5, 0.4, Vector3(x, -0.5, z), dark, 8)
			wheel.rotation.z = PI / 2.0
	Art.box(self, Vector3(1.9, 0.5, 0.3), Vector3(0, -0.1, -1.8), rust)            # push bar
	_add_box_collision(Vector3(2.0, 1.4, 3.6), Vector3(0, 0.1, 0))
	# The torch cable (SiphonRaider draws it while latched), glowing hot.
	_hose = MeshInstance3D.new()
	var hose_mesh := BoxMesh.new()
	hose_mesh.size = Vector3.ONE
	hose_mesh.material = Art.neon(Color(1.0, 0.55, 0.15), 3.0)
	_hose.mesh = hose_mesh
	_hose.top_level = true
	_hose.visible = false
	add_child(_hose)
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)
