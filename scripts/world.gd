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
const BLOSSOM := Color(1.0, 0.72, 0.82)   # cherry-blossom pink
const PLANK  := Color(0.42, 0.27, 0.16)   # bridge timber

# --- Animated elements (populated during _build_realm, driven by _process) --
var _finial: Node3D = null                 # spins slowly atop the pagoda
var _bobbers: Array[Dictionary] = []       # islands that drift up and down
var _flames: Array[Dictionary] = []        # lantern materials that flicker
var _time := 0.0


func _ready() -> void:
	_build_realm()


func _process(delta: float) -> void:
	_time += delta
	if _finial:
		_finial.rotation.y = _time * 0.6
	# Each bobber stores its rest position, a phase offset and an amplitude so
	# the islands rise and fall out of sync — a calmer, more organic motion.
	for b in _bobbers:
		var node: Node3D = b.node
		node.position.y = b.base_y + sin(_time * b.speed + b.phase) * b.amp
	# Lantern flames flicker by nudging emission energy with layered sines —
	# two frequencies per flame keeps the wobble from looking like a clean pulse.
	for f in _flames:
		var mat: StandardMaterial3D = f.mat
		var flicker := sin(_time * 9.0 + f.phase) * 0.25 + sin(_time * 3.3 + f.phase) * 0.15
		mat.emission_energy_multiplier = f.base + flicker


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


# A flat plank walkway from `a` to `b`, with low railings on both sides.
func _bridge(a: Vector3, b: Vector3, width := 2.0) -> void:
	var mid := (a + b) * 0.5
	var span := a.distance_to(b)
	var deck := _box(mid, Vector3(width, 0.2, span), PLANK)
	# Aim the deck's local +Z down the a→b direction, keeping it level.
	deck.look_at(b, Vector3.UP)
	for side in [-width * 0.5, width * 0.5]:
		var rail := _box(mid + Vector3(0, 0.4, 0), Vector3(0.15, 0.8, span), WOOD)
		rail.look_at(b, Vector3.UP)
		rail.position += rail.transform.basis.x * side


# A xianxia gate: two pillars joined by twin cross-beams (a torii silhouette).
func _torii_gate(pos: Vector3, width := 5.0, height := 5.0) -> void:
	for x in [-width * 0.5, width * 0.5]:
		_box(pos + Vector3(x, height * 0.5, 0), Vector3(0.5, height, 0.5), ROOF)
	_box(pos + Vector3(0, height + 0.4, 0), Vector3(width + 1.6, 0.6, 0.7), ROOF)  # upper lintel
	_box(pos + Vector3(0, height - 0.8, 0), Vector3(width + 0.4, 0.4, 0.6), WOOD)  # tie beam
	_cylinder(pos + Vector3(0, height + 1.0, 0), 0.18, 0.8, GOLD, 1.0)             # finial stud


# A stylised blossom tree: a trunk topped with a soft glowing canopy.
func _blossom_tree(pos: Vector3, tree_scale := 1.0) -> void:
	_cylinder(pos + Vector3(0, 1.2 * tree_scale, 0), 0.25 * tree_scale, 2.4 * tree_scale, WOOD)
	var canopy := SphereMesh.new()
	canopy.radius = 1.5 * tree_scale
	canopy.height = 2.6 * tree_scale
	var mi := MeshInstance3D.new()
	mi.mesh = canopy
	mi.position = pos + Vector3(0, 3.2 * tree_scale, 0)
	mi.material_override = _material(BLOSSOM, 0.5)
	add_child(mi)


# A flight of steps climbing toward the pagoda along +Z → -Z.
func _stairs(top: Vector3, steps: int, rise := 0.35, run := 0.7, width := 4.0) -> void:
	for i in steps:
		var y := top.y - float(i) * rise
		var z := top.z + float(i) * run
		_box(Vector3(top.x, y, z), Vector3(width, rise, run), STONE)


# Drifting motes of qi — a particle system seeded across the courtyard.
func _spirit_motes(pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 120
	p.lifetime = 6.0
	p.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(26, 1, 26)
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 25.0
	mat.gravity = Vector3(0, 0.4, 0)         # gentle upward drift, like rising embers
	mat.initial_velocity_min = 0.2
	mat.initial_velocity_max = 0.8
	mat.scale_min = 0.4
	mat.scale_max = 1.0
	p.process_material = mat
	var dot := SphereMesh.new()
	dot.radius = 0.06
	dot.height = 0.12
	dot.material = _material(SPIRIT, 3.0)
	p.draw_pass_1 = dot
	add_child(p)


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

	# Stone stairway climbing from the courtyard up to the pagoda's base.
	_stairs(Vector3(0, 1.0, 0), 6)

	# A torii gate marking the entrance at the south edge of the platform.
	_torii_gate(Vector3(0, 1.2, 11))

	# Blossom trees flanking the courtyard for colour and soft glow.
	_blossom_tree(Vector3(-7, 1.2, 7), 1.1)
	_blossom_tree(Vector3(7, 1.2, 7), 0.9)
	_blossom_tree(Vector3(-9, 1.2, -8), 1.0)
	_blossom_tree(Vector3(9, 1.2, -7), 1.2)

	# Floating satellite islands at hand-chosen offsets and heights. Each one
	# gently bobs (see _register_bobber) so the realm feels suspended in qi.
	_build_floating_island(Vector3(-22, 4, -6), 6.0, 0.0)
	_build_floating_island(Vector3(20, -3, 8), 5.0, 1.7)
	_build_floating_island(Vector3(8, 9, -20), 4.0, 3.4)

	# Rope-and-plank bridges linking the satellites to the main island.
	_bridge(Vector3(-12, 1.0, -4), Vector3(-19, 4.0, -6))
	_bridge(Vector3(11, 1.0, 6), Vector3(17, -2.6, 8))

	# Drifting qi motes filling the air above the courtyard.
	_spirit_motes(Vector3(0, 3, 0))

	# Hanging lanterns lining the approach. See TODO below — you implement this.
	_place_lantern_path()


func _build_pagoda(base_pos: Vector3) -> void:
	var tiers := 3
	for i in tiers:
		var w := 6.0 - float(i) * 1.4
		var y := base_pos.y + float(i) * 3.0
		_box(Vector3(base_pos.x, y + 1.2, base_pos.z), Vector3(w, 2.4, w), WOOD)
		_pyramid_roof(Vector3(base_pos.x, y + 3.0, base_pos.z), w * 0.85, 1.6, ROOF)
	# A glowing finial crowning the pagoda — kept as a member so _process can spin it.
	_finial = _cylinder(Vector3(base_pos.x, base_pos.y + float(tiers) * 3.0 + 1.0, base_pos.z),
		0.25, 1.5, GOLD, 1.2)
	# Wrap radial segments to 6 so the spin is visible (a smooth cylinder looks static).
	(_finial.mesh as CylinderMesh).radial_segments = 6


func _build_pillar_ring(center: Vector3, radius: float, count: int) -> void:
	for i in count:
		var a := TAU * float(i) / float(count)
		var pos := center + Vector3(cos(a) * radius, 1.6, sin(a) * radius)
		_cylinder(pos, 0.4, 3.2, STONE)
		_box(pos + Vector3(0, 1.8, 0), Vector3(1.0, 0.4, 1.0), GOLD, 0.4)  # capstone


func _build_floating_island(pos: Vector3, size: float, phase := 0.0) -> void:
	# Group the cap + underside under one Node3D so we can bob them together.
	var island := Node3D.new()
	island.position = pos
	add_child(island)
	var cap := _box(Vector3.ZERO, Vector3(size, 1.0, size), JADE)
	var root := _box(Vector3(0, -size * 0.4, 0), Vector3(size * 0.6, size * 0.8, size * 0.6), STONE)
	# Reparent the meshes (created as children of self) onto the island node.
	for mi in [cap, root]:
		mi.reparent(island, false)
	_bobbers.append({
		"node": island, "base_y": pos.y, "phase": phase,
		"amp": 0.6, "speed": 0.5,
	})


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
	# A two-sided ceremonial avenue from the torii gate up to the pagoda steps.
	# Lanterns shrink slightly and brighten as they near the pagoda, drawing the
	# eye inward; each flame flickers independently (registered in _flames).
	var count := 7
	var z_start := 10.0
	var z_end := -2.0
	for i in count:
		var t := float(i) / float(count - 1)        # 0 at the gate, 1 at the steps
		var z := lerpf(z_start, z_end, t)
		var lamp_scale := lerpf(1.0, 0.75, t)        # taper toward the pagoda
		var glow := lerpf(1.4, 3.0, t)               # and blaze brighter
		for x in [-2.5, 2.5]:
			_lantern(Vector3(x, 0.6, z), lamp_scale, glow)


# A single hanging lantern: a timber post with a glowing flame slung beneath its arm.
func _lantern(base: Vector3, lamp_scale: float, glow: float) -> void:
	_box(base + Vector3(0, 1.6, 0), Vector3(0.18, 3.2, 0.18), WOOD)              # post
	_box(base + Vector3(0, 3.0, 0), Vector3(0.9, 0.18, 0.18), WOOD)             # cross-arm
	var lamp := _cylinder(base + Vector3(0, 2.5, 0), 0.32 * lamp_scale,
		0.7 * lamp_scale, LANTERN, glow)
	_box(base + Vector3(0, 2.5 + 0.42 * lamp_scale, 0),
		Vector3(0.5 * lamp_scale, 0.12, 0.5 * lamp_scale), GOLD)                # little cap
	# Register the flame so _process can make it flicker. Phase keyed to x+z so
	# no two lanterns pulse in lockstep.
	_flames.append({
		"mat": lamp.material_override, "base": glow,
		"phase": base.x * 1.7 + base.z * 0.9,
	})
