extends Node3D
## Forest prey that react to the wolf pack, which makes them an early warning system:
## birds burst into the air first, grazers bolt in one direction away from the pack,
## bark crawlers freeze on the trunks: the last sign before the pack arrives.
## They react to you differently (short hops, trotting off, scuttling), so the signs can be read.

enum K {BIRD, GRAZER, CRAWLER}

var kind := K.BIRD
var hp := 10.0
var dead := false
var dead_t := 0.0
var velocity := Vector3.ZERO
var aim_height := 0.2
var hit_radius := 0.4
var state := "idle"
var t := 0.0
var timer := 0.0
var home := Vector3.ZERO
var chunk: Node = null
var herd: Dictionary = {}
var heading := 0.0
var goal := Vector3.ZERO
var flush_delay := -1.0
var circle_a := 0.0
var leap_a := Vector3.ZERO
var leap_b := Vector3.ZERO
var leap_c := Vector3.ZERO
var leap_t := 0.0
var leap_dur := 1.0
# crawler on a trunk
var trunk_c := Vector3.ZERO
var trunk_r := 2.0
var ang := 0.0
var y_lo := 0.0
var y_hi := 0.0
var climb_dir := 1.0
var frozen := false
var flash_v := 0.0

var model: Node3D
var wings: Array = []
var legs: Array = []
var mat: ShaderMaterial
var area: Area3D
var anim_t := 0.0


func setup_bird(perch: Vector3, color: Color) -> void:
	kind = K.BIRD
	hp = 8.0
	home = perch
	position = perch
	aim_height = 0.15
	model = Node3D.new()
	add_child(model)
	mat = Toon.mat(color, true, true, 0.0, true)
	var b := Toon.sphere(0.16, Color.WHITE, 6, 4)
	b.material_override = mat
	b.scale = Vector3(1, 0.9, 1.4)
	model.add_child(b)
	var beak := Toon.cyl(0.0, 0.04, 0.12, Color(1.0, 0.75, 0.2), 4, false)
	beak.rotation = Vector3(-PI * 0.5, 0, 0)
	beak.position = Vector3(0, 0.03, -0.24)
	model.add_child(beak)
	for side in [-1, 1]:
		var w := Node3D.new()
		w.position = Vector3(side * 0.1, 0.05, 0)
		model.add_child(w)
		var wm := Toon.box(Vector3(0.32, 0.02, 0.2), color.darkened(0.2))
		wm.position = Vector3(side * 0.16, 0, 0)
		w.add_child(wm)
		wings.append(w)
	_area(0.35)
	heading = randf() * TAU
	Toon.bake(model, model.get_children().filter(func(n): return n is MeshInstance3D), mat)
	mat.set_shader_parameter("albedo", Color.WHITE)
	Toon.slim(model, [mat], 45.0, false)


func setup_grazer(c: Node, h: Dictionary) -> void:
	kind = K.GRAZER
	hp = 30.0
	chunk = c
	herd = h
	aim_height = 0.9
	hit_radius = 0.75
	position = c.random_point(3.0)
	goal = position
	model = Node3D.new()
	add_child(model)
	var coat := Color(0.78, 0.55, 0.32)
	mat = Toon.mat(coat, true, true, 0.0, true)
	var body := Toon.capsule(0.3, 1.2, Color.WHITE)
	body.material_override = mat
	body.rotation = Vector3(PI * 0.5, 0, 0)
	body.position = Vector3(0, 0.95, 0)
	model.add_child(body)
	var neck := Toon.capsule(0.13, 0.6, coat)
	neck.position = Vector3(0, 1.3, -0.5)
	neck.rotation = Vector3(-0.6, 0, 0)
	model.add_child(neck)
	var hd := Toon.box(Vector3(0.2, 0.22, 0.36), coat.darkened(0.1), true)
	hd.position = Vector3(0, 1.55, -0.72)
	model.add_child(hd)
	for side in [-1, 1]:
		var antler := Toon.cyl(0.02, 0.04, 0.4, Color(0.9, 0.85, 0.7), 4, false)
		antler.position = Vector3(side * 0.08, 1.8, -0.66)
		antler.rotation = Vector3(0.3, 0, side * 0.4)
		model.add_child(antler)
	var tail := Toon.sphere(0.1, Color(1, 1, 0.95), 5, 3, false)
	tail.position = Vector3(0, 1.1, 0.62)
	model.add_child(tail)
	for z in [-0.4, 0.4]:
		for x in [-0.16, 0.16]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.75, z)
			model.add_child(leg)
			var lm := Toon.capsule(0.06, 0.8, coat.darkened(0.3), false)
			lm.position = Vector3(0, -0.38, 0)
			leg.add_child(lm)
			legs.append(leg)
	# Moss on the back: they're moss eaters
	var moss := Toon.box(Vector3(0.3, 0.08, 0.6), Color(0.4, 0.65, 0.3), false)
	moss.position = Vector3(0, 1.27, 0)
	model.add_child(moss)
	_area(0.7, Vector3(0, 0.95, 0))
	Toon.bake(model, model.get_children().filter(func(n): return n is MeshInstance3D), mat)
	mat.set_shader_parameter("albedo", Color.WHITE)
	Toon.slim(model, [mat], 70.0, false)
	heading = randf() * TAU


func setup_crawler(center: Vector3, r: float, lo: float, hi: float) -> void:
	kind = K.CRAWLER
	hp = 14.0
	trunk_c = center
	trunk_r = r
	y_lo = lo
	y_hi = hi
	ang = randf() * TAU
	position = Vector3(center.x, randf_range(lo, hi), center.z)
	climb_dir = 1.0 if randf() < 0.5 else -1.0
	aim_height = 0.0
	model = Node3D.new()
	add_child(model)
	mat = Toon.mat(Color(0.25, 0.45, 0.6), true, true, 0.15, true)
	var shell := Toon.sphere(0.32, Color.WHITE, 7, 4)
	shell.material_override = mat
	shell.scale = Vector3(1, 0.55, 1.4)
	model.add_child(shell)
	var hd := Toon.sphere(0.13, Color(0.15, 0.15, 0.2), 5, 3)
	hd.position = Vector3(0, 0, -0.45)
	model.add_child(hd)
	for i in 6:
		var leg := Node3D.new()
		leg.position = Vector3(0.22 if i % 2 == 0 else -0.22, -0.05, -0.2 + (i / 2) * 0.22)
		model.add_child(leg)
		var lm := Toon.box(Vector3(0.3, 0.04, 0.04), Color(0.15, 0.15, 0.2))
		lm.position = Vector3(0.12 if i % 2 == 0 else -0.12, 0, 0)
		leg.add_child(lm)
		legs.append(leg)
	_area(0.45)
	Toon.bake(model, model.find_children("*", "MeshInstance3D", true, false), mat)
	mat.set_shader_parameter("albedo", Color.WHITE)
	Toon.slim(model, [mat], 40.0, false)


func _area(r: float, off := Vector3.ZERO) -> void:
	area = Area3D.new()
	area.collision_layer = G.L_CREATURE
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	cs.shape = s
	cs.position = off
	area.add_child(cs)
	add_child(area)


func alive() -> bool:
	return not dead


func _nearest_wolf(max_d: float) -> Node:
	var best: Node = null
	var bd := max_d
	for w in G.wolves:
		if not w.alive():
			continue
		var d: float = w.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = w
	return best


func _player_close(d: float) -> bool:
	var p = G.player
	if p == null:
		return false
	var dist: float = p.global_position.distance_to(global_position)
	return dist < d and (not p.sneaking or dist < d * 0.4) or dist < p.noise * 0.6


func take_damage(amount: float, from: Vector3, knock: Vector3, ranged := false) -> void:
	if dead:
		return
	hp -= amount
	flash_v = 1.0
	mat.set_shader_parameter("flash", 1.0)
	if hp <= 0.0:
		dead = true
		dead_t = 0.0
		area.collision_layer = 0
		match kind:
			K.BIRD:
				G.loot["feathers"] += 2
				G.toast("+2 feathers", Color(0.9, 0.95, 1.0))
			K.GRAZER:
				G.loot["meat"] += 2
				G.loot["hide"] += 1
				G.toast("+2 meat, +1 hide", Color(0.9, 0.95, 1.0))
			K.CRAWLER:
				G.loot["shells"] += 1
				G.loot["meat"] += 1
				G.toast("+1 shell, +1 meat", Color(0.9, 0.95, 1.0))
		return
	if kind == K.GRAZER:
		state = "trot"
		var away := global_position - from
		away.y = 0
		goal = chunk.clamp_point(global_position + away.normalized() * 8.0, 1.5)


func _process(delta: float) -> void:
	anim_t += delta
	if mat and flash_v > 0.0:
		flash_v = max(flash_v - delta * 4.0, 0.0)
		mat.set_shader_parameter("flash", flash_v)
	if dead:
		dead_t += delta
		model.rotation.z = lerp(model.rotation.z, PI * 0.5, clamp(delta * 6.0, 0.0, 1.0))
		if kind == K.BIRD and dead_t < 3.0:
			position.y -= delta * 6.0
		if dead_t > 8.0:
			queue_free()
		return
	if not G.started:
		return
	t += delta
	match kind:
		K.BIRD: _bird(delta)
		K.GRAZER: _grazer(delta)
		K.CRAWLER: _crawler(delta)


# ---------- Birds ----------

func _bird(delta: float) -> void:
	var flap := 0.0
	match state:
		"idle":
			position = home
			if fmod(t, 2.0) < delta:
				heading += randf_range(-1.0, 1.0)
				if randf() < 0.25:
					G.sound("chirp", global_position, -10.0, 0.3)
			model.position.y = abs(sin(anim_t * 6.0)) * 0.04 if fmod(anim_t, 3.0) < 0.5 else 0.0
			if flush_delay < 0.0 and _nearest_wolf(32.0):
				flush_delay = randf_range(0.0, 0.35)
			if flush_delay >= 0.0:
				flush_delay -= delta
				if flush_delay < 0.0:
					state = "flee"
					G.sound("flock", global_position, -2.0, 0.8)
					t = 0.0
					circle_a = randf() * TAU
			elif _player_close(5.0):
				state = "hop"
				t = 0.0
				goal = home + Vector3(randf_range(-3, 3), randf_range(1.5, 3.0), randf_range(-3, 3))
		"hop":
			flap = 1.0
			position = position.lerp(goal, clamp(delta * 3.0, 0.0, 1.0))
			if t > 4.0 and not _player_close(5.0):
				state = "return"
				t = 0.0
		"flee":
			flap = 1.0
			circle_a += delta * 1.1
			var lift: float = min(t * 5.0, 16.0)
			var target := home + Vector3(cos(circle_a) * 8.0, lift, sin(circle_a) * 8.0)
			velocity = (target - position) * 2.5
			position += velocity * delta
			if t > 12.0 and not _nearest_wolf(32.0):
				state = "return"
				t = 0.0
		"return":
			flap = 0.6
			position = position.lerp(home, clamp(delta * 1.5, 0.0, 1.0))
			if position.distance_to(home) < 0.15:
				state = "idle"
				t = 0.0
				flush_delay = -1.0
				velocity = Vector3.ZERO
	if flap > 0.0:
		var v := velocity if velocity.length() > 0.3 else (goal - position)
		if v.length() > 0.2:
			heading = lerp_angle(heading, atan2(-v.x, -v.z), clamp(delta * 6.0, 0.0, 1.0))
	model.rotation.y = heading
	for i in wings.size():
		var s := 1 if i == 0 else -1
		wings[i].rotation.z = s * (sin(anim_t * 22.0) * 0.9 * flap + (0.0 if flap > 0.0 else -0.1))


# ---------- Grazers ----------

func _grazer(delta: float) -> void:
	var speed := 0.0
	var now := Time.get_ticks_msec() / 1000.0
	var w := _nearest_wolf(24.0)
	if w and state != "leap":
		if now > herd.get("bolt_until", 0.0) or herd.get("chunk") != chunk:
			var away: Vector3 = global_position - w.global_position
			away.y = 0
			herd["dir"] = away.normalized()
			herd["chunk"] = chunk
			G.sound("hooves", global_position, -3.0, 1.0)
		herd["bolt_until"] = now + 5.0
	if state != "leap" and now < herd.get("bolt_until", 0.0) and herd.get("chunk") == chunk:
		state = "bolt"
	match state:
		"idle", "graze":
			timer -= delta
			if timer <= 0.0:
				timer = randf_range(2.0, 6.0)
				state = "walk" if randf() < 0.5 else "graze"
				goal = chunk.clamp_point(global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 2.0)
			if _player_close(7.0):
				state = "trot"
				var away: Vector3 = global_position - G.player.global_position
				away.y = 0
				goal = chunk.clamp_point(global_position + away.normalized() * 7.0 + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 2.0)
		"walk":
			speed = 1.4
			if _flat_dist(goal) < 0.5:
				state = "graze"
			if _player_close(7.0):
				state = "idle"
				timer = 0.0
		"trot":
			speed = 4.5
			if _flat_dist(goal) < 0.6:
				state = "idle"
				timer = randf_range(1.0, 3.0)
		"bolt":
			speed = 9.0
			var dir: Vector3 = herd.get("dir", Vector3.FORWARD)
			goal = chunk.clamp_point(global_position + dir * 6.0, 1.2)
			if _flat_dist(goal) < 1.0:
				# Out of room: bound across to the next chunk that way, if there is one.
				var next := _chunk_toward(dir)
				if next:
					_leap(next.clamp_point(next.center - dir * next.radius * 0.4, 2.0))
					chunk = next
					herd["chunk"] = next
				else:
					speed = 0.0
			if now > herd.get("bolt_until", 0.0):
				state = "idle"
		"leap":
			leap_t += delta / leap_dur
			var u: float = clamp(leap_t, 0.0, 1.0)
			position = leap_a.lerp(leap_c, u).lerp(leap_c.lerp(leap_b, u), u)
			if leap_t >= 1.0:
				state = "bolt" if now < herd.get("bolt_until", 0.0) else "idle"
			_grazer_anim(delta, 0.0, true)
			return
	var to := goal - global_position
	to.y = 0
	var mv := Vector3.ZERO
	if to.length() > 0.3 and speed > 0.0:
		mv = to.normalized() * speed
		heading = lerp_angle(heading, atan2(-mv.x, -mv.z), clamp(delta * 8.0, 0.0, 1.0))
	velocity = mv
	position += mv * delta
	# Stick to the ground (chunks may tilt).
	var hit := G.ray(global_position + Vector3(0, 2.0, 0), global_position + Vector3(0, -3.0, 0))
	if hit:
		position.y = lerp(position.y, hit.position.y, clamp(delta * 15.0, 0.0, 1.0))
	_grazer_anim(delta, speed, false)


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _chunk_toward(dir: Vector3) -> Node:
	var best: Node = null
	var bd := INF
	for c in G.chunks:
		if c == chunk:
			continue
		var to: Vector3 = c.center - global_position
		var dy := to.y
		to.y = 0
		var d: float = to.length() - c.radius
		if d < 22.0 and dy < 3.0 and to.normalized().dot(dir) > 0.5 and d < bd:
			bd = d
			best = c
	return best


func _leap(to: Vector3) -> void:
	state = "leap"
	leap_a = global_position
	leap_b = to
	var mid := (leap_a + leap_b) * 0.5
	leap_c = mid + Vector3(0, max(leap_a.y, leap_b.y) - mid.y + 3.0, 0)
	leap_dur = leap_a.distance_to(leap_b) / 11.0 + 0.3
	leap_t = 0.0


func _grazer_anim(delta: float, speed: float, air: bool) -> void:
	model.rotation.y = heading
	var g: float = sin(anim_t * (6.0 + speed * 1.5)) * clamp(speed / 4.0, 0.0, 1.0)
	for i in legs.size():
		legs[i].rotation.x = (g if i % 2 == 0 else -g) * 0.7 + (0.8 if air else 0.0) * (1 if i < 2 else -1)
	var bob: float = abs(sin(anim_t * 6.0)) * 0.35 if state == "bolt" else 0.0
	model.position.y = bob
	model.rotation.x = 0.35 if state == "graze" else 0.0


# ---------- Bark crawlers ----------

func _crawler(delta: float) -> void:
	var w := _nearest_wolf(16.0)
	var was := frozen
	frozen = w != null
	if frozen != was:
		mat.set_shader_parameter("albedo", Color(0.55, 0.5, 0.5) if frozen else Color.WHITE)
		mat.set_shader_parameter("emission_strength", 0.0 if frozen else 0.15)
	var speed := 0.0 if frozen else 0.5
	if not frozen and _player_close(3.5):
		speed = 2.5
	if speed > 0.0:
		ang += speed / trunk_r * delta * 0.6
		position.y += climb_dir * speed * 0.5 * delta
		if position.y > y_hi:
			climb_dir = -1.0
		elif position.y < y_lo:
			climb_dir = 1.0
	var out := Vector3(cos(ang), 0, sin(ang))
	position = Vector3(trunk_c.x, position.y, trunk_c.z) + out * (trunk_r + 0.15)
	velocity = Vector3.ZERO
	# Belly against the bark, head along the direction of travel.
	var tangent := Vector3(-sin(ang), climb_dir * 0.8, cos(ang)).normalized()
	var b := Basis()
	b.y = out
	b.z = -tangent
	b.x = b.y.cross(b.z).normalized()
	b.z = b.x.cross(b.y).normalized()
	model.basis = b
	for i in legs.size():
		legs[i].rotation.y = sin(anim_t * 14.0 + i) * 0.5 * (1.0 if speed > 0.0 else 0.0)
		legs[i].rotation.z = 0.0 if not frozen else (0.6 if i % 2 == 0 else -0.6)
