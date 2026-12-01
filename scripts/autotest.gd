extends Node
## Scripted smoke test, run with: godot --headless --fixed-fps 60 -- --autotest
## Drives the input layer through climbing, gliding, combat and the pack, and prints what happened.

var t := 0.0
var step := 0
var step_t := 0.0
var log_t := 0.0
var shots := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func say(s: String) -> void:
	print("[autotest %.1f] %s" % [t, s])


func _next() -> void:
	step += 1
	step_t = 0.0


func _press(a: String) -> void:
	G.inp._press(a)


func _release(a: String) -> void:
	G.inp._release(a)


func _physics_process(delta: float) -> void:
	t += delta
	step_t += delta
	var p = G.player
	var inp = G.inp
	if p == null or inp == null:
		return
	match step:
		0:
			if step_t > 0.5:
				G.hud._on_start()
				inp.joy_index = 1000
				say("started; player at %s state %d" % [p.global_position, p.state])
				var counts := {}
				for n in G.main.find_children("*", "GeometryInstance3D", true, false):
					var key: String = n.get_class()
					var par: Node = n.get_parent()
					while par and par != G.main and par.get_parent() != G.main:
						par = par.get_parent()
					key += " under " + (par.get_class() + ":" + str(par.get_script().resource_path.get_file() if par.get_script() else "") if par else "?")
					counts[key] = counts.get(key, 0) + 1
				for k in counts:
					say("  %4d %s" % [counts[k], k])
				_next()
		1:
			# Walk into the camp tree and climb it.
			p.global_position = Vector3(-3.2, 30.3, 8.0)
			G.cam.yaw = 0.0
			p.facing = 0.0
			inp.move = Vector2(0, 1)
			_next()
		2:
			inp.move = Vector2(0, 1)
			if fmod(step_t, 0.5) < 0.017:
				say("  climb: state %d pos %s n=%s st=%.0f" % [p.state, p.global_position.snapped(Vector3(0.1,0.1,0.1)), p.wall_n.snapped(Vector3(0.01,0.01,0.01)), p.stamina])
			if step_t > 4.0:
				say("climb test: state %d y=%.1f stamina=%.0f" % [p.state, p.global_position.y, p.stamina])
				inp.move = Vector2.ZERO
				_next()
		3:
			# Glide off the lookout toward the meadow.
			p.global_position = Vector3(-5, 46.4, -7.5)
			p.velocity = Vector3.ZERO
			p.state = p.S.AIR
			G.cam.yaw = 0.0
			p.facing = 0.0
			p.global_position = Vector3(-5, 46.4, -8.5)
			inp.move = Vector2(0, 1)
			_press("jump")
			_next()
		4:
			if step_t > 0.5 and step_t < 0.52:
				_press("jump")
			if step_t > 0.1:
				_release("jump")
			if fmod(step_t, 1.0) < 0.017:
				say("glide: state %d pos %s vy=%.1f" % [p.state, p.global_position.snapped(Vector3(0.1, 0.1, 0.1)), p.velocity.y])
			if step_t > 6.0:
				inp.move = Vector2.ZERO
				say("glide end: state %d pos %s on chunk %s" % [p.state, p.global_position, G.chunk_at(p.global_position).chunk_name if G.chunk_at(p.global_position) else "none"])
				_next()
		5:
			# Stand on the meadow in sight of the pack and see what it does.
			p.global_position = Vector3(4, 26.4, -50)
			p.velocity = Vector3.ZERO
			p.state = p.S.AIR
			p.hp = 100.0
			p.fall_speed = 0.0
			G.pack.lost_t = 0.0
			G.pack.awareness = 1.2
			G.pack.last_known = p.global_position
			G.pack._set_mode("hunt")
			_next()
		6:
			log_t -= delta
			if log_t <= 0.0:
				log_t = 2.0
				var ws := []
				for w in G.pack.wolves:
					var wc = w.my_chunk()
					ws.append("%s:%d@%.0fm[%s]" % [w.role, w.state, w.global_position.distance_to(p.global_position), wc.chunk_name if wc else "-"])
				say("hunt: mode %s player hp %.0f state %d | %s" % [G.pack.mode, p.hp, p.state, ", ".join(ws)])
			# Hold block now and then
			if fmod(step_t, 4.0) < 2.0:
				_press("block")
			else:
				_release("block")
			if step_t > 24.0:
				_release("block")
				_next()
		7:
			# Lock on the leader and shoot it with full draws.
			p.hp = 100.0
			var lc = G.pack.leader.my_chunk()
			if lc == null:
				lc = G.main.world.chunks["den"]
			p.global_position = lc.clamp_point(G.pack.leader.global_position + Vector3(0, 0.5, 12), 1.5) + Vector3(0, 0.5, 0)
			say("bow from %.1fm" % p.global_position.distance_to(G.pack.leader.global_position))
			p.velocity = Vector3.ZERO
			p.lock_target = G.pack.leader
			_next()
		8:
			var cycle := fmod(step_t, 1.2)
			if cycle < 0.85:
				_press("bow")
			else:
				if inp.held["bow"]:
					shots += 1
				_release("bow")
			if step_t > 12.0 or not G.pack.leader.alive():
				_release("bow")
				say("stats: %s" % G.stats)
				say("bow test: %d shots, leader hp %.0f/%.0f, leader state %s, pack mode %s" % [shots, G.pack.leader.hp, G.pack.leader.max_hp, G.pack.leader_state, G.pack.mode])
				_next()
		9:
			# Melee the nearest wolf.
			var w = null
			for x in G.pack.wolves:
				if x.alive():
					w = x
					break
			if w == null:
				say("no wolves left for melee")
				_next()
				return
			p.hp = 100.0
			p.global_position = w.global_position + Vector3(0, 0.3, 1.8)
			p.lock_target = w
			if fmod(step_t, 0.5) < 0.02:
				_press("attack")
			else:
				_release("attack")
			if step_t > 6.0:
				var alive: int = G.pack.living().size()
				say("melee test: wolves alive %d, mode %s" % [alive, G.pack.mode])
				_next()
		10:
			# Prey reactions: put a wolf next to the meadow birds and grazers.
			var cnt := {"bird_flee": 0, "grazer_bolt": 0, "crawler_frozen": 0}
			for pr in G.prey:
				if not is_instance_valid(pr) or not pr.alive():
					continue
				if pr.kind == pr.K.BIRD and pr.state == "flee":
					cnt.bird_flee += 1
				if pr.kind == pr.K.GRAZER and (pr.state == "bolt" or pr.state == "leap"):
					cnt.grazer_bolt += 1
				if pr.kind == pr.K.CRAWLER and pr.frozen:
					cnt.crawler_frozen += 1
			say("prey reactions now: %s" % cnt)
			say("loot: %s" % G.loot)
			say("stats: %s" % G.stats)
			# Finish: walk into the way down
			p.global_position = G.main.world.way_down + Vector3(0, 0.5, 0)
			_next()
		11:
			if step_t > 1.0:
				say("finished flag: %s" % G.finished)
				say("DONE")
				get_tree().quit()
