extends Node3D
## Shaft wind: a slowly turning base direction (it carries scent) and periodic gusts.
## Gusts are announced by streaming leaves and the HUD wind marker before they hit.

enum Phase {CALM, WARNING, GUST}

var angle := 0.6            ## Direction the wind blows toward, radians around Y.
var target_angle := 0.6
var phase := Phase.CALM
var phase_t := 0.0
var calm_len := 12.0
var gust_power := 0.0       ## 0..1 envelope of the current gust.
var turn_timer := 25.0
var leaves: CPUParticles3D

const WARN_LEN := 2.2
const GUST_LEN := 2.8
const GUST_FORCE := 15.0


func _ready() -> void:
	G.wind = self
	calm_len = randf_range(10.0, 16.0)
	leaves = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.1)
	leaves.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.9, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.material_override = m
	leaves.amount = 60
	leaves.lifetime = 2.5
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(18, 8, 18)
	leaves.gravity = Vector3.ZERO
	leaves.initial_velocity_min = 2.0
	leaves.initial_velocity_max = 4.0
	leaves.spread = 15.0
	leaves.angular_velocity_min = -200
	leaves.angular_velocity_max = 200
	leaves.local_coords = false
	add_child(leaves)


func dir() -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


func gusting() -> bool:
	return phase == Phase.GUST


func warning() -> bool:
	return phase == Phase.WARNING


func _process(delta: float) -> void:
	phase_t += delta
	match phase:
		Phase.CALM:
			gust_power = move_toward(gust_power, 0.0, delta * 2.0)
			if phase_t > calm_len:
				phase = Phase.WARNING
				phase_t = 0.0
		Phase.WARNING:
			gust_power = move_toward(gust_power, 0.25, delta * 0.5)
			if phase_t > WARN_LEN:
				phase = Phase.GUST
				phase_t = 0.0
		Phase.GUST:
			gust_power = sin(clamp(phase_t / GUST_LEN, 0.0, 1.0) * PI)
			if phase_t > GUST_LEN:
				phase = Phase.CALM
				phase_t = 0.0
				calm_len = randf_range(11.0, 19.0)

	turn_timer -= delta
	if turn_timer <= 0.0:
		turn_timer = randf_range(22.0, 38.0)
		target_angle = angle + randf_range(-1.6, 1.6)
	angle = lerp_angle(angle, target_angle, delta * 0.15)

	# Leaves follow the camera and stream with the wind; thicker and faster before and during gusts.
	if G.cam:
		leaves.global_position = G.cam.global_position + dir() * -6.0
	var spd := 3.0 + gust_power * 14.0
	leaves.direction = dir() + Vector3(0, 0.05, 0)
	leaves.initial_velocity_min = spd * 0.8
	leaves.initial_velocity_max = spd * 1.2
	leaves.speed_scale = 1.0


## Horizontal gust acceleration for something with the given exposure (0 sheltered .. 1 fully exposed).
func gust_force(exposure: float) -> Vector3:
	if phase != Phase.GUST:
		return Vector3.ZERO
	return dir() * GUST_FORCE * gust_power * exposure


## Upward lift from updraft columns at a position.
func lift_at(pos: Vector3) -> float:
	var lift := 0.0
	for u in G.updrafts:
		var d := Vector2(pos.x - u.pos.x, pos.z - u.pos.z).length()
		if d < u.radius and pos.y > u.pos.y - 2.0 and pos.y < u.pos.y + u.height:
			lift = max(lift, u.strength * (1.0 - d / u.radius * 0.5))
	return lift


## True if wind carries scent from `from` toward `to` (to is downwind of from).
func downwind(from: Vector3, to: Vector3) -> float:
	var v := to - from
	v.y = 0.0
	if v.length() < 0.01:
		return 1.0
	return v.normalized().dot(dir())
