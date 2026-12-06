class_name ClanBuggy
extends RaiderBike
## A Rustcradle clan buggy on the Slag Run (zone 2): rides like a raider bike
## (flanks you and swipes), but it's a heavier open buggy with a roll cage, and
## its swipe is meant to shove you into the slag. Orange clan paint, not Hinge's red.


func _build() -> void:
	var paint := _material(Color("c9782a"), 0.8, 0.2)
	var rust := _material(Art.RUST)
	var dark := _material(Art.OIL)
	Art.box(self, Vector3(1.8, 0.5, 3.0), Vector3(0, -0.1, 0), paint)            # tub
	Art.box(self, Vector3(1.6, 0.3, 0.8), Vector3(0, 0.2, -1.2), rust)           # bonnet
	Art.box(self, Vector3(0.5, 0.7, 0.5), Vector3(0, 0.55, 0.3), dark)           # driver
	Art.box(self, Vector3(0.4, 0.4, 0.4), Vector3(0, 1.1, 0.3), rust)            # helmet
	for x: float in [-0.8, 0.8]:                                                  # roll cage
		Art.box(self, Vector3(0.1, 1.2, 0.1), Vector3(x, 0.7, 0.9), dark)
	Art.box(self, Vector3(1.7, 0.1, 0.1), Vector3(0, 1.3, 0.9), dark)
	Art.box(self, Vector3(1.9, 0.5, 0.3), Vector3(0, -0.1, -1.7), rust)          # push bar
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			var w := Art.cylinder(self, 0.45, 0.35, Vector3(x, -0.45, z), dark, 8)
			w.rotation.z = PI / 2.0
	_add_box_collision(Vector3(2.0, 1.4, 3.2), Vector3(0, 0.2, 0))
	Sfx.loop("engine_high", self, -6.0, 1.1)
	ram_threshold = 4.0
	ram_damage_factor = 2.0
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)
