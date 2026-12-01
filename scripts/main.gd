extends Node3D
## Sets up the Forest prototype: light and sky, the canopy chunk, the diver, the wolf pack and prey.

const WorldScript := preload("res://scripts/world.gd")
const WindScript := preload("res://scripts/wind.gd")
const PlayerScript := preload("res://scripts/player.gd")
const CamScript := preload("res://scripts/camera_rig.gd")
const PackScript := preload("res://scripts/pack.gd")
const PreyScript := preload("res://scripts/prey.gd")
const HudScript := preload("res://scripts/hud.gd")
const TouchScript := preload("res://scripts/touch_controls.gd")

var world: Node3D
var sun: DirectionalLight3D
var env: Environment


func _ready() -> void:
	G.reset()
	G.main = self
	randomize()
	_environment()
	world = WorldScript.new()
	add_child(world)
	world.build()
	var wind: Node3D = WindScript.new()
	add_child(wind)

	var player: CharacterBody3D = PlayerScript.new()
	add_child(player)
	player.global_position = world.lift_point
	player.safe_pos = world.lift_point
	player.facing = -24.0 * PI / 180.0
	var cam: Node3D = CamScript.new()
	add_child(cam)
	cam.yaw = -24.0 * PI / 180.0
	cam.global_position = player.global_position + Vector3(0, 1.5, 0)

	var pack: Node = PackScript.new()
	G.pack = pack
	add_child(pack)
	pack.spawn(world.chunks["den"])
	_spawn_prey()

	add_child(load("res://scripts/sfx.gd").new())
	var hud: CanvasLayer = HudScript.new()
	add_child(hud)
	var tl := CanvasLayer.new()
	tl.layer = 4
	add_child(tl)
	var touch: Control = TouchScript.new()
	tl.add_child(touch)
	touch.enabled = false
	get_viewport().size_changed.connect(apply_quality)
	apply_quality()
	_debug_teleport()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/autotest.gd").new())


func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.2, 0.5, 0.95)
	sm.sky_horizon_color = Color(0.82, 0.92, 1.0)
	sm.ground_horizon_color = Color(0.62, 0.74, 0.8)
	sm.ground_bottom_color = Color(0.2, 0.3, 0.36)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.62, 0.7)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.6, 0.74, 0.84)
	env.fog_density = 0.0036
	env.fog_sky_affect = 0.15
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 35, 0)
	sun.light_color = Color(1.0, 0.94, 0.8)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_bias = 0.08
	add_child(sun)


## Web test helper: ?at=meadow (or any chunk name, or "lookout") starts the diver there.
func _debug_teleport() -> void:
	if not OS.has_feature("web"):
		return
	var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('at') || ''", true)
	if typeof(q) != TYPE_STRING:
		return
	q = q.replace("_", " ")
	var pq = JavaScriptBridge.eval("new URLSearchParams(location.search).get('pos') || ''", true)
	if typeof(pq) == TYPE_STRING and pq.count(",") == 2:
		var v: PackedFloat64Array = pq.split_floats(",")
		G.player.global_position = Vector3(v[0], v[1], v[2])
	if q == "camp":
		G.player.global_position = world.camp_point
	elif q == "lookout":
		G.player.global_position = world.lookout
	elif world.chunks.has(q):
		G.player.global_position = world.chunks[q].random_point(3.0) + Vector3(0, 0.5, 0)
	var dq = JavaScriptBridge.eval("new URLSearchParams(location.search).get('debug') || ''", true)
	if typeof(dq) == TYPE_STRING and dq == "1":
		var tm := Timer.new()
		tm.wait_time = 0.5
		tm.autostart = true
		tm.timeout.connect(func(): print("DBG yaw=%.2f pos=%s" % [G.cam.yaw, G.player.global_position.snapped(Vector3(0.1, 0.1, 0.1))]))
		add_child(tm)
	var sq = JavaScriptBridge.eval("new URLSearchParams(location.search).get('shadows') || ''", true)
	if typeof(sq) == TYPE_STRING and sq == "0":
		G.shadows = false
		apply_quality()
	var ptq = JavaScriptBridge.eval("new URLSearchParams(location.search).get('pitch') || ''", true)
	if typeof(ptq) == TYPE_STRING and ptq != "":
		G.cam.pitch = deg_to_rad(float(ptq))
	var yq = JavaScriptBridge.eval("new URLSearchParams(location.search).get('yaw') || ''", true)
	if typeof(yq) == TYPE_STRING and yq != "":
		G.cam.yaw = deg_to_rad(float(yq))


func apply_quality() -> void:
	var h := float(get_viewport().get_visible_rect().size.y)
	# Render the 3D view at about 820 lines on big screens; the UI stays sharp.
	get_viewport().scaling_3d_scale = clamp(820.0 / max(h, 1.0), 0.5, 1.0)
	if sun:
		sun.shadow_enabled = G.shadows


func _spawn_prey() -> void:
	var w := world
	var birds := [["high grove", 5, Color(0.95, 0.3, 0.25)], ["meadow", 5, Color(0.3, 0.6, 0.95)],
		["step west", 3, Color(1.0, 0.8, 0.2)], ["low grove", 3, Color(0.95, 0.3, 0.25)], ["den", 3, Color(1.0, 0.8, 0.2)]]
	for b in birds:
		var c: Node = w.chunks[b[0]]
		var center: Vector3 = c.random_point(2.5)
		for i in b[1]:
			var bird: Node3D = PreyScript.new()
			add_child(bird)
			var perch: Vector3 = c.clamp_point(center + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)), 1.0)
			bird.setup_bird(perch + Vector3(0, 0.0, 0), b[2])
			G.prey.append(bird)
	for h in [["meadow", 4], ["low grove", 3]]:
		var herd := {}
		for i in h[1]:
			var g: Node3D = PreyScript.new()
			add_child(g)
			g.setup_grazer(w.chunks[h[0]], herd)
			G.prey.append(g)
	var trunks := [[Vector3(-6, 0, -49), 2.45, 27.0, 40.0, 3], [Vector3(6, 0, -40), 1.9, 27.0, 34.0, 2],
		[Vector3(10, 0, -97), 2.8, 15.0, 30.0, 3], [Vector3(-36, 0, -24), 2.1, 25.0, 36.0, 2]]
	for tr in trunks:
		for i in tr[4]:
			var cr: Node3D = PreyScript.new()
			add_child(cr)
			cr.setup_crawler(tr[0], tr[1], tr[2], tr[3])
			G.prey.append(cr)


func _process(_delta: float) -> void:
	if G.inp and G.inp.just_pressed("pause"):
		if G.hud.pause_menu:
			G.hud.close_pause()
		else:
			G.hud.open_pause()
	if G.started and not G.finished and G.player:
		var p: Vector3 = G.player.global_position
		var wd: Vector3 = world.way_down
		if Vector2(p.x - wd.x, p.z - wd.z).length() < 2.3 and abs(p.y - wd.y) < 2.0:
			G.hud.finish()


## A tiny freeze on solid hits: makes blows feel heavy.
func hit_pause(dur := 0.06) -> void:
	Engine.time_scale = 0.08
	get_tree().create_timer(dur, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


## A quick burst of sparks / fur at a hit point.
func spark(pos: Vector3, color := Color(1.0, 0.9, 0.6)) -> void:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.05
	m.height = 0.1
	m.radial_segments = 4
	m.rings = 2
	p.mesh = m
	p.material_override = Toon.mat(color, false, false, 1.2)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 12
	p.lifetime = 0.45
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func on_player_respawn() -> void:
	var pk = G.pack
	if pk and pk.mode != "broken":
		pk.awareness = 0.0
		pk.lost_t = 99.0


func restart() -> void:
	G.reset()
	get_tree().reload_current_scene()
