extends Node3D
## Builds a hand-placed xianxia (cultivation fantasy) realm from primitive meshes.
##
## Everything here uses EXPLICIT, authored coordinates — this is a hand-placed
## level, just expressed in code instead of clicked into the editor. Tweak the
## numbers in _build_realm() to reshape the world.

# --- Xianxia palette ------------------------------------------------------
const JADE   := Color(0.37, 0.68, 0.49)   # immortal jade
const STONE  := Color(0.55, 0.55, 0.58)   # weathered rock
const ROOF   := Color(0.45, 0.10, 0.12)   # cinnabar-lacquered tile
const WOOD   := Color(0.30, 0.18, 0.12)   # dark timber
const GOLD   := Color(0.83, 0.69, 0.22)   # gilded trim
const SPIRIT := Color(0.45, 0.85, 1.0)    # qi / spirit energy (glows)
const LANTERN := Color(1.0, 0.45, 0.25)   # lantern flame (glows)


func _ready() -> void:
	_build_realm()


# ---------------------------------------------------------------------------
# Mesh helpers — each returns the spawned MeshInstance3D so callers can adjust.
# ---------------------------------------------------------------------------

func _material(color: Color, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission_energy
	return m


func _box(pos: Vector3, size: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _material(color, glow)
	add_child(mi)
	return mi


func _cylinder(pos: Vector3, radius: float, height: float, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _material(color, glow)
	add_child(mi)
	return mi


func _pyramid_roof(pos: Vector3, base: float, height: float, color: Color) -> MeshInstance3D:
	# A 4-sided sloped roof using a cone with 4 radial segments reads as a tiled roof.
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = base
	mesh.height = height
	mesh.radial_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = deg_to_rad(45.0)  # square the roof to the building
	mi.material_override = _material(color, 0.0)
	add_child(mi)
	return mi


# ---------------------------------------------------------------------------
# The authored layout. All positions are fixed and intentional.
# ---------------------------------------------------------------------------

func _build_realm() -> void:
	# Central floating island (the sect's main platform).
	_box(Vector3(0, 0, 0), Vector3(24, 1.2, 24), JADE)
	_box(Vector3(0, -2.5, 0), Vector3(18, 4, 18), STONE)        # rocky underside
	_box(Vector3(0, -6, 0), Vector3(10, 4, 10), STONE)          # tapering point

	# The grand pagoda at the centre — three stacked tiers.
	_build_pagoda(Vector3(0, 0.6, -4))

	# A ring of stone meditation pillars around the courtyard.
	_build_pillar_ring(Vector3(0, 0.6, 4), 8.0, 8)

	# Glowing spirit pool — a sunken disc of qi energy.
	_cylinder(Vector3(0, 0.7, 6), 2.2, 0.3, SPIRIT, 2.5)

	# Floating satellite islands at hand-chosen offsets and heights.
	_build_floating_island(Vector3(-22, 4, -6), 6.0)
	_build_floating_island(Vector3(20, -3, 8), 5.0)
	_build_floating_island(Vector3(8, 9, -20), 4.0)

	# Hanging lanterns lining the approach. See TODO below — you implement this.
	_place_lantern_path()


func _build_pagoda(base_pos: Vector3) -> void:
	var tiers := 3
	for i in tiers:
		var w := 6.0 - float(i) * 1.4
		var y := base_pos.y + float(i) * 3.0
		_box(Vector3(base_pos.x, y + 1.2, base_pos.z), Vector3(w, 2.4, w), WOOD)
		_pyramid_roof(Vector3(base_pos.x, y + 3.0, base_pos.z), w * 0.85, 1.6, ROOF)
	# A glowing finial crowning the pagoda.
	_cylinder(Vector3(base_pos.x, base_pos.y + float(tiers) * 3.0 + 1.0, base_pos.z),
		0.25, 1.5, GOLD, 1.2)


func _build_pillar_ring(center: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := TAU * float(i) / float(count)
		var pos := center + Vector3(cos(a) * radius, 1.6, sin(a) * radius)
		_cylinder(pos, 0.4, 3.2, STONE)
		_box(pos + Vector3(0, 1.8, 0), Vector3(1.0, 0.4, 1.0), GOLD, 0.4)  # capstone


func _build_floating_island(pos: Vector3, size: float) -> void:
	_box(pos, Vector3(size, 1.0, size), JADE)
	_box(pos + Vector3(0, -size * 0.4, 0), Vector3(size * 0.6, size * 0.8, size * 0.6), STONE)


# ---------------------------------------------------------------------------
# TODO (your contribution) — see the message in chat.
# ---------------------------------------------------------------------------

func _place_lantern_path() -> void:
	# Place a line of glowing lanterns leading up to the pagoda.
	#
	# A lantern = a small glowing cylinder hung beneath a short post. Use the
	# helpers above:  _cylinder(pos, radius, height, LANTERN, glow_energy)
	# and optionally _box(...) for the post.
	#
	# Design choices that are YOURS to make:
	#   - How many lanterns, and how far apart?
	#   - A straight avenue, or curved/staggered for a more organic feel?
	#   - Should both sides of the path be lined, or just one?
	#   - How bright (glow energy) — subtle guide-lights or blazing beacons?
	#
	# Suggested span: from about z = +12 (entrance) toward z = -2 (pagoda steps),
	# roughly along x = -2 and x = +2 for a two-sided avenue.
	pass
