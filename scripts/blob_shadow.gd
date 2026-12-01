extends MeshInstance3D
## Cheap round shadow under a character: one draw call instead of real shadow maps.
## Helps you judge where you (and a gliding wolf) will land.

var target: Node3D
var size := 0.6
static var _mat: StandardMaterial3D


func setup(t: Node3D, s: float) -> void:
	target = t
	size = s


func _ready() -> void:
	top_level = true
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = 0.02
	m.radial_segments = 12
	m.rings = 1
	mesh = m
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = Color(0.05, 0.08, 0.04, 0.35)
		_mat.no_depth_test = false
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.visible:
		visible = false
		return
	var from := target.global_position + Vector3(0, 0.6, 0)
	var hit := G.ray(from, from + Vector3(0, -40, 0))
	if hit.is_empty():
		visible = false
		return
	visible = true
	var h: float = from.y - hit.position.y
	var s: float = size * clamp(1.0 - h / 40.0, 0.4, 1.0)
	global_transform = Transform3D(Basis(), hit.position + hit.normal * 0.04)
	scale = Vector3(s, 1, s)
