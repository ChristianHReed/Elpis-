extends CharacterBody3D
## A flying squirrel wolf: runs on the land chunks, glides between them, lunges with a readable wind-up.
## Its tactics come from the pack leader (pack.gd); on its own it is simple.

enum W {IDLE, MOVE, WINDUP, LUNGE, RECOVER, LEAP, STAGGER, HOWL, DEAD}

var pack: Node
var is_leader := false
var hp := 60.0
var max_hp := 60.0
var state := W.IDLE
var t := 0.0
var goal := Vector3.ZERO
var has_goal := false
var face_point := Vector3.ZERO
var face_set := false
var run_speed := 8.5
var role := ""
var pending_attack := false
var pending_t := 0.0
var attack_knock := 7.0
var attack_dmg := 14.0
var attack_dir := Vector3.ZERO
var hit_done := false
var windup_len := 0.55
var leap_a := Vector3.ZERO
var leap_b := Vector3.ZERO
var leap_c := Vector3.ZERO
var leap_t := 0.0
var leap_dur := 1.0
var leap_delay := -1.0
var leap_target := Vector3.ZERO
var heading := 0.0
var flash := 0.0
var ack := 0.0
var aim_height := 0.6
var hit_radius := 0.75
var scattered := false
var solo_cd := 0.0
var hesitate := 0.0
var air_t := 0.0
var dead_t := 0.0

var model: Node3D
var body_pivot: Node3D
var head: Node3D
var tail: Node3D
var legs: Array = []
var mem_l: Node3D
var mem_r: Node3D
var mat: ShaderMaterial
var eye_mat: ShaderMaterial
var ring: MeshInstance3D
var ring_t := -1.0
var anim_t := 0.0


func setup(leader: bool, p: Node) -> void:
	is_leader = leader
	pack = p
	if leader:
		max_hp = 190.0
		hit_radius = 0.95
		aim_height = 0.8
		run_speed = 8.0
		attack_dmg = 20.0
		attack_knock = 9.0
		windup_len = 0.65
	hp = max_hp


func _ready() -> void:
	collision_layer = G.L_CREATURE
	collision_mask = G.L_WORLD
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.45
	sh.height = 1.2
	cs.shape = sh
	cs.position = Vector3(0, 0.6, 0)
	add_child(cs)
	_build()
	G.wolves.append(self)
	var blob := preload("res://scripts/blob_shadow.gd").new()
	blob.setup(self, 0.85 if is_leader else 0.65)
	add_child(blob)


func _build() -> void:
	var fur := Color(0.5, 0.45, 0.42) if not is_leader else Color(0.9, 0.86, 0.76)
	var belly := Color(0.8, 0.74, 0.62)
	var stripe := Color(0.28, 0.22, 0.2) if not is_leader else Color(0.85, 0.25, 0.15)
	model = Node3D.new()
	add_child(model)
	var s := 1.35 if is_leader else 1.0
	model.scale = Vector3(s, s, s)
	body_pivot = Node3D.new()
	body_pivot.position = Vector3(0, 0.62, 0)
	model.add_child(body_pivot)
	mat = Toon.mat(fur, true, true, 0.0, true)
	var body := Toon.capsule(0.32, 1.3, Color.WHITE)
	body.material_override = mat
	body.rotation = Vector3(PI * 0.5, 0, 0)
	body_pivot.add_child(body)
	var bel := Toon.capsule(0.22, 0.9, belly, false)
	bel.rotation = Vector3(PI * 0.5, 0, 0)
	bel.position = Vector3(0, -0.14, 0)
	body_pivot.add_child(bel)
	var crest := Toon.box(Vector3(0.12, 0.1, 1.0), stripe, true)
	crest.position = Vector3(0, 0.3, 0.05)
	body_pivot.add_child(crest)
	head = Node3D.new()
	head.position = Vector3(0, 0.22, -0.72)
	body_pivot.add_child(head)
	var skull := Toon.sphere(0.26, Color.WHITE, 7, 4)
	skull.material_override = mat
	head.add_child(skull)
	var snout := Toon.box(Vector3(0.2, 0.18, 0.34), fur.darkened(0.1), true)
	snout.position = Vector3(0, -0.06, -0.3)
	head.add_child(snout)
	var nose := Toon.box(Vector3(0.09, 0.07, 0.06), Color(0.1, 0.08, 0.08))
	nose.position = Vector3(0, -0.02, -0.48)
	head.add_child(nose)
	for side in [-1, 1]:
		var ear := Toon.cyl(0.0, 0.1, 0.28, fur.darkened(0.15), 4)
		ear.position = Vector3(side * 0.14, 0.26, 0.04)
		ear.rotation = Vector3(0, 0, side * -0.25)
		head.add_child(ear)
		var eye := Toon.sphere(0.045, Color(1.0, 0.75, 0.2), 5, 3, false)
		eye_mat = Toon.mat(Color(1.0, 0.7, 0.15), false, false, 0.6, true) if eye_mat == null else eye_mat
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.12, 0.06, -0.2)
		head.add_child(eye)
	# Big bushy squirrel tail
	tail = Node3D.new()
	tail.position = Vector3(0, 0.15, 0.62)
	body_pivot.add_child(tail)
	var tl := Toon.sphere(0.24, fur.lightened(0.12), 7, 4)
	tl.position = Vector3(0, 0.3, 0.32)
	tl.scale = Vector3(0.9, 1.0, 1.9)
	tl.rotation = Vector3(0.75, 0, 0)
	tail.add_child(tl)
	var tip := Toon.sphere(0.19, stripe, 6, 3)
	tip.position = Vector3(0, 0.68, 0.62)
	tip.scale = Vector3(0.9, 1.1, 1.2)
	tail.add_child(tip)
	# Legs
	for z in [-0.42, 0.42]:
		for x in [-0.2, 0.2]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.55, z)
			model.add_child(leg)
			var lm := Toon.capsule(0.08, 0.6, fur.darkened(0.2))
			lm.position = Vector3(0, -0.28, 0)
			leg.add_child(lm)
			legs.append(leg)
	# Gliding membranes between front and back legs
	var mem_col := Color(0.72, 0.42, 0.25) if not is_leader else Color(0.85, 0.35, 0.2)
	for side in [-1, 1]:
		var mp := Node3D.new()
		mp.position = Vector3(side * 0.25, 0.6, 0)
		model.add_child(mp)
		var mm := Toon.box(Vector3(0.9, 0.03, 0.85), mem_col, true)
		mm.position = Vector3(side * 0.45, 0, 0)
		mp.add_child(mm)
		if side < 0:
			mem_l = mp
		else:
			mem_r = mp
	# Command ring (the leader's bark)
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 16
	tm.ring_segments = 4
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(1.0, 0.55, 0.2, 0.8)
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	ring.top_level = true
	# Bake the rigid parts into one mesh each (body, head, tail) to save draw calls.
	Toon.bake(body_pivot, body_pivot.get_children().filter(func(n): return n is MeshInstance3D), mat)
	Toon.bake(head, head.get_children().filter(func(n): return n is MeshInstance3D and n.material_override != eye_mat), mat)
	Toon.bake(tail, tail.get_children().filter(func(n): return n is MeshInstance3D), mat)
	mat.set_shader_parameter("albedo", Color.WHITE)
	Toon.slim(model, [mat, Toon.mat(mem_col, true)], 110.0)


func alive() -> bool:
	return state != W.DEAD


func weight_on() -> float:
	return 0.5 if state != W.LEAP and state != W.DEAD and is_on_floor() else 0.0


func my_chunk() -> Node:
	return G.chunk_at(global_position)


func set_goal(p: Vector3) -> void:
	goal = p
	has_goal = true


func clear_goal() -> void:
	has_goal = false


func face(p: Vector3) -> void:
	face_point = p
	face_set = true


func busy() -> bool:
	return state in [W.WINDUP, W.LUNGE, W.LEAP, W.STAGGER, W.DEAD, W.HOWL] or leap_delay >= 0.0


func can_reach(c: Node) -> bool:
	var mine := my_chunk()
	if mine == null:
		return true
	return G.chunk_link(mine, c)


## Leap toward chunk c, through other chunks if it's out of reach. Returns false if no route.
func travel_to(c: Node, spot: Vector3, delay := 0.0) -> bool:
	var mine := my_chunk()
	if mine == null or mine == c:
		return false
	if G.chunk_link(mine, c):
		leap_to(spot, delay)
		return true
	var hop := G.next_hop(mine, c)
	if hop == null:
		return false
	leap_to(hop.clamp_point(hop.center + (c.center - hop.center).normalized() * hop.radius, 2.0), delay)
	return true


## Schedule a glide-leap to a point (usually on another chunk).
func leap_to(p: Vector3, delay := 0.0) -> void:
	if state == W.DEAD or state == W.LEAP:
		return
	leap_target = p
	leap_delay = delay


func _begin_leap() -> void:
	G.sound("flutter", global_position, -8.0, 0.2)
	leap_a = global_position
	leap_b = leap_target
	var d := leap_a.distance_to(leap_b)
	var mid := (leap_a + leap_b) * 0.5
	leap_c = mid + Vector3(0, max(leap_a.y, leap_b.y) - mid.y + 2.0 + d * 0.12, 0)
	leap_dur = d / 12.0 + 0.35
	leap_t = 0.0
	state = W.LEAP
	pending_attack = false


func howl() -> void:
	G.sound("leader_bark", global_position + Vector3(0, 1.0, 0), 4.0)
	state = W.HOWL
	t = 0.0
	ring_t = 0.0
	ring.visible = true


func order_ack() -> void:
	ack = 1.0


func start_attack(knock: float, dmg_mult := 1.0) -> void:
	if state == W.DEAD or state == W.LEAP:
		return
	pending_attack = true
	pending_t = 0.0
	attack_knock = knock
	attack_dmg = (20.0 if is_leader else 14.0) * dmg_mult


func _start_windup() -> void:
	G.sound("snarl", global_position + Vector3(0, 0.7, 0), 2.0 if is_leader else -1.0)
	state = W.WINDUP
	t = 0.0
	pending_attack = false
	hit_done = false


func take_damage(amount: float, from: Vector3, knock: Vector3, ranged := false) -> void:
	if state == W.DEAD:
		return
	hp -= amount
	flash = 1.0
	G.sound("yelp", global_position + Vector3(0, 0.7, 0), -3.0, 0.15)
	if pack:
		pack.on_wolf_hurt(self, ranged)
	if hp <= 0.0:
		_die()
		return
	if state == W.LEAP:
		return
	var was_winding := state == W.WINDUP
	if state != W.LUNGE or ranged:
		state = W.STAGGER
		t = 0.0
		velocity = knock * (0.6 if is_leader else 1.0) + Vector3(0, 2.0, 0)
	if was_winding:
		pending_attack = false


func _die() -> void:
	state = W.DEAD
	dead_t = 0.0
	collision_layer = 0
	pending_attack = false
	if pack:
		pack.on_wolf_dead(self)
	G.loot["hide"] += 1
	G.toast("+1 wolf membrane (glider gear)" if not is_leader else "+1 leader's pelt", Color(1.0, 0.85, 0.6))


# ---------- Senses (used by the pack) ----------

## Returns how strongly this wolf senses the player right now: {sight, sound, scent}.
func sense_player() -> Dictionary:
	var out := {"sight": 0.0, "sound": 0.0, "scent": 0.0}
	var p = G.player
	if state == W.DEAD or p == null or p.is_down():
		return out
	var to: Vector3 = p.chest() - (global_position + Vector3(0, 0.9, 0))
	var d := to.length()
	var sight := 26.0 if not p.sneaking else 12.0
	if is_leader:
		sight *= 1.25
	if d < sight:
		var fwd := Vector3(-sin(heading), 0, -cos(heading))
		var flat := Vector3(to.x, 0, to.z).normalized()
		if fwd.dot(flat) > -0.25 or d < 4.0:
			if not G.ray(global_position + Vector3(0, 0.9, 0), p.chest()):
				out.sight = 1.0 - d / sight * 0.6
	if d < p.noise:
		out.sound = 1.0
	if d < 36.0 and G.wind.downwind(p.global_position, global_position) > 0.7:
		out.scent = 1.0 - d / 36.0 * 0.5
	return out


# ---------- Update ----------

func _physics_process(delta: float) -> void:
	anim_t += delta
	flash = max(flash - delta * 4.0, 0.0)
	ack = max(ack - delta * 2.0, 0.0)
	mat.set_shader_parameter("flash", flash * 0.8)
	eye_mat.set_shader_parameter("emission_strength", 0.6 + ack * 4.0 + (1.5 if state == W.WINDUP else 0.0))
	_update_ring(delta)
	if state == W.DEAD:
		_dead(delta)
		return
	if not G.started:
		_animate(delta)
		return
	t += delta
	if leap_delay >= 0.0:
		leap_delay -= delta
		if leap_delay < 0.0:
			_begin_leap()

	match state:
		W.IDLE, W.MOVE:
			_locomotion(delta)
			if pending_attack:
				pending_t += delta
				var p = G.player
				var to: Vector3 = p.global_position - global_position
				if abs(to.y) < 2.2 and Vector2(to.x, to.z).length() < 3.4:
					_start_windup()
				elif pending_t > 3.0:
					pending_attack = false
		W.WINDUP:
			var to: Vector3 = G.player.global_position - global_position
			_turn_to(atan2(-to.x, -to.z), delta, 10.0)
			velocity.x = move_toward(velocity.x, 0, delta * 30)
			velocity.z = move_toward(velocity.z, 0, delta * 30)
			velocity.y -= 18.0 * delta
			move_and_slide()
			if t > windup_len:
				state = W.LUNGE
				t = 0.0
				to.y = 0
				attack_dir = to.normalized() if to.length() > 0.1 else Vector3(-sin(heading), 0, -cos(heading))
				velocity = attack_dir * 13.0 + Vector3(0, 3.2, 0)
				G.stats.lunges += 1
				G.sound("bark%d" % (randi() % 2), global_position + Vector3(0, 0.7, 0), 0.0)
		W.LUNGE:
			velocity.y -= 18.0 * delta
			move_and_slide()
			var p = G.player
			if not hit_done and p.chest().distance_to(global_position + Vector3(0, 0.7, 0)) < 1.6:
				hit_done = true
				p.take_hit(attack_dmg, global_position, attack_dir * attack_knock)
				G.stats.hits_on_player += 1
			if t > 0.42:
				state = W.RECOVER
				t = 0.0
		W.RECOVER:
			velocity.x = move_toward(velocity.x, 0, delta * 20)
			velocity.z = move_toward(velocity.z, 0, delta * 20)
			velocity.y -= 18.0 * delta
			move_and_slide()
			if t > 0.65:
				state = W.MOVE
		W.STAGGER:
			velocity.x = move_toward(velocity.x, 0, delta * 12)
			velocity.z = move_toward(velocity.z, 0, delta * 12)
			velocity.y -= 18.0 * delta
			move_and_slide()
			if t > 0.45:
				state = W.MOVE
		W.HOWL:
			velocity = Vector3(0, velocity.y - 18.0 * delta, 0)
			move_and_slide()
			if t > 0.6:
				state = W.MOVE
		W.LEAP:
			_leap(delta)

	# Knocked off an edge: spread the membranes and glide to the nearest chunk.
	if state != W.LEAP and not is_on_floor():
		air_t += delta
		if air_t > 0.5 and velocity.y < -3.0:
			var c := G.chunk_near(global_position + Vector3(0, -3, 0))
			if c:
				leap_target = c.random_point(2.5)
				_begin_leap()
	else:
		air_t = 0.0
	if global_position.y < -30.0:
		var c: Node = G.chunks[0]
		global_position = c.random_point(2.0)
	_animate(delta)


func _locomotion(delta: float) -> void:
	var desired := Vector3.ZERO
	var speed := run_speed
	if pack and pack.mode == "patrol":
		speed = 3.2 if not is_leader else 2.8
	if hesitate > 0.0:
		hesitate -= delta
		speed = 0.0
	var target := G.player.global_position if pending_attack else goal
	if has_goal or pending_attack:
		var to := target - global_position
		to.y = 0
		var d := to.length()
		if d > 0.7:
			desired = to / d * speed * clamp(d / 2.5, 0.35, 1.0)
	# Keep apart from packmates.
	for o in G.wolves:
		if o == self or not o.alive():
			continue
		var away: Vector3 = global_position - o.global_position
		away.y = 0
		var ad := away.length()
		if ad < 1.8 and ad > 0.01:
			desired += away / ad * (1.8 - ad) * 3.0
	# Don't run off the edge.
	if desired.length() > 0.1:
		var ahead := global_position + desired.normalized() * 1.3 + Vector3(0, 1.0, 0)
		if not G.ray(ahead, ahead + Vector3(0, -3.5, 0)):
			desired = Vector3.ZERO
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(desired, delta * 28.0)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y -= 18.0 * delta
	var c := my_chunk()
	if c and c.has_method("slide_accel"):
		velocity += c.slide_accel(global_position) * delta * 0.3
	move_and_slide()
	state = W.MOVE if hv.length() > 0.3 else W.IDLE
	if face_set and hv.length() < 1.5:
		var f := face_point - global_position
		_turn_to(atan2(-f.x, -f.z), delta, 6.0)
	elif hv.length() > 0.3:
		_turn_to(atan2(-hv.x, -hv.z), delta, 10.0)


func _turn_to(want: float, delta: float, rate: float) -> void:
	heading = lerp_angle(heading, want, clamp(delta * rate, 0.0, 1.0))


func _leap(delta: float) -> void:
	leap_t += delta / leap_dur
	var u: float = clamp(leap_t, 0.0, 1.0)
	var p := leap_a.lerp(leap_c, u).lerp(leap_c.lerp(leap_b, u), u)
	var prev := global_position
	global_position = p
	velocity = (p - prev) / max(delta, 0.001)
	var hv := Vector3(velocity.x, 0, velocity.z)
	if hv.length() > 0.5:
		_turn_to(atan2(-hv.x, -hv.z), delta, 8.0)
	if leap_t >= 1.0:
		state = W.MOVE
		velocity = Vector3.ZERO
		air_t = 0.0


func _dead(delta: float) -> void:
	dead_t += delta
	model.rotation.z = lerp(model.rotation.z, PI * 0.5, clamp(delta * 6.0, 0.0, 1.0))
	if not is_on_floor() and dead_t < 6.0:
		velocity.y -= 18.0 * delta
		velocity.x *= 0.95
		velocity.z *= 0.95
		move_and_slide()
	if dead_t > 20.0:
		visible = false
		set_physics_process(false)


func _update_ring(delta: float) -> void:
	if ring_t < 0.0:
		return
	ring_t += delta
	var k := ring_t / 0.9
	ring.global_position = global_position + Vector3(0, 0.3, 0)
	var r: float = 1.0 + k * 14.0
	ring.scale = Vector3(r, 1.0 + k * 3.0, r)
	(ring.material_override as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - k)
	if k >= 1.0:
		ring_t = -1.0
		ring.visible = false


func _animate(delta: float) -> void:
	model.rotation.y = heading
	var hv := Vector3(velocity.x, 0, velocity.z).length()
	var run: float = clamp(hv / run_speed, 0.0, 1.0)
	var gait := sin(anim_t * 13.0) * run
	var spread := 0.15
	var body_pitch := 0.0
	var head_pitch := 0.0
	match state:
		W.LEAP:
			spread = 1.0
			gait = 0.0
			body_pitch = clamp(-velocity.y * 0.04, -0.4, 0.4)
		W.WINDUP:
			body_pitch = 0.25
			head_pitch = 0.3
			gait = sin(anim_t * 30.0) * 0.1
		W.LUNGE:
			spread = 0.6
			body_pitch = -0.2
		W.HOWL:
			head_pitch = -0.9
			body_pitch = -0.15
	if not is_on_floor() and state != W.LEAP and state != W.DEAD:
		spread = 0.8
	for i in legs.size():
		var ph := gait if i % 2 == 0 else -gait
		legs[i].rotation.x = ph * 0.8 + (spread * (1.2 if i < 2 else -1.2) if spread > 0.5 else 0.0)
	mem_l.scale.x = lerp(mem_l.scale.x, spread, clamp(delta * 8.0, 0.0, 1.0))
	mem_r.scale.x = mem_l.scale.x
	body_pivot.rotation.x = lerp(body_pivot.rotation.x, body_pitch, clamp(delta * 10.0, 0.0, 1.0))
	head.rotation.x = lerp(head.rotation.x, -head_pitch, clamp(delta * 10.0, 0.0, 1.0))
	tail.rotation.x = sin(anim_t * 3.0) * 0.15 - run * 0.3
	body_pivot.position.y = 0.62 + abs(gait) * 0.08 - (0.12 if state == W.WINDUP else 0.0)
