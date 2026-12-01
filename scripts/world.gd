extends Node3D
## Builds the Forest chunk: floating land held up by living trunks, limbs and vines over the void.

const ChunkScript := preload("res://scripts/chunk.gd")
const BranchScript := preload("res://scripts/breakable_branch.gd")

const GRASS := Color(0.43, 0.7, 0.26)
const GRASS_LIGHT := Color(0.6, 0.8, 0.3)
const EARTH := Color(0.44, 0.31, 0.2)
const BARK := Color(0.47, 0.33, 0.22)
const BARK_DARK := Color(0.33, 0.24, 0.17)
const MOSS := Color(0.34, 0.56, 0.26)
const LEAF := Color(0.32, 0.62, 0.27)
const LEAF_LIGHT := Color(0.55, 0.76, 0.3)
const VINE := Color(0.3, 0.52, 0.22)

var chunks := {}            ## name -> chunk node
var camp_point := Vector3.ZERO
var way_down := Vector3.ZERO
var lookout := Vector3.ZERO
var rng := RandomNumberGenerator.new()


func build() -> void:
	rng.seed = 7
	# --- Land chunks: name, center (top surface), radius, unstable ---
	_chunk("camp", Vector3(0, 30, 0), 11.0, false)
	_chunk("high grove", Vector3(26, 37, -6), 8.0, false)
	_chunk("low grove", Vector3(-30, 24, -20), 10.0, false)
	_chunk("meadow", Vector3(4, 26, -42), 13.0, false)
	_chunk("pond", Vector3(34, 21, -38), 9.0, true)
	_chunk("step west", Vector3(-11, 21, -64), 4.8, true)
	_chunk("step east", Vector3(13, 19, -67), 4.2, true)
	_chunk("den", Vector3(0, 14, -92), 15.0, false)

	camp_point = Vector3(4.5, 30.3, 5.5)
	way_down = Vector3(2, 14.0, -101)

	# --- Trunks that hold the chunks up and grow through them ---
	_trunk(Vector3(-5, -60, 5), 122.0, 2.1, Vector3(0.02, 0, 0))        # camp tree, climbable to the lookout
	_trunk(Vector3(3, -50, -3), 70.0, 1.6, Vector3(-0.05, 0, 0.03))
	_trunk(Vector3(27, -50, -5), 80.0, 1.7, Vector3(0, 0, 0))
	_trunk(Vector3(31, -40, -9), 112.0, 2.6, Vector3(0.0, 0, 0.04))      # high grove giant
	_trunk(Vector3(-29, -50, -18), 68.0, 1.8, Vector3(0.04, 0, 0))
	_trunk(Vector3(-36, -50, -24), 110.0, 2.4, Vector3(0, 0, 0))         # crawler trunk
	_trunk(Vector3(6, -50, -40), 70.0, 2.2, Vector3(0, 0, 0))
	_trunk(Vector3(-6, -50, -49), 120.0, 2.8, Vector3(0.0, 0, 0.0))      # meadow giant
	_trunk(Vector3(34, -50, -38), 66.0, 1.1, Vector3(0, 0, 0))           # thin stem under the pond: why it wobbles
	_trunk(Vector3(-11, -50, -64), 66.0, 0.8, Vector3(0, 0, 0))
	_trunk(Vector3(13, -50, -67), 64.0, 0.7, Vector3(0, 0, 0))
	_trunk(Vector3(-4, -50, -88), 60.0, 2.6, Vector3(0, 0, 0))
	_trunk(Vector3(10, -50, -97), 110.0, 3.2, Vector3(0, 0, 0))          # den giant
	_trunk(Vector3(-14, -50, -97), 106.0, 2.4, Vector3(0, 0, 0))
	# Trees growing into each other across the shaft (scenery and climbing)
	_trunk(Vector3(-45, -50, -60), 140.0, 3.4, Vector3(0.12, 0, 0))
	_trunk(Vector3(48, -50, -70), 140.0, 3.6, Vector3(-0.14, 0, 0.05))
	_trunk(Vector3(16, -50, 14), 140.0, 3.0, Vector3(0, 0, -0.06))

	# --- Limbs: walkable bridges, the ramp to the high grove, the lookout ---
	_limb(Vector3(7, 30.1, -3), Vector3(19.5, 37.0, -5.5), 0.8)          # camp -> high grove ramp
	_limb(Vector3(2, 30.1, -10.0), Vector3(2.6, 28.8, -16.5), 0.85)        # camp -> meadow bridge
	_limb(Vector3(2.6, 28.8, -16.5), Vector3(3.3, 27.6, -23.0), 0.85, true)  # cracked middle
	_limb(Vector3(3.3, 27.6, -23.0), Vector3(4.0, 26.1, -29.5), 0.85)
	_limb(Vector3(-5, 45.6, 3.0), Vector3(-5, 45.6, -6.0), 0.8)           # lookout limb off the camp tree
	_platform(Vector3(-5, 45.8, -7.5), 2.2)
	lookout = Vector3(-5, 46.2, -7.5)
	_limb(Vector3(-22, 24.1, -26), Vector3(-6, 26.1, -36), 0.75)          # low grove -> meadow
	_limb(Vector3(30, 37.1, -10), Vector3(34, 38.5, -16), 0.6)            # stub for scenery
	_limb(Vector3(-8, 14.1, -104), Vector3(-14, 22, -98), 0.9)            # den: climb out route
	_limb(Vector3(12, 19.1, -84), Vector3(9, 14.1, -88), 0.6)             # step east -> den edge

	# --- Vines hanging under chunks: climbable ---
	for c in chunks.values():
		for i in rng.randi_range(2, 4):
			var a := rng.randf() * TAU
			var r: float = c.radius * rng.randf_range(0.35, 0.8)
			var p: Vector3 = c.center + Vector3(cos(a) * r, -1.0 - c.radius * 0.3, sin(a) * r)
			_vine(p, rng.randf_range(6.0, 14.0))

	# --- Updrafts: rising air for the glider ---
	_updraft(Vector3(0, -10, -68), 5.5, 42.0, 12.0)
	_updraft(Vector3(22, -10, -25), 4.0, 50.0, 11.0)
	_updraft(Vector3(-18, -10, -8), 4.0, 50.0, 10.0)

	_decorate()
	_camp()
	_den()
	_shaft()
	_merge_all()


func _merge_all() -> void:
	var global_nodes: Array = []
	for n in find_children("*", "MeshInstance3D", true, false):
		var p: Node = n.get_parent()
		var movable: Node = null
		while p and p != self:
			if p.get_script() == BranchScript or (p.get_script() == ChunkScript and p.tilting):
				movable = p
				break
			p = p.get_parent()
		if movable or n.has_meta("no_merge"):
			continue
		global_nodes.append(n)
	Toon.merge_static(self, global_nodes)
	for c in chunks.values():
		if c.tilting:
			var ms: Array = []
			for n in c.find_children("*", "MeshInstance3D", true, false):
				if not n.has_meta("no_merge"):
					ms.append(n)
			Toon.merge_static(c, ms)


func _chunk(nm: String, c: Vector3, r: float, unstable: bool) -> void:
	var body: AnimatableBody3D = ChunkScript.new()
	body.setup(c, r, unstable, nm)
	add_child(body)
	G.chunks.append(body)
	chunks[nm] = body
	var sq := Vector3(rng.randf_range(0.92, 1.08), 1, rng.randf_range(0.92, 1.08))
	# Grass slab on top
	var top := Toon.cyl(r, r * 0.96, 1.4, GRASS if not unstable else GRASS_LIGHT.darkened(0.08), 11)
	top.position = Vector3(0, -0.7, 0)
	top.scale = sq
	body.add_child(top)
	# A floating island: a band of earth, then layered rock hanging underneath.
	var soil := Toon.cyl(r * 0.97, r * 0.9, 1.2, EARTH, 11, false)
	soil.position = Vector3(0, -2.0, 0)
	soil.scale = sq
	body.add_child(soil)
	var under := Toon.cyl(r * 0.95, r * 0.22, r * 0.85, STONE, 9)
	under.position = Vector3(0, -1.4 - r * 0.425, 0)
	under.scale = sq
	body.add_child(under)
	var band := Toon.cyl(r * 0.78, r * 0.6, r * 0.18, CREAM, 9, false)
	band.position = Vector3(0, -1.6 - r * 0.3, 0)
	band.scale = sq
	body.add_child(band)
	# Hanging rock spurs under the island.
	for i in 3 + int(r / 4.0):
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.25, 0.6) * r
		var len := rng.randf_range(0.5, 1.0) * r
		var spur := Toon.cyl(r * rng.randf_range(0.14, 0.24), 0.2, len, WALL_DARK if i % 2 else STONE, 6, false)
		spur.position = Vector3(cos(a) * d, -1.4 - len * 0.5 - (1.0 - d / r) * r * 0.3, sin(a) * d)
		body.add_child(spur)
	# Moss curtains over the lip.
	for i in int(r * 0.9):
		var a := rng.randf() * TAU
		var hang := rng.randf_range(1.5, 4.5)
		var curtain := Toon.box(Vector3(rng.randf_range(1.0, 2.6), hang, 0.25), MOSS if i % 2 else VINE, false)
		curtain.position = Vector3(cos(a) * r * 0.97, -1.2 - hang * 0.5, sin(a) * r * 0.97)
		curtain.rotation.y = -a + PI * 0.5
		body.add_child(curtain)
	# Waterfalls spilling off the edge of the bigger islands.
	if r >= 8.0:
		for k in (2 if r >= 12.0 else 1):
			_island_fall(body, r, rng.randf() * TAU)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = r
	shp.height = 1.4
	cs.shape = shp
	cs.position = Vector3(0, -0.7, 0)
	body.add_child(cs)
	var cs2 := CollisionShape3D.new()
	cs2.shape = under.mesh.create_convex_shape()
	cs2.position = under.position
	body.add_child(cs2)
	# Root fringe around the rim
	for i in 7:
		var a := float(i) / 7.0 * TAU + rng.randf() * 0.4
		var rp := Vector3(cos(a) * r * 0.9, -1.2, sin(a) * r * 0.9)
		var root := Toon.cyl(0.25, 0.08, rng.randf_range(2.5, 4.5), BARK_DARK, 5, false)
		Toon.align_between(root, rp + Vector3(0, -rng.randf_range(2.0, 4.0), 0) * 1.0 + rp * 0.08, rp)
		body.add_child(root)


## A stream across an island's top that pours off the edge and falls into the haze.
func _island_fall(body: Node3D, r: float, a: float) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var water := Toon.mat(Color(0.45, 0.82, 0.92), false, false, 0.35)
	var stream := Toon.box(Vector3(1.4, 0.08, r * 0.55), Color(0.45, 0.82, 0.92), false)
	stream.material_override = water
	stream.position = out * r * 0.7 + Vector3(0, 0.03, 0)
	stream.rotation.y = -a + PI * 0.5
	body.add_child(stream)
	var spring := Toon.cyl(1.3, 1.3, 0.1, Color(0.45, 0.82, 0.92), 8, false)
	spring.material_override = water
	spring.position = out * r * 0.42 + Vector3(0, 0.03, 0)
	body.add_child(spring)
	var h := 55.0
	var q := QuadMesh.new()
	q.size = Vector2(1.5, h)
	var fall := MeshInstance3D.new()
	fall.mesh = q
	fall.material_override = _water_mat()
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.set_meta("no_merge", true)
	fall.position = out * (r + 0.4) + Vector3(0, -h * 0.5, 0)
	fall.rotation.y = -a + PI * 0.5
	body.add_child(fall)
	var mist := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	sm.radial_segments = 4
	sm.rings = 2
	mist.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1, 1, 1, 0.22)
	mist.material_override = mm
	mist.amount = 10
	mist.lifetime = 2.2
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.9
	mist.direction = Vector3.DOWN
	mist.gravity = Vector3(0, -0.6, 0)
	mist.initial_velocity_min = 0.3
	mist.initial_velocity_max = 0.9
	mist.position = out * (r + 0.8) + Vector3(0, -1.5, 0)
	body.add_child(mist)


func _trunk(base: Vector3, height: float, radius: float, lean: Vector3) -> void:
	var top := base + Vector3(lean.x * height, height, lean.z * height)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.collision_mask = 0
	add_child(body)
	var mi := Toon.cyl(radius * 0.8, radius, height, BARK, 9)
	Toon.align_between(mi, base, top)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = radius * 0.9
	shp.height = height
	cs.shape = shp
	cs.transform = mi.transform
	body.add_child(cs)
	# A crown of leaves where a trunk ends up in the light.
	if top.y > 55.0:
		for i in 3:
			var leaf := Toon.sphere(radius * rng.randf_range(2.5, 3.5), LEAF if i % 2 == 0 else LEAF_LIGHT, 7, 4)
			leaf.position = top + Vector3(rng.randf_range(-3, 3), rng.randf_range(-2, 2), rng.randf_range(-3, 3))
			leaf.scale = Vector3(1, 0.6, 1)
			add_child(leaf)
	# Moss rings
	for i in 2:
		var h := rng.randf_range(0.2, 0.8)
		var ring := Toon.cyl(radius * 1.02, radius * 1.02, 0.8, MOSS, 9, false)
		ring.transform = mi.transform
		ring.position = base.lerp(top, h)
		add_child(ring)


func _limb(a: Vector3, b: Vector3, radius: float, cracked := false) -> void:
	var body: StaticBody3D
	if cracked:
		body = BranchScript.new()
	else:
		body = StaticBody3D.new()
		body.add_to_group("branch")
	body.collision_layer = G.L_WORLD
	body.collision_mask = 0
	# Shift down so the walkable top of the limb sits at the given points.
	var off := Vector3(0, -radius * 0.9, 0)
	var holder := Node3D.new()
	Toon.align_between(holder, a + off, b + off)
	body.transform = holder.transform
	add_child(body)
	var len := (b - a).length()
	var mi := Toon.cyl(radius * 0.9, radius, len, BARK.lightened(0.15) if cracked else BARK, 8)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = radius
	shp.height = len
	cs.shape = shp
	body.add_child(cs)
	if cracked:
		body.mesh = mi
		body.shape = cs
		for i in 3:
			var notch := Toon.box(Vector3(radius * 2.05, 0.08, 0.3), Color(0.2, 0.13, 0.08))
			notch.position = Vector3(0, (i - 1) * len * 0.22, 0)
			notch.rotation = Vector3(0.3 * (i - 1), rng.randf() * PI, 0)
			mi.add_child(notch)
	# A few leaf tufts
	for i in 2:
		var tuft := Toon.sphere(radius * 1.6, LEAF_LIGHT, 6, 3)
		tuft.position = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4) * len, radius * 1.2)
		tuft.scale = Vector3(1, 0.5, 1)
		body.add_child(tuft)


func _platform(c: Vector3, r: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.add_to_group("branch")
	body.position = c
	add_child(body)
	var mi := Toon.cyl(r, r * 0.7, 0.6, MOSS, 8)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = r
	shp.height = 0.6
	cs.shape = shp
	body.add_child(cs)


func _vine(top: Vector3, length: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	add_child(body)
	var bottom := top + Vector3(0, -length, 0)
	var mi := Toon.cyl(0.12, 0.09, length, VINE, 5)
	Toon.align_between(mi, top, bottom)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.35
	shp.height = length
	cs.shape = shp
	cs.transform = mi.transform
	body.add_child(cs)
	for i in int(length / 2.5):
		var leaf := Toon.sphere(0.3, LEAF_LIGHT, 5, 3, false)
		leaf.position = top + Vector3(rng.randf_range(-0.2, 0.2), -i * 2.5 - 1.0, rng.randf_range(-0.2, 0.2))
		leaf.scale = Vector3(1, 0.4, 1)
		add_child(leaf)


func _updraft(base: Vector3, radius: float, height: float, strength: float) -> void:
	G.updrafts.append({"pos": base, "radius": radius, "height": height, "strength": strength})
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.6)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 1.0, 0.85, 0.55)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	p.material_override = m
	p.amount = 40
	p.lifetime = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius * 0.8
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.5
	p.direction = Vector3.UP
	p.spread = 5.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = height / 4.0 * 0.8
	p.initial_velocity_max = height / 4.0 * 1.2
	p.position = base
	p.preprocess = 4.0
	add_child(p)


func _decorate() -> void:
	# Grass tufts and flowers as multimeshes (cheap on phones).
	var tuft_mesh := CylinderMesh.new()
	tuft_mesh.top_radius = 0.0
	tuft_mesh.bottom_radius = 0.18
	tuft_mesh.height = 0.4
	tuft_mesh.radial_segments = 4
	tuft_mesh.rings = 1
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.12
	flower_mesh.height = 0.24
	flower_mesh.radial_segments = 5
	flower_mesh.rings = 3
	var tufts: Array = []
	var flowers: Array = []
	for c in chunks.values():
		var n := int(c.radius * c.radius * 0.35)
		for i in n:
			var p: Vector3 = c.random_point(0.8) - c.center + Vector3(0, -0.05, 0)
			tufts.append([c, p])
		for i in int(c.radius * 1.2):
			var p: Vector3 = c.random_point(1.0) - c.center + Vector3(0, 0.05, 0)
			flowers.append([c, p])
	# Group per chunk so tilting chunks carry their grass with them.
	for c in chunks.values():
		_mm(c, tuft_mesh, Toon.mat(Color(0.47, 0.72, 0.27), false), tufts.filter(func(e): return e[0] == c))
		var fl := flowers.filter(func(e): return e[0] == c)
		var half := fl.size() / 2
		_mm(c, flower_mesh, Toon.mat(Color(1.0, 0.55, 0.7), false, true, 0.25), fl.slice(0, half))
		_mm(c, flower_mesh, Toon.mat(Color(1.0, 0.85, 0.3), false, true, 0.25), fl.slice(half))
		# Rocks and small climbable trees
		for i in rng.randi_range(1, 3):
			var rock := Toon.sphere(rng.randf_range(0.5, 1.1), Color(0.6, 0.58, 0.52), 6, 3)
			rock.position = c.random_point(2.0) - c.center
			rock.scale = Vector3(1, 0.6, 1.2)
			c.add_child(rock)
		if c.radius > 7.0:
			for i in rng.randi_range(1, 2):
				_small_tree(c, c.random_point(3.0) - c.center)


func _mm(parent: Node3D, mesh: Mesh, mat: Material, items: Array) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		var s := rng.randf_range(0.7, 1.4)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), items[i][1])
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)


func _small_tree(parent: Node3D, p: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.position = p
	parent.add_child(body)
	var h := rng.randf_range(4.0, 6.5)
	var trunk := Toon.cyl(0.25, 0.4, h, BARK, 6)
	trunk.position = Vector3(0, h * 0.5, 0)
	body.add_child(trunk)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.4
	shp.height = h
	cs.shape = shp
	cs.position = trunk.position
	body.add_child(cs)
	var crown := Toon.sphere(rng.randf_range(1.6, 2.3), LEAF if rng.randf() < 0.5 else LEAF_LIGHT, 7, 4)
	crown.position = Vector3(0, h + 0.6, 0)
	crown.scale = Vector3(1, 0.8, 1)
	body.add_child(crown)


func _camp() -> void:
	var c: Node3D = chunks["camp"]
	var fire := Node3D.new()
	fire.position = camp_point - c.center + Vector3(1.5, -0.3, 2.5)
	c.add_child(fire)
	for i in 6:
		var a := float(i) / 6.0 * TAU
		var stone := Toon.sphere(0.25, Color(0.55, 0.53, 0.5), 5, 3)
		stone.position = Vector3(cos(a) * 0.7, 0.1, sin(a) * 0.7)
		fire.add_child(stone)
	var flame := Toon.cyl(0.0, 0.35, 0.9, Color(1.0, 0.6, 0.15), 5, false)
	flame.material_override = Toon.mat(Color(1.0, 0.6, 0.15), false, true, 1.5)
	flame.position = Vector3(0, 0.5, 0)
	fire.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.omni_range = 7.0
	light.light_energy = 1.2
	light.position = Vector3(0, 1.0, 0)
	fire.add_child(light)
	# A simple lean-to so the camp reads as a claimed site.
	var tent := Toon.cyl(0.0, 1.6, 2.0, Color(0.75, 0.55, 0.35), 4)
	tent.position = Vector3(2.0, 1.0, 1.6)
	fire.add_child(tent)


func _den() -> void:
	var c: Node3D = chunks["den"]
	# Bones and a heap of nest material: you are in their territory.
	for i in 10:
		var bone := Toon.cyl(0.07, 0.07, rng.randf_range(0.6, 1.1), Color(0.92, 0.9, 0.82), 5, false)
		bone.position = c.random_point(3.0) - c.center + Vector3(0, -0.05, 0)
		bone.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)
		c.add_child(bone)
	var nest := Toon.cyl(3.5, 3.0, 1.0, Color(0.55, 0.42, 0.25), 9)
	nest.position = Vector3(-4, 0.4, 2)
	c.add_child(nest)
	var hollow := Toon.cyl(2.6, 2.6, 6.0, BARK_DARK, 8)
	hollow.position = Vector3(-4, 0.5, 2)
	hollow.rotation = Vector3(0, 0, PI * 0.5)
	hollow.scale = Vector3(1, 1, 0.8)
	c.add_child(hollow)
	# The way down: a ring of roots around a hole glowing green into the understory.
	var ring := Toon.cyl(2.6, 2.6, 0.5, BARK_DARK, 10)
	ring.position = way_down - c.center + Vector3(0, 0.1, 0)
	c.add_child(ring)
	var hole := Toon.cyl(2.1, 2.1, 0.52, Color(0.25, 1.0, 0.55), 10, false)
	hole.material_override = Toon.mat(Color(0.2, 0.9, 0.5), false, false, 1.6)
	hole.position = way_down - c.center + Vector3(0, 0.12, 0)
	c.add_child(hole)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.4, 1.0, 0.6)
	glow.omni_range = 9.0
	glow.light_energy = 1.5
	glow.position = way_down - c.center + Vector3(0, 1.5, 0)
	c.add_child(glow)
	var motes := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.06
	q.height = 0.12
	q.radial_segments = 4
	q.rings = 2
	motes.mesh = q
	motes.material_override = Toon.mat(Color(0.5, 1.0, 0.6), false, false, 2.0)
	motes.amount = 24
	motes.lifetime = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.8
	motes.direction = Vector3.UP
	motes.gravity = Vector3(0, 0.3, 0)
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.6
	motes.position = way_down - c.center + Vector3(0, 0.6, 0)
	c.add_child(motes)


const SHAFT_C := Vector3(0, 0, -45)
const SHAFT_R := 70.0
const WALL := Color(0.58, 0.63, 0.66)
const WALL_DARK := Color(0.46, 0.52, 0.56)
const STONE := Color(0.66, 0.7, 0.72)
const CREAM := Color(0.86, 0.83, 0.72)


func _shaft() -> void:
	# The Pit's wall: close enough to touch from the camp, and climbable everywhere.
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	add_child(body)
	var wall := Toon.cyl(SHAFT_R, SHAFT_R, 340.0, WALL, 56, false)
	var wm := wall.mesh as CylinderMesh
	wm.flip_faces = true
	wm.cap_top = false
	wm.cap_bottom = false
	wm.rings = 6
	wall.position = SHAFT_C + Vector3(0, 10, 0)
	body.add_child(wall)
	var cs := CollisionShape3D.new()
	cs.shape = wm.create_trimesh_shape()
	cs.position = wall.position
	body.add_child(cs)
	# Strata bands: cream and blue-grey layers of old stone.
	for i in 12:
		var y := -70.0 + i * 20.0 + rng.randf_range(-4, 4)
		var band := Toon.cyl(SHAFT_R - 0.15, SHAFT_R - 0.15, rng.randf_range(2.0, 5.0), [WALL_DARK, CREAM, WALL.lightened(0.1)][i % 3], 56, false)
		(band.mesh as CylinderMesh).flip_faces = true
		(band.mesh as CylinderMesh).cap_top = false
		(band.mesh as CylinderMesh).cap_bottom = false
		band.position = SHAFT_C + Vector3(0, y, 0)
		add_child(band)
	# Overgrown terraces ringing the wall, with moss hanging off their lips.
	for y in [-30.0, -2.0, 118.0, 138.0, 156.0, 64.0]:
		var partial: bool = y > 40.0 and y < 110.0
		for k in 56:
			var ang := float(k) / 56.0 * TAU
			if partial and (abs(wrapf(ang, -PI, PI)) < 0.8 or rng.randf() < 0.45):
				continue
			if y > 100.0 and y < 125.0 and abs(wrapf(ang + 0.48, -PI, PI)) < 0.16:
				continue      # keep the lift ropes clear
			var depth := rng.randf_range(2.0, 4.0)
			var pos := wall_point(ang, y, depth * 0.5)
			var face := Toon.box(Vector3(8.2, 1.6, depth), CREAM if k % 2 else STONE, false)
			face.position = pos
			face.rotation.y = ang
			add_child(face)
			var turf := Toon.box(Vector3(8.4, 0.5, depth + 0.3), GRASS if k % 3 else GRASS_LIGHT, false)
			turf.position = pos + Vector3(0, 1.0, 0)
			turf.rotation.y = ang
			add_child(turf)
			if rng.randf() < 0.45:
				var hang := rng.randf_range(3.0, 11.0)
				var curtain := Toon.box(Vector3(rng.randf_range(1.5, 4.0), hang, 0.3), MOSS if k % 2 else VINE, false)
				curtain.position = wall_point(ang + rng.randf_range(-0.04, 0.04), y - hang * 0.5 + 0.6, depth + 0.1)
				curtain.rotation.y = ang
				add_child(curtain)
			if rng.randf() < 0.18:
				var bush := Toon.sphere(rng.randf_range(1.5, 3.0), LEAF_LIGHT if k % 2 else LEAF, 6, 3, false)
				bush.position = pos + Vector3(0, 1.8, 0)
				bush.scale = Vector3(1, 0.7, 1)
				add_child(bush)
	# Carved blocks from the watchers' city poking out of the rock, and moss patches.
	for i in 50:
		var ang := rng.randf() * TAU
		var y := rng.randf_range(-40.0, 165.0)
		var blk := Toon.box(Vector3(rng.randf_range(3, 8), rng.randf_range(2, 6), rng.randf_range(1, 2.5)), CREAM if i % 2 else STONE, false)
		blk.position = wall_point(ang, y, 0.3)
		blk.rotation.y = ang
		add_child(blk)
	for i in 60:
		var ang := rng.randf() * TAU
		var y := rng.randf_range(-20.0, 150.0)
		var moss := Toon.sphere(rng.randf_range(2.0, 5.0), MOSS if i % 3 else LEAF, 6, 3, false)
		moss.position = wall_point(ang, y, -0.6)
		moss.scale = Vector3(1.0, 0.7, 1.0)
		add_child(moss)
	# Thin waterfalls pouring the full height of the wall, from just under the Rim into the haze.
	for i in 9:
		var ang := float(i) / 9.0 * TAU + rng.randf_range(-0.2, 0.2) + 0.35
		if abs(wrapf(ang, -PI, PI)) < 0.25:
			ang += 0.6
		_fall_sheet(wall_point(ang, 165.0, 0.5), ang, rng.randf_range(1.2, 3.0), 230.0)
	# Cloud banks drifting inside the shaft: one below the play area, one up near the Rim.
	_clouds(-6.0, 22.0, 64.0, 34)
	_clouds(128.0, 50.0, 66.0, 22)
	# Trees growing sideways out of the wall all the way round (scenery).
	for i in 30:
		var a := rng.randf() * TAU
		if abs(wrapf(a, -PI, PI)) < 0.7:
			continue          # leave the wall forest route clear
		var y := rng.randf_range(-30.0, 110.0)
		var base := wall_point(a, y, -2.0)
		var tip := base + inward(a) * rng.randf_range(10.0, 22.0) + Vector3(0, rng.randf_range(5, 14), 0)
		var t := Toon.cyl(0.8, 1.8, (tip - base).length(), BARK, 6, false)
		Toon.align_between(t, base, tip)
		add_child(t)
		var crown := Toon.sphere(rng.randf_range(4.0, 6.5), LEAF if i % 2 == 0 else LEAF_LIGHT, 7, 4, false)
		crown.position = tip
		crown.scale = Vector3(1, 0.65, 1)
		add_child(crown)
	# Distant chunks across the shaft, below the play area, fading into the haze.
	for i in 9:
		var a := rng.randf_range(PI * 0.6, PI * 1.4)
		var d := rng.randf_range(25.0, 55.0)
		var y := rng.randf_range(-30.0, -5.0)
		var r := rng.randf_range(5.0, 10.0)
		var p := SHAFT_C + Vector3(sin(a) * d, y, cos(a) * d)
		var top := Toon.cyl(r, r * 0.9, 1.4, GRASS, 9, false)
		top.position = p
		add_child(top)
		var under := Toon.cyl(r * 0.9, r * 0.2, r * 0.8, STONE, 8, false)
		under.position = p + Vector3(0, -0.7 - r * 0.4, 0)
		add_child(under)
		if i % 2 == 0:
			var fa := rng.randf() * TAU
			_fall_sheet(p + Vector3(cos(fa), 0, sin(fa)) * (r + 0.3), PI * 0.5 - fa + PI, 1.2, 50.0)
	_rim_city()
	_wall_forest()


## A point on the shaft wall at angle a (0 = the north wall behind the camp), height y,
## moved `inset` metres in toward the middle of the Pit.
func wall_point(a: float, y: float, inset: float) -> Vector3:
	var r := SHAFT_R - inset
	return SHAFT_C + Vector3(sin(a) * r, y, cos(a) * r)


func inward(a: float) -> Vector3:
	return Vector3(-sin(a), 0, -cos(a))


func _rim_city() -> void:
	# Elpis above: pale ramparts on the lip of the Pit, red-roofed houses, towers and windmills.
	var top := 172.0
	var ledge := Toon.cyl(SHAFT_R + 6.0, SHAFT_R + 6.0, 4.0, CREAM, 56, false)
	(ledge.mesh as CylinderMesh).flip_faces = true
	(ledge.mesh as CylinderMesh).cap_top = false
	(ledge.mesh as CylinderMesh).cap_bottom = false
	ledge.position = SHAFT_C + Vector3(0, top, 0)
	add_child(ledge)
	var roofs := [Color(0.82, 0.32, 0.22), Color(0.9, 0.5, 0.25), Color(0.7, 0.26, 0.2)]
	var walls := [Color(0.93, 0.88, 0.76), Color(0.86, 0.8, 0.66), Color(0.95, 0.92, 0.84)]
	for i in 64:
		var a := float(i) / 64.0 * TAU + rng.randf_range(-0.03, 0.03)
		# Parapet along the edge.
		var par := Toon.box(Vector3(7.4, 1.6, 0.8), CREAM, false)
		par.position = SHAFT_C + Vector3(sin(a) * (SHAFT_R + 0.6), top + 2.8, cos(a) * (SHAFT_R + 0.6))
		par.rotation.y = a
		add_child(par)
		for row in 2:
			var rr := SHAFT_R + 4.0 + row * 7.0
			var h := rng.randf_range(4.0, 9.0) + row * 3.0
			var w := rng.randf_range(4.0, 6.5)
			var aa := a + row * 0.04
			var base := SHAFT_C + Vector3(sin(aa) * rr, top + 2.0 + row * 2.5, cos(aa) * rr)
			var b := Toon.box(Vector3(w, h, w * 0.85), walls[(i + row) % 3], false)
			b.position = base + Vector3(0, h * 0.5, 0)
			b.rotation.y = aa
			add_child(b)
			var roof := Toon.cyl(0.0, w * 0.75, w * 0.6, roofs[(i * 3 + row) % 3], 4, false)
			roof.position = base + Vector3(0, h + w * 0.3, 0)
			roof.rotation.y = aa + PI * 0.25
			add_child(roof)
		if i % 9 == 0:
			var tp := SHAFT_C + Vector3(sin(a) * (SHAFT_R + 2.5), top + 2.0, cos(a) * (SHAFT_R + 2.5))
			var tower := Toon.cyl(1.8, 2.4, 22.0, walls[0], 8, false)
			tower.position = tp + Vector3(0, 11.0, 0)
			add_child(tower)
			var cap := Toon.cyl(0.0, 3.0, 5.0, roofs[0], 8, false)
			cap.position = tp + Vector3(0, 24.5, 0)
			add_child(cap)
		elif i % 9 == 5:
			_windmill(SHAFT_C + Vector3(sin(a) * (SHAFT_R + 4.0), top + 2.0, cos(a) * (SHAFT_R + 4.0)), a)


func _windmill(at: Vector3, a: float) -> void:
	var body := Toon.cyl(1.8, 3.0, 12.0, Color(0.9, 0.84, 0.7), 8, false)
	body.position = at + Vector3(0, 6.0, 0)
	add_child(body)
	var cap := Toon.cyl(0.0, 2.4, 3.0, Color(0.6, 0.4, 0.28), 8, false)
	cap.position = at + Vector3(0, 13.5, 0)
	add_child(cap)
	var hub := Node3D.new()
	hub.position = at + Vector3(0, 11.5, 0) + inward(a) * 2.6
	hub.rotation.y = a
	add_child(hub)
	hub.set_meta("no_merge", true)
	var blades := Node3D.new()
	hub.add_child(blades)
	for k in 4:
		var arm := Toon.box(Vector3(1.6, 8.0, 0.15), Color(0.95, 0.92, 0.85), false)
		var ang := k * PI * 0.5
		arm.position = Vector3(sin(ang), cos(ang), 0) * 4.2
		arm.rotation.z = -ang
		arm.set_meta("no_merge", true)
		blades.add_child(arm)
	var tw := create_tween().set_loops()
	tw.tween_property(blades, "rotation:z", TAU, rng.randf_range(9.0, 14.0)).from(0.0)


var _water_m: ShaderMaterial


func _water_mat() -> ShaderMaterial:
	if _water_m:
		return _water_m
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.7, 0.95, 1.0, 0.72);
void fragment() {
	float s = fract(UV.y * 6.0 - TIME * 1.6 + sin(UV.x * 18.0) * 0.08);
	float streak = smoothstep(0.0, 0.25, s) * smoothstep(1.0, 0.6, s);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = mix(tint.rgb, vec3(1.0), streak * 0.6);
	ALPHA = tint.a * edge * (0.55 + 0.45 * streak);
}
"""
	_water_m = ShaderMaterial.new()
	_water_m.shader = sh
	return _water_m


## A long ribbon of falling water hugging the wall.
func _fall_sheet(top: Vector3, a: float, width: float, height: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _water_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = top + Vector3(0, -height * 0.5, 0)
	mi.rotation.y = a + PI
	mi.set_meta("no_merge", true)
	add_child(mi)


func _clouds(y: float, r_min: float, r_max: float, count: int) -> void:
	var cm := Toon.mat(Color(1.0, 1.0, 1.0), false, false, 0.35)
	for i in count:
		var a := rng.randf() * TAU
		var d := rng.randf_range(r_min, r_max)
		var p := SHAFT_C + Vector3(sin(a) * d, y + rng.randf_range(-3, 3), cos(a) * d)
		for k in 3:
			var puff := Toon.sphere(rng.randf_range(5.0, 10.0), Color.WHITE, 8, 4, false)
			puff.material_override = cm
			puff.position = p + Vector3(rng.randf_range(-6, 6), rng.randf_range(-1, 2), rng.randf_range(-6, 6))
			puff.scale = Vector3(1.0, 0.45, 1.0)
			add_child(puff)


# ---------- The wall forest: the top band of the Forest, from the lift down to the camp ----------

var lift_point := Vector3.ZERO


func _wall_forest() -> void:
	var D := PI / 180.0
	# 1. The Delvers' lift lands on a timber platform bolted to the wall.
	var lift_a := -24.0 * D
	_ledge(lift_a, 96.0, 5.0, true)
	lift_point = wall_point(lift_a + 0.8 * D, 96.4, 4.5)
	_lift(wall_point(lift_a - 3.6 * D, 96.0, 2.0))
	# 2. A sideways tree right below the lift: walk out along its trunk.
	_wall_tree(-14.0 * D, 90.5, 13.0, 4.0, 1.3)
	# 3. Mossy ledge, then a sagging root bridge across to the next ledge.
	_ledge(-4.0 * D, 85.0, 4.5)
	_ledge(13.0 * D, 80.0, 5.0)
	_root_bridge(wall_point(-1.0 * D, 85.0, 4.0), wall_point(10.0 * D, 80.0, 4.0), 2.5)
	# 4. A long sideways tree reaching far into the shaft: a glide point.
	_wall_tree(21.0 * D, 74.0, 20.0, 5.0, 1.4)
	_updraft(wall_point(24.0 * D, 20.0, 18.0), 4.0, 60.0, 9.0)
	# 5. The spring ledge: a waterfall from a crack in the wall into a mossy pool.
	_ledge(30.0 * D, 67.0, 6.0)
	_waterfall(wall_point(30.0 * D, 67.0, 0.6), 30.0)
	# 6. Vines down the wall to a lower ledge, and another tree.
	for k in 3:
		_vine(wall_point((33.0 + k * 2.5) * D, 66.0, 1.0), 13.0)
	_ledge(34.0 * D, 54.0, 4.5)
	_wall_tree(26.0 * D, 50.0, 14.0, 3.0, 1.2)
	_ledge(14.0 * D, 46.0, 4.0)
	# 7. A great root runs from the wall down to the camp chunk.
	_root_bridge(wall_point(12.0 * D, 46.0, 3.0), Vector3(5.5, 30.4, 10.2), 2.0, 0.8)
	# Side branches of the route for exploring: a high nook and a lookout tree.
	_ledge(-36.0 * D, 78.0, 4.0)
	_wall_tree(-30.0 * D, 70.0, 16.0, 6.0, 1.2)
	_ledge(-10.0 * D, 62.0, 3.5)
	for k in 2:
		_vine(wall_point((-34.0 + k * 3.0) * D, 77.5, 1.0), 9.0)
	# Sunbeams falling through the shaft opening.
	for k in 5:
		_sunbeam(wall_point(rng.randf_range(-40, 40) * D, 60.0, rng.randf_range(12, 30)))


func _ledge(a: float, y: float, r: float, timber := false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.add_to_group("ledge")
	body.position = wall_point(a, y, r * 0.45)
	body.rotation.y = a
	add_child(body)
	var top := Toon.cyl(r, r * 0.95, 1.0, Color(0.6, 0.45, 0.28) if timber else MOSS, 10)
	top.position = Vector3(0, -0.5, 0)
	body.add_child(top)
	var under := Toon.cyl(r * 0.95, r * 0.2, r * 0.9, STONE if not timber else BARK_DARK, 8)
	under.position = Vector3(0, -1.0 - r * 0.45, 0)
	body.add_child(under)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 1.0
	cs.shape = sh
	cs.position = top.position
	body.add_child(cs)
	if not timber:
		for i in rng.randi_range(4, 8):
			var tuft := Toon.sphere(rng.randf_range(0.3, 0.6), LEAF_LIGHT if i % 2 else GRASS, 5, 3, false)
			var ang := rng.randf() * TAU
			tuft.position = Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.5, r * 0.85) + Vector3(0, 0.05, 0)
			tuft.scale = Vector3(1, 0.6, 1)
			body.add_child(tuft)
		for i in rng.randi_range(2, 4):
			var fl := Toon.sphere(0.12, [Color(1, 0.55, 0.7), Color(1, 0.85, 0.3), Color(0.6, 0.7, 1.0)][i % 3], 5, 3, false)
			var ang := rng.randf() * TAU
			fl.position = Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.5, r * 0.8) + Vector3(0, 0.2, 0)
			body.add_child(fl)
	else:
		# Planks and a rail
		for i in 5:
			var plank := Toon.box(Vector3(r * 1.9, 0.12, 0.6), Color(0.7, 0.53, 0.33), false)
			plank.position = Vector3(0, 0.02, (i - 2) * 0.9)
			body.add_child(plank)
		for i in 5:
			var ang := PI + (float(i) / 4.0 - 0.5) * 2.2
			var post := Toon.cyl(0.08, 0.08, 1.1, BARK, 5, false)
			post.position = Vector3(sin(ang), 0, cos(ang)) * -r * 0.92 + Vector3(0, 0.55, 0)
			body.add_child(post)


func _wall_tree(a: float, y: float, length: float, rise: float, radius: float) -> void:
	var base := wall_point(a, y, -2.5)
	var tip := wall_point(a, y + rise, length)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	body.add_to_group("branch")
	add_child(body)
	var mi := Toon.cyl(radius * 0.6, radius * 1.4, (tip - base).length(), BARK, 8)
	Toon.align_between(mi, base, tip)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = (tip - base).length()
	cs.shape = sh
	cs.transform = mi.transform
	body.add_child(cs)
	# A flat, mossy top so the trunk is easy to walk along.
	var path := Toon.cyl(radius * 0.5, radius * 0.9, (tip - base).length() * 0.85, MOSS, 6, false)
	Toon.align_between(path, base.lerp(tip, 0.05) + Vector3(0, radius * 0.75, 0), tip + Vector3(0, radius * 0.45, 0))
	path.scale = Vector3(1.0, 1.0, 0.25)
	add_child(path)
	# Crown at the tip, and a couple of side branches.
	for i in 3:
		var leaf := Toon.sphere(rng.randf_range(3.0, 4.5), LEAF if i % 2 == 0 else LEAF_LIGHT, 7, 4)
		leaf.position = tip + Vector3(rng.randf_range(-2, 2), rng.randf_range(1.5, 3.5), rng.randf_range(-2, 2))
		leaf.scale = Vector3(1, 0.6, 1)
		add_child(leaf)
	for i in 2:
		var p0 := base.lerp(tip, rng.randf_range(0.35, 0.7))
		var side := inward(a).cross(Vector3.UP) * (1.0 if i == 0 else -1.0)
		var p1 := p0 + side * rng.randf_range(3, 5) + Vector3(0, rng.randf_range(1.5, 3.0), 0)
		var br := Toon.cyl(0.15, 0.35, (p1 - p0).length(), BARK, 5, false)
		Toon.align_between(br, p0, p1)
		add_child(br)
		var tuft := Toon.sphere(1.4, LEAF_LIGHT, 6, 3, false)
		tuft.position = p1
		tuft.scale = Vector3(1, 0.6, 1)
		add_child(tuft)


## A root that sags between two points, walkable (but exposed to gusts).
func _root_bridge(a: Vector3, b: Vector3, sag: float, radius := 0.6) -> void:
	var n := 6
	var prev := a
	for i in range(1, n + 1):
		var u := float(i) / n
		var p := a.lerp(b, u) + Vector3(0, -sag * 4.0 * u * (1.0 - u), 0)
		_limb(prev, p, radius)
		prev = p


func _waterfall(top: Vector3, height: float) -> void:
	var m := _water_mat()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, height)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out := (top - SHAFT_C)
	out.y = 0
	out = out.normalized()
	mi.position = top - out * 0.4 + Vector3(0, -height * 0.5 + 0.5, 0)
	mi.look_at_from_position(mi.position, mi.position - out, Vector3.UP)
	add_child(mi)
	mi.set_meta("no_merge", true)
	# Pool where it lands on the ledge and a little mist.
	var pool := Toon.cyl(1.8, 1.8, 0.1, Color(0.45, 0.75, 0.9), 10, false)
	pool.material_override = Toon.mat(Color(0.45, 0.75, 0.9), false, false, 0.3)
	pool.position = top - out * 1.8 + Vector3(0, 0.1 - 0.5, 0)
	add_child(pool)
	var mist := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	sm.radial_segments = 4
	sm.rings = 2
	mist.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1, 1, 1, 0.25)
	mist.material_override = mm
	mist.amount = 16
	mist.lifetime = 2.0
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 1.0
	mist.direction = Vector3.UP
	mist.gravity = Vector3(0, 0.4, 0)
	mist.initial_velocity_min = 0.3
	mist.initial_velocity_max = 0.8
	mist.position = top - out * 1.0 + Vector3(0, -0.2, 0)
	add_child(mist)
	# The stream continues off the ledge down into the dark.
	var fall2 := MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(1.2, 60.0)
	fall2.mesh = q2
	fall2.material_override = m
	fall2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lip := top - out * 3.2 + Vector3(0, -0.5, 0)
	fall2.position = lip + Vector3(0, -30.0, 0)
	fall2.look_at_from_position(fall2.position, fall2.position - out, Vector3.UP)
	add_child(fall2)
	fall2.set_meta("no_merge", true)
	G.set_meta("waterfall_pos", top)


func _sunbeam(at: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.92, 0.6, 0.045)
	m.no_depth_test = false
	var c := CylinderMesh.new()
	c.top_radius = 2.0
	c.bottom_radius = 5.0
	c.height = 120.0
	c.radial_segments = 8
	c.cap_top = false
	c.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tilt along the sun direction.
	var sun_dir := Vector3(0.45, -1.0, 0.3).normalized()
	Toon.align_between(mi, at - sun_dir * 60.0, at + sun_dir * 60.0)
	add_child(mi)
	mi.set_meta("no_merge", true)


func _lift(at: Vector3) -> void:
	# The cage that brings delvers down from Elpis, and its ropes rising into the light.
	var cage := Node3D.new()
	cage.position = at + Vector3(0, 0.1, 0)
	add_child(cage)
	var floor_b := Toon.box(Vector3(2.6, 0.2, 2.6), Color(0.55, 0.4, 0.25), true)
	cage.add_child(floor_b)
	for x in [-1.2, 1.2]:
		for z in [-1.2, 1.2]:
			var bar := Toon.cyl(0.07, 0.07, 2.6, Color(0.3, 0.27, 0.25), 5, false)
			bar.position = Vector3(x, 1.3, z)
			cage.add_child(bar)
	var roof := Toon.box(Vector3(2.8, 0.25, 2.8), Color(0.75, 0.35, 0.25), true)
	roof.position = Vector3(0, 2.7, 0)
	cage.add_child(roof)
	for x in [-0.6, 0.6]:
		var rope := Toon.cyl(0.05, 0.05, 80.0, Color(0.7, 0.6, 0.45), 4, false)
		rope.position = Vector3(x, 42.7, 0)
		cage.add_child(rope)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.75, 0.4)
	lamp.omni_range = 6.0
	lamp.light_energy = 0.8
	lamp.position = Vector3(0, 2.3, 0)
	cage.add_child(lamp)
