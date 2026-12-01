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
	_trunk(Vector3(20, -50, 25), 140.0, 3.0, Vector3(0, 0, -0.1))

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
		if movable:
			continue
		global_nodes.append(n)
	Toon.merge_static(self, global_nodes)
	for c in chunks.values():
		if c.tilting:
			Toon.merge_static(c, c.find_children("*", "MeshInstance3D", true, false))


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
	# Earth and roots underneath, an inverted cone
	var under := Toon.cyl(r * 0.95, r * 0.22, r * 0.85, EARTH, 9)
	under.position = Vector3(0, -1.4 - r * 0.425, 0)
	under.scale = sq
	body.add_child(under)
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


func _shaft() -> void:
	# The Pit's wall: a huge inward-facing cylinder with trees growing sideways out of it.
	var wall := Toon.cyl(150.0, 150.0, 320.0, Color(0.42, 0.45, 0.32), 24, false)
	(wall.mesh as CylinderMesh).flip_faces = true
	wall.position = Vector3(0, 10, -45)
	add_child(wall)
	for i in 26:
		var a := rng.randf() * TAU
		var y := rng.randf_range(-30.0, 90.0)
		var base := Vector3(cos(a) * 148.0, y, -45.0 + sin(a) * 148.0)
		var inward := (Vector3(0, y, -45) - base).normalized()
		var tip := base + inward * rng.randf_range(18.0, 34.0) + Vector3(0, rng.randf_range(8, 20), 0)
		var t := Toon.cyl(1.0, 2.2, (tip - base).length(), BARK, 6, false)
		Toon.align_between(t, base, tip)
		add_child(t)
		var crown := Toon.sphere(rng.randf_range(5.0, 8.0), LEAF if i % 2 == 0 else LEAF_LIGHT, 7, 4, false)
		crown.position = tip
		crown.scale = Vector3(1, 0.65, 1)
		add_child(crown)
	# Distant chunks fading into the haze, for depth.
	for i in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(65.0, 120.0)
		var y := rng.randf_range(-25.0, 50.0)
		var r := rng.randf_range(6.0, 14.0)
		var p := Vector3(cos(a) * d, y, -45.0 + sin(a) * d)
		var top := Toon.cyl(r, r * 0.9, 1.4, GRASS, 9, false)
		top.position = p
		add_child(top)
		var under := Toon.cyl(r * 0.9, r * 0.2, r * 0.8, EARTH, 8, false)
		under.position = p + Vector3(0, -0.7 - r * 0.4, 0)
		add_child(under)
		var stem := Toon.cyl(r * 0.15, r * 0.2, 80.0, BARK, 6, false)
		stem.position = p + Vector3(0, -40.0, 0)
		add_child(stem)
