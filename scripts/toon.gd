class_name Toon
## Builds and caches cel-shaded materials, and small mesh helpers.

static var _cache := {}
static var _shader: Shader = preload("res://shaders/toon.gdshader")
static var _outline: Shader = preload("res://shaders/outline.gdshader")


static func mat(color: Color, outline := true, flat := true, emission := 0.0, unique := false) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [color.to_html(), outline, flat, emission]
	if not unique and _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("flat_shade", flat)
	m.set_shader_parameter("emission_strength", emission)
	if outline:
		var o := ShaderMaterial.new()
		o.shader = _outline
		o.set_shader_parameter("color", Color(color.r * 0.22, color.g * 0.2, color.b * 0.2, 1.0))
		m.next_pass = o
	if not unique:
		_cache[key] = m
	return m


static func mesh_node(mesh: Mesh, color: Color, outline := true, flat := true, emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, outline, flat, emission)
	return mi


static func box(size: Vector3, color: Color, outline := false) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh_node(m, color, outline)


static func sphere(radius: float, color: Color, segs := 8, rings := 5, outline := true) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segs
	m.rings = rings
	return mesh_node(m, color, outline)


static func capsule(radius: float, height: float, color: Color, outline := true) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 8
	m.rings = 2
	return mesh_node(m, color, outline)


static func cyl(top: float, bottom: float, height: float, color: Color, segs := 8, outline := true) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segs
	m.rings = 1
	return mesh_node(m, color, outline)


## Drops the outline pass from every mesh under `root` except those using a material in `keep`.
## Also hides small parts beyond `vis_range` metres. Saves draw calls on phones.
static func slim(root: Node, keep: Array, vis_range := 0.0, shadows := true) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if vis_range > 0.0:
			mi.visibility_range_end = vis_range
		if not shadows or not keep.has(m):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m == null or keep.has(m) or m.next_pass == null:
			continue
		mi.material_override = mat(m.get_shader_parameter("albedo"), false, m.get_shader_parameter("flat_shade"), m.get_shader_parameter("emission_strength"))


## Bakes several coloured parts into one vertex-coloured mesh under `target`, drawn with `material`
## (whose albedo should be white). One draw call instead of one per part.
static func bake(target: Node3D, parts: Array, material: Material) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var inv := target.global_transform.affine_inverse() if target.is_inside_tree() else Transform3D.IDENTITY
	for p in parts:
		var mi := p as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf: Transform3D
		if target.is_inside_tree():
			xf = inv * mi.global_transform
		else:
			xf = _rel(target, mi)
		var col := Color.WHITE
		var m := mi.material_override as ShaderMaterial
		if m:
			col = m.get_shader_parameter("albedo")
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix = arr[Mesh.ARRAY_INDEX]
		var base := verts.size()
		var nb := xf.basis.inverse().transposed()
		var vc = arr[Mesh.ARRAY_COLOR]
		var has_vc: bool = vc != null and vc.size() == v.size()
		for i in v.size():
			verts.append(xf * v[i])
			norms.append((nb * n[i]).normalized())
			cols.append(col * vc[i] if has_vc else col)
		if ix == null or ix.size() == 0:
			for i in v.size():
				idx.append(base + i)
		else:
			for i in ix:
				idx.append(base + i)
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var out := MeshInstance3D.new()
	out.mesh = am
	out.material_override = material
	target.add_child(out)
	return out


## Transform of `n` relative to ancestor `a`, for nodes not yet in the tree.
static func _rel(a: Node3D, n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p and p != a:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Merges the static meshes under `root` into one mesh per material (far fewer draw calls).
static func merge_static(root: Node3D, nodes: Array) -> void:
	var groups := {}
	var inv := root.global_transform.affine_inverse()
	for n in nodes:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible:
			continue
		var key = mi.material_override
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = st
		groups[key].append_from(mi.mesh, 0, inv * mi.global_transform)
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	for key in groups:
		var out := MeshInstance3D.new()
		out.mesh = groups[key].commit()
		out.material_override = key
		root.add_child(out)


## Orients a node so its local +Y axis points from a to b, placed at the midpoint.
static func align_between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var dir := (b - a)
	var len := dir.length()
	var y := dir / len
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	n.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
