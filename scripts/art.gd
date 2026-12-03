class_name Art
extends RefCounted
## Shared palette (see docs/art-style.md) and helpers that build low-poly
## placeholder meshes in code, so the prototype needs no imported assets.

# Base
const SAND := Color("c9a66b")
const RUST := Color("8b4513")
const OIL := Color("2b2420")
const SKY := Color("d8b48a")
# Steampunk metals
const BRASS := Color("b5a642")
const COPPER := Color("b87333")
# Neon accents (keep under ~10% of the screen)
const NEON_MAGENTA := Color("ff2e88")
const NEON_CYAN := Color("00e5ff")
# Faction cue: Rustborn red paint
const RUSTBORN_RED := Color("a3322a")


static func mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func neon(color: Color, energy: float = 2.5) -> StandardMaterial3D:
	var m := mat(color, 0.4)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return _add(parent, mesh, pos)


static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segments: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mesh.material = material
	return _add(parent, mesh, pos)


static func cone(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 5
	mesh.rings = 1
	mesh.material = material
	return _add(parent, mesh, pos)


static func lumpy_sphere(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = material
	return _add(parent, mesh, pos)


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi
