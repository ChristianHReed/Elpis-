extends AnimatableBody3D
## A floating land chunk of the connected canopy, held up by living wood.
## Unstable chunks tilt toward whoever stands on them, and things on a steep tilt slide.

var center := Vector3.ZERO
var radius := 10.0
var tilting := false
var max_tilt := 0.0         ## Radians.
var chunk_name := ""
var tilt_axis := Vector3.RIGHT
var tilt := 0.0
var sway_t := 0.0
var creak_cd := 0.0


func setup(c: Vector3, r: float, unstable: bool, nm: String) -> void:
	center = c
	radius = r
	tilting = unstable
	max_tilt = deg_to_rad(17.0) if unstable else 0.0
	chunk_name = nm
	position = c
	sync_to_physics = true
	collision_layer = G.L_WORLD
	collision_mask = 0
	sway_t = randf() * TAU


func top_y() -> float:
	return center.y


func contains(pos: Vector3) -> bool:
	var d := Vector2(pos.x - center.x, pos.z - center.z).length()
	return d < radius + 0.6 and pos.y > center.y - 2.5 - tilt * radius and pos.y < center.y + 3.5 + tilt * radius


## A random standing point on top, at least `margin` from the edge.
func random_point(margin := 2.0) -> Vector3:
	var a := randf() * TAU
	var r: float = sqrt(randf()) * max(radius - margin, 0.5)
	return center + Vector3(cos(a) * r, 0.2, sin(a) * r)


## Clamps a point so it stays on this chunk's top, `margin` in from the edge.
func clamp_point(p: Vector3, margin := 1.5) -> Vector3:
	var v := Vector2(p.x - center.x, p.z - center.z)
	var lim: float = max(radius - margin, 0.5)
	if v.length() > lim:
		v = v.normalized() * lim
	return Vector3(center.x + v.x, center.y + 0.2, center.z + v.y)


## How close a point is to the rim: 0 at center, 1 at edge.
func edge_factor(p: Vector3) -> float:
	return clamp(Vector2(p.x - center.x, p.z - center.z).length() / radius, 0.0, 1.5)


## Downhill acceleration for something standing at `p` on a tilted chunk.
func slide_accel(p: Vector3) -> Vector3:
	if not tilting or tilt < 0.06:
		return Vector3.ZERO
	var down := transform.basis.y
	var slope := Vector3(down.x, 0.0, down.z)
	return slope * 22.0


func _physics_process(delta: float) -> void:
	if not tilting:
		return
	sway_t += delta
	var weight := Vector3.ZERO
	var bodies: Array = [G.player]
	bodies.append_array(G.wolves)
	for b in bodies:
		if is_instance_valid(b) and b.has_method("weight_on") and contains(b.global_position):
			var off: Vector3 = b.global_position - center
			off.y = 0.0
			weight += off / radius * b.weight_on()
	var target_axis := Vector3.RIGHT
	var target_tilt := 0.0
	if weight.length() > 0.05:
		target_axis = Vector3.UP.cross(weight.normalized()).normalized()
		target_tilt = clamp(weight.length(), 0.0, 1.0) * max_tilt
		tilt_axis = tilt_axis.slerp(target_axis, clamp(delta * 3.0, 0.0, 1.0)).normalized()
	tilt = move_toward(tilt, target_tilt, delta * (0.22 if target_tilt > tilt else 0.12))
	var idle := Basis(Vector3(1, 0, 0.3).normalized(), sin(sway_t * 0.7) * 0.02)
	var b := Basis(tilt_axis, tilt) * idle
	transform = Transform3D(b, center)
	creak_cd -= delta
	if tilt > max_tilt * 0.6 and creak_cd <= 0.0 and contains(G.player.global_position):
		creak_cd = 6.0
		G.toast("The ground tilts under you!", Color(1.0, 0.8, 0.5))
