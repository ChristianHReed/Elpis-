extends Node3D
## Third-person orbit camera. Drag to look; it frames a locked target and follows the glide direction.

var yaw := PI
var pitch := -0.28
var arm: SpringArm3D
var camera: Camera3D
var dist := 5.5
var sens := 0.0055
var idle_look := 0.0
var shake := 0.0
var excluded := false


func _ready() -> void:
	G.cam = self
	arm = SpringArm3D.new()
	arm.spring_length = dist
	arm.collision_mask = G.L_WORLD
	arm.margin = 0.3
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	arm.shape = sph
	add_child(arm)
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.1
	camera.far = 1400.0
	arm.add_child(camera)
	camera.current = true


func forward_flat() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func right_flat() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


func cam_forward() -> Vector3:
	return -camera.global_transform.basis.z


func add_shake(a: float) -> void:
	shake = max(shake, a)


func _process(delta: float) -> void:
	var p = G.player
	if p == null:
		return
	if not excluded:
		excluded = true
		arm.add_excluded_object(p.get_rid())
	var l: Vector2 = G.inp.take_look() if G.inp else Vector2.ZERO
	var scale: float = 1080.0 / max(get_viewport().get_visible_rect().size.y, 1.0)
	yaw -= l.x * sens * scale
	pitch = clamp(pitch - l.y * sens * scale, -1.25, 0.75)
	if l.length() > 0.5:
		idle_look = 0.0
	else:
		idle_look += delta

	var target_dist := 5.5
	if p.is_climbing():
		target_dist = 4.6
	elif p.is_gliding():
		target_dist = 6.8
	if p.lock_target and is_instance_valid(p.lock_target):
		# Turn to keep player and target in frame.
		var to: Vector3 = p.lock_target.global_position - p.global_position
		to.y = 0
		if to.length() > 0.5:
			var want := atan2(-to.x, -to.z)
			yaw = lerp_angle(yaw, want, delta * 3.0)
		target_dist = 6.5
	elif p.is_gliding() and idle_look > 0.6:
		var v: Vector3 = p.velocity
		v.y = 0
		if v.length() > 1.0:
			yaw = lerp_angle(yaw, atan2(-v.x, -v.z), delta * 1.2)
	dist = lerp(dist, target_dist, delta * 3.0)
	arm.spring_length = dist

	var focus: Vector3 = p.global_position + Vector3(0, 1.55, 0)
	global_position = global_position.lerp(focus, clamp(delta * 12.0, 0.0, 1.0))
	if global_position.distance_to(focus) > 8.0:
		global_position = focus
	rotation = Vector3(pitch, yaw, 0)
	shake = move_toward(shake, 0.0, delta * 2.5)
	camera.h_offset = randf_range(-1, 1) * shake * 0.15
	camera.v_offset = 0.35 + randf_range(-1, 1) * shake * 0.15
