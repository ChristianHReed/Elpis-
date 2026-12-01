extends CharacterBody3D
## The pit diver: climb anything (with stamina), glide with the cloak, weighty melee and a bow.

enum S {GROUND, AIR, CLIMB, GLIDE, MANTLE, DODGE, STAGGER, DOWN}

const WALK := 6.0
const SNEAK := 2.6
const GRAV := 18.0
const JUMP_V := 6.8
const CLIMB_SPEED := 2.7
const GLIDE_SPEED := 10.0
const GLIDE_FALL := 2.3
const CHEST := 1.05

var state := S.AIR
var hp := 100.0
var max_hp := 100.0
var stamina := 100.0
var max_stamina := 100.0
var stamina_wait := 0.0
var winded := false             ## Ran out: must recover before climbing/sprinting again.
var sneaking := false
var facing := 0.0               ## Model yaw.
var wall_n := Vector3.FORWARD
var push_wall_t := 0.0
var regrab_wait := 0.0
var coyote := 0.0
var mantle_from := Vector3.ZERO
var mantle_to := Vector3.ZERO
var mantle_t := 0.0
var dodge_dir := Vector3.ZERO
var dodge_t := 0.0
var stagger_t := 0.0
var iframes := 0.0
var blocking := false
var atk_phase := 0              ## 0 none, 1 windup, 2 active, 3 recovery
var atk_t := 0.0
var combo := 0
var atk_queued := false
var atk_hits := {}
var bow_draw := -1.0
var lock_target: Node3D = null
var aim_target: Node3D = null
var safe_pos := Vector3.ZERO
var safe_t := 0.0
var fall_speed := 0.0
var noise := 0.0
var noise_t := 0.0
var down_t := 0.0
var climb_dash := 0.0
var gust_exposure := 0.0
var external := Vector3.ZERO
var hurt_flash := 0.0
var step_dist := 0.0

# Model parts
var model: Node3D
var body_mi: MeshInstance3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var spear: Node3D
var bow_mesh: Node3D
var cloak: Node3D
var anim_t := 0.0
var body_mat: ShaderMaterial

const ArrowScript := preload("res://scripts/arrow.gd")


func _ready() -> void:
	G.player = self
	collision_layer = G.L_PLAYER
	collision_mask = G.L_WORLD
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.875, 0)
	add_child(cs)
	_build_model()
	safe_pos = global_position
	var blob := preload("res://scripts/blob_shadow.gd").new()
	blob.setup(self, 0.55)
	add_child(blob)


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	body_mat = Toon.mat(Color(0.25, 0.55, 0.6), true, true, 0.0, true)
	body_mi = Toon.capsule(0.32, 1.0, Color.WHITE)
	body_mi.material_override = body_mat
	body_mi.position = Vector3(0, 1.05, 0)
	model.add_child(body_mi)
	var head := Toon.sphere(0.24, Color(0.93, 0.76, 0.6), 8, 5)
	head.position = Vector3(0, 1.72, 0)
	model.add_child(head)
	var hair := Toon.sphere(0.26, Color(0.35, 0.2, 0.12), 8, 4)
	hair.position = Vector3(0, 1.8, 0.04)
	hair.scale = Vector3(1, 0.7, 1)
	model.add_child(hair)
	var scarf := Toon.cyl(0.25, 0.3, 0.14, Color(0.9, 0.35, 0.2), 8)
	scarf.position = Vector3(0, 1.48, 0)
	model.add_child(scarf)
	var pack := Toon.box(Vector3(0.45, 0.5, 0.25), Color(0.55, 0.38, 0.22), true)
	pack.position = Vector3(0, 1.15, 0.3)
	model.add_child(pack)
	arm_l = _limb(Vector3(-0.38, 1.42, 0), 0.62, Color(0.25, 0.55, 0.6))
	arm_r = _limb(Vector3(0.38, 1.42, 0), 0.62, Color(0.25, 0.55, 0.6))
	leg_l = _limb(Vector3(-0.15, 0.62, 0), 0.62, Color(0.35, 0.28, 0.22))
	leg_r = _limb(Vector3(0.15, 0.62, 0), 0.62, Color(0.35, 0.28, 0.22))
	# Spear in the right hand
	spear = Node3D.new()
	arm_r.add_child(spear)
	spear.position = Vector3(0, -0.58, 0)
	var shaft := Toon.cyl(0.035, 0.035, 2.0, Color(0.6, 0.45, 0.3), 5)
	shaft.rotation = Vector3(PI * 0.5, 0, 0)
	shaft.position = Vector3(0, 0, -0.5)
	spear.add_child(shaft)
	var tip := Toon.cyl(0.0, 0.08, 0.35, Color(0.85, 0.85, 0.8), 4)
	tip.rotation = Vector3(-PI * 0.5, 0, 0)
	tip.position = Vector3(0, 0, -1.65)
	spear.add_child(tip)
	# Bow on the back, moved to the left hand while drawing
	bow_mesh = Node3D.new()
	model.add_child(bow_mesh)
	for i in 3:
		var seg := Toon.cyl(0.03, 0.03, 0.55, Color(0.45, 0.28, 0.15), 4)
		seg.position = Vector3(0, (i - 1) * 0.5, abs(i - 1) * 0.12)
		seg.rotation = Vector3((i - 1) * -0.5, 0, 0)
		bow_mesh.add_child(seg)
	# Glider cloak: a membrane spread between the arms when gliding
	cloak = Node3D.new()
	model.add_child(cloak)
	var mem := Toon.box(Vector3(2.6, 0.04, 1.1), Color(0.72, 0.42, 0.25), true)
	mem.position = Vector3(0, 1.38, 0.15)
	cloak.add_child(mem)
	var stripe := Toon.box(Vector3(2.62, 0.05, 0.18), Color(0.95, 0.85, 0.6), false)
	stripe.position = Vector3(0, 1.39, -0.25)
	cloak.add_child(stripe)
	cloak.visible = false
	# Bake rigid parts to save draw calls.
	Toon.bake(model, model.get_children().filter(func(n): return n is MeshInstance3D), body_mat)
	body_mat.set_shader_parameter("albedo", Color.WHITE)
	Toon.bake(spear, spear.get_children().filter(func(n): return n is MeshInstance3D), Toon.mat(Color.WHITE))
	Toon.bake(bow_mesh, bow_mesh.get_children().filter(func(n): return n is MeshInstance3D), Toon.mat(Color.WHITE))
	Toon.bake(cloak, cloak.get_children().filter(func(n): return n is MeshInstance3D), Toon.mat(Color.WHITE))


func _limb(pivot: Vector3, length: float, color: Color) -> Node3D:
	var n := Node3D.new()
	n.position = pivot
	model.add_child(n)
	var mi := Toon.capsule(0.1, length, color)
	mi.position = Vector3(0, -length * 0.5, 0)
	n.add_child(mi)
	return n


# ---------- Queries used by other systems ----------

func is_climbing() -> bool:
	return state == S.CLIMB or state == S.MANTLE


func is_gliding() -> bool:
	return state == S.GLIDE


func is_down() -> bool:
	return state == S.DOWN


func in_air() -> bool:
	return state == S.AIR


func weight_on() -> float:
	return 1.0 if (state == S.GROUND or state == S.DODGE or state == S.STAGGER) else 0.0


func floor_collider() -> Object:
	if state == S.GROUND and is_on_floor():
		var c := get_last_slide_collision()
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			if col.get_normal().dot(Vector3.UP) > 0.5:
				return col.get_collider()
		if c:
			return c.get_collider()
	return null


func chest() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func draw_fraction() -> float:
	return clamp(bow_draw / 0.7, 0.0, 1.0) if bow_draw >= 0.0 else 0.0


func make_noise(radius: float, dur := 0.4) -> void:
	if radius > noise:
		noise = radius
		noise_t = dur


func use_stamina(a: float) -> bool:
	if stamina <= 0.5:
		return false
	stamina = max(stamina - a, 0.0)
	stamina_wait = 0.9
	if stamina <= 0.0:
		winded = true
	return true


# ---------- Main loop ----------

func _physics_process(delta: float) -> void:
	if not G.started or G.finished:
		_animate(delta)
		return
	var inp = G.inp
	var mv: Vector2 = inp.move
	var dir: Vector3 = G.cam.right_flat() * mv.x + G.cam.forward_flat() * mv.y
	regrab_wait = max(regrab_wait - delta, 0.0)
	iframes = max(iframes - delta, 0.0)
	hurt_flash = max(hurt_flash - delta * 3.0, 0.0)
	noise_t -= delta
	if noise_t <= 0.0:
		noise = 0.0

	if inp.just_pressed("sneak"):
		sneaking = not sneaking
		G.toast("Sneaking: you are quieter and harder to see" if sneaking else "Stopped sneaking", Color(0.8, 0.9, 1.0))
	if inp.just_pressed("lock"):
		_toggle_lock()
	if lock_target and (not is_instance_valid(lock_target) or not lock_target.alive()
			or lock_target.global_position.distance_to(global_position) > 40.0):
		lock_target = null
		_pick_lock(true)

	match state:
		S.GROUND: _ground(delta, dir, mv)
		S.AIR: _air(delta, dir, mv)
		S.CLIMB: _climb(delta, mv)
		S.GLIDE: _glide(delta, dir, mv)
		S.MANTLE: _mantle(delta)
		S.DODGE: _dodge(delta)
		S.STAGGER: _stagger(delta)
		S.DOWN: _down(delta)

	_update_attack(delta)
	_update_bow(delta, inp)
	_stamina(delta)

	if global_position.y < -25.0 and state != S.DOWN:
		_fell()
	_animate(delta)


func _apply_wind(delta: float, exposure: float) -> void:
	gust_exposure = exposure
	var f: Vector3 = G.wind.gust_force(exposure)
	velocity += f * delta


func _ground(delta: float, dir: Vector3, mv: Vector2) -> void:
	if not is_on_floor():
		coyote += delta
		if coyote > 0.12:
			state = S.AIR
			return
	else:
		coyote = 0.0
	var speed := WALK
	if sneaking:
		speed = SNEAK
	if blocking:
		speed = 2.2
	if bow_draw >= 0.0:
		speed = 2.4
	if atk_phase == 1 or atk_phase == 2:
		speed = 1.0
	if winded:
		speed = min(speed, 4.0)
	var target: Vector3 = dir * speed * min(mv.length(), 1.0)
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = hv.move_toward(target, delta * 40.0)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y -= GRAV * delta

	# Unstable ground slides you toward the low side; wind pushes on exposed limbs.
	var fc := floor_collider()
	var exposure := 0.3
	if fc and fc.is_in_group("branch"):
		exposure = 1.0
	if sneaking:
		exposure *= 0.35
	if fc and fc.has_method("slide_accel"):
		velocity += fc.slide_accel(global_position) * delta * (0.4 if sneaking else 1.0)
	_apply_wind(delta, exposure)

	_face(dir, delta, 14.0)
	if not sneaking and hv.length() > 3.5:
		make_noise(7.0, 0.2)
	if is_on_floor():
		step_dist += hv.length() * delta
		if step_dist > 1.7:
			step_dist = 0.0
			G.sound("step%d" % (randi() % 3), global_position, -16.0 if sneaking else -7.0)

	if G.inp.just_pressed("jump"):
		velocity.y = JUMP_V
		state = S.AIR
		coyote = 1.0
		make_noise(5.0)
		G.sound("step1", global_position, -6.0)
	elif G.inp.just_pressed("dodge"):
		_start_dodge(dir)
	elif G.inp.just_pressed("attack"):
		_start_attack()

	blocking = G.inp.held["block"] and stamina > 0.5 and atk_phase == 0 and bow_draw < 0.0

	# Walk into a wall for a moment to start climbing.
	if mv.length() > 0.5 and regrab_wait <= 0.0 and atk_phase == 0 and bow_draw < 0.0:
		var hit := G.ray(chest(), chest() + dir.normalized() * 0.85)
		if hit and hit.normal.y < 0.55 and dir.normalized().dot(-hit.normal) > 0.55:
			push_wall_t += delta
			if push_wall_t > 0.18:
				_start_climb(hit.normal)
				return
		else:
			push_wall_t = 0.0
	else:
		push_wall_t = 0.0

	move_and_slide()
	if is_on_floor() and get_floor_normal().y > 0.85:
		safe_t += delta
		if safe_t > 0.6:
			safe_t = 0.0
			if fc and not fc.is_in_group("branch") and (G.chunk_at(global_position) or fc.is_in_group("ledge")):
				safe_pos = global_position + Vector3(0, 0.3, 0)


func _air(delta: float, dir: Vector3, mv: Vector2) -> void:
	velocity.y -= GRAV * delta
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = hv.move_toward(dir * WALK * mv.length(), delta * 7.0)
	velocity.x = hv.x
	velocity.z = hv.z
	_apply_wind(delta, 1.0)
	fall_speed = max(fall_speed, -velocity.y)
	_face(dir, delta, 6.0)
	if G.inp.just_pressed("jump") and velocity.y < 3.0:
		state = S.GLIDE
		G.sound("glide_open", global_position, -3.0)
		fall_speed = 0.0
		if not G.has_meta("glided"):
			G.toast("Glider open. Steer with the stick, tap Fold to drop.", Color(1.0, 0.85, 0.6))
			G.set_meta("glided", true)
		return
	if G.inp.just_pressed("attack"):
		_start_attack()
	# Grab walls you jump or fall into.
	if regrab_wait <= 0.0 and stamina > 2.0 and not winded:
		var probe := dir.normalized() if mv.length() > 0.3 else _fwd()
		var hit := G.ray(chest(), chest() + probe * 0.8)
		if hit and hit.normal.y < 0.55 and (mv.length() > 0.3 or velocity.y < 0.0):
			_start_climb(hit.normal)
			return
	move_and_slide()
	if is_on_floor():
		_land()


func _land() -> void:
	if fall_speed > 6.0:
		G.sound("land", global_position, -10.0 + min(fall_speed, 20.0) * 0.4)
	if fall_speed > 16.0:
		var dmg := (fall_speed - 16.0) * 5.0
		take_hit(dmg, global_position + Vector3.UP, Vector3.ZERO, true)
		G.toast("Hard landing", Color(1.0, 0.6, 0.5))
		G.cam.add_shake(0.6)
	if fall_speed > 9.0:
		make_noise(10.0)
	fall_speed = 0.0
	state = S.GROUND


func _fwd() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


func _face(dir: Vector3, delta: float, rate: float) -> void:
	var want := facing
	if lock_target and (blocking or atk_phase > 0 or bow_draw >= 0.0):
		var to := lock_target.global_position - global_position
		want = atan2(-to.x, -to.z)
	elif bow_draw >= 0.0:
		var f: Vector3 = G.cam.forward_flat()
		want = atan2(-f.x, -f.z)
	elif dir.length() > 0.1:
		want = atan2(-dir.x, -dir.z)
	facing = lerp_angle(facing, want, clamp(delta * rate, 0.0, 1.0))


# ---------- Climbing ----------

func _start_climb(n: Vector3) -> void:
	if stamina < 3.0:
		return
	G.sound("grab%d" % (randi() % 2), global_position + Vector3(0, 1, 0), -6.0)
	state = S.CLIMB
	wall_n = Vector3(n.x, n.y, n.z).normalized()
	velocity = Vector3.ZERO
	push_wall_t = 0.0
	climb_dash = 0.0
	blocking = false
	bow_draw = -1.0
	atk_phase = 0
	fall_speed = 0.0
	if not G.has_meta("climbed"):
		G.set_meta("climbed", true)
		G.toast("Climbing uses stamina. Leap to climb faster, Let go to drop.", Color(0.9, 1.0, 0.8))


func _climb(delta: float, mv: Vector2) -> void:
	var c := chest()
	var hit := G.ray(c, c - wall_n * 1.3)
	if not hit:
		hit = G.ray(global_position + Vector3(0, 0.4, 0), global_position + Vector3(0, 0.4, 0) - wall_n * 1.3)
		if not hit:
			if mv.y > 0.1 and _try_mantle():
				return
			_let_go(0.25)
			return
	wall_n = wall_n.slerp(hit.normal, clamp(delta * 12.0, 0.0, 1.0)).normalized()
	if hit.normal.y > 0.7:
		state = S.GROUND
		return
	var right := Vector3.UP.cross(wall_n)
	if right.length() < 0.1:
		right = G.cam.right_flat()
	right = right.normalized()
	var up_t := wall_n.cross(right).normalized()

	var speed := CLIMB_SPEED
	if climb_dash > 0.0:
		climb_dash -= delta
		speed = 7.0
	var move := (right * mv.x + up_t * (mv.y if climb_dash <= 0.0 else 1.0)) * speed
	# Stay pressed to the surface.
	var want: Vector3 = hit.position + wall_n * 0.42 - Vector3(0, CHEST + 0.15, 0)
	var corr := (want - global_position)
	corr -= right * corr.dot(right)
	corr -= up_t * corr.dot(up_t)
	velocity = move + corr * 10.0
	move_and_slide()
	facing = atan2(wall_n.x, wall_n.z)

	# Top of the surface: pull up over the edge.
	if mv.y > 0.1:
		var head := global_position + Vector3(0, 2.0, 0)
		if not G.ray(head, head - wall_n * 1.3) and _try_mantle():
			return
	# Reached the ground while climbing down.
	if mv.y < -0.1 and is_on_floor():
		state = S.GROUND
		regrab_wait = 0.4
		return

	var drain := 3.5 + (8.0 if mv.length() > 0.1 else 0.0)
	if G.wind.gusting():
		drain += 14.0 * G.wind.gust_power
	stamina = max(stamina - drain * delta, 0.0)
	stamina_wait = 0.9
	if stamina <= 0.0:
		winded = true
		G.toast("Your grip gives out!", Color(1.0, 0.6, 0.5))
		_let_go(1.2)
		return
	if mv.length() > 0.1:
		make_noise(3.0 if not sneaking else 1.5, 0.2)

	if G.inp.just_pressed("jump"):
		if mv.y < -0.5:
			# Push off away from the wall.
			velocity = wall_n * 6.0 + Vector3.UP * 5.0
			facing = atan2(-wall_n.x, -wall_n.z)
			_let_go(0.4, false)
		elif use_stamina(18.0):
			climb_dash = 0.32
			G.sound("grab1", global_position + Vector3(0, 1, 0), -4.0)
	elif G.inp.just_pressed("dodge"):
		_let_go(0.6)


func _let_go(wait: float, zero := true) -> void:
	state = S.AIR
	regrab_wait = wait
	if zero:
		velocity = wall_n * 1.5
	fall_speed = 0.0


func _try_mantle() -> bool:
	var top_probe := global_position + Vector3(0, 2.4, 0) - wall_n * 0.75
	var down := G.ray(top_probe, top_probe + Vector3(0, -2.2, 0))
	if down and down.normal.y > 0.6:
		state = S.MANTLE
		mantle_from = global_position
		mantle_to = down.position + Vector3(0, 0.05, 0)
		mantle_t = 0.0
		return true
	return false


func _mantle(delta: float) -> void:
	mantle_t += delta / 0.38
	var t: float = clamp(mantle_t, 0.0, 1.0)
	var mid := Vector3(mantle_from.x, mantle_to.y + 0.3, mantle_from.z)
	var a := mantle_from.lerp(mid, t)
	var b := mid.lerp(mantle_to, t)
	global_position = a.lerp(b, t)
	velocity = Vector3.ZERO
	if mantle_t >= 1.0:
		state = S.GROUND
		regrab_wait = 0.3


# ---------- Gliding ----------

func _glide(delta: float, dir: Vector3, mv: Vector2) -> void:
	if mv.length() > 0.2:
		var want := atan2(-dir.x, -dir.z)
		facing = lerp_angle(facing, want, clamp(delta * 2.4, 0.0, 1.0))
	var fwd := _fwd()
	var spd := GLIDE_SPEED + (2.5 if mv.y > 0.6 else 0.0)
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(fwd * spd, clamp(delta * 2.0, 0.0, 1.0))
	var lift: float = G.wind.lift_at(global_position)
	var target_vy := -GLIDE_FALL + lift
	velocity.y = move_toward(velocity.y, target_vy, delta * (14.0 if velocity.y < target_vy else 6.0))
	velocity.x = hv.x
	velocity.z = hv.z
	_apply_wind(delta, 1.4)
	if lift > 0.0 and not G.has_meta("updraft"):
		G.set_meta("updraft", true)
		G.toast("Rising air lifts the glider", Color(1.0, 0.95, 0.7))
	if G.inp.just_pressed("jump"):
		state = S.AIR
		return
	var hit := G.ray(chest(), chest() + fwd * 1.0)
	if hit and hit.normal.y < 0.55 and regrab_wait <= 0.0:
		_start_climb(hit.normal)
		return
	move_and_slide()
	if is_on_floor():
		fall_speed = 0.0
		state = S.GROUND


# ---------- Dodge, stagger, damage ----------

func _start_dodge(dir: Vector3) -> void:
	if not use_stamina(20.0):
		return
	dodge_dir = dir.normalized() if dir.length() > 0.1 else -_fwd()
	dodge_t = 0.0
	iframes = 0.28
	state = S.DODGE
	atk_phase = 0
	bow_draw = -1.0
	blocking = false
	make_noise(4.0)


func _dodge(delta: float) -> void:
	dodge_t += delta
	var spd: float = lerp(10.5, 3.0, clamp(dodge_t / 0.35, 0.0, 1.0))
	velocity.x = dodge_dir.x * spd
	velocity.z = dodge_dir.z * spd
	velocity.y -= GRAV * delta
	move_and_slide()
	if dodge_t > 0.35:
		state = S.GROUND if is_on_floor() else S.AIR


func _stagger(delta: float) -> void:
	stagger_t -= delta
	velocity.y -= GRAV * delta
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, delta * 9.0)
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	if stagger_t <= 0.0:
		state = S.GROUND if is_on_floor() else S.AIR


func take_hit(amount: float, from: Vector3, knock: Vector3, ignore_block := false) -> void:
	if state == S.DOWN or iframes > 0.0:
		return
	var to_src := from - global_position
	to_src.y = 0
	var blocked := false
	if blocking and not ignore_block and to_src.length() > 0.01 and _fwd().dot(to_src.normalized()) > 0.25:
		blocked = true
		stamina -= amount * 1.3
		stamina_wait = 1.0
		amount *= 0.12
		knock *= 0.35
		if stamina <= 0.0:
			stamina = 0.0
			winded = true
			blocked = false
			G.toast("Guard broken!", Color(1.0, 0.5, 0.4))
			stagger_t = 0.9
	hp -= amount
	hurt_flash = 1.0
	if blocked:
		G.sound("block", global_position + Vector3(0, 1.2, 0), -2.0)
		G.main.spark(global_position + Vector3(0, 1.2, 0) + _fwd() * 0.6, Color(1.0, 1.0, 0.8))
	else:
		G.sound("hurt", global_position + Vector3(0, 1.0, 0), -2.0)
		G.main.hit_pause(0.05)
	G.cam.add_shake(0.25 if blocked else 0.55)
	if hp <= 0.0:
		hp = 0.0
		_go_down()
		return
	if not blocked:
		if state == S.CLIMB or state == S.GLIDE or state == S.MANTLE:
			G.toast("Knocked loose!", Color(1.0, 0.6, 0.5))
		state = S.STAGGER
		stagger_t = max(stagger_t, 0.38)
		atk_phase = 0
		bow_draw = -1.0
		velocity = knock + Vector3(0, 2.5 if knock.length() > 0.5 else 0.0, 0)
	else:
		velocity += knock


func _go_down() -> void:
	state = S.DOWN
	down_t = 0.0
	velocity = Vector3.ZERO
	lock_target = null
	G.hud.big_message("You were brought down", "Waking at camp...")


func _down(delta: float) -> void:
	down_t += delta
	model.rotation.x = lerp(model.rotation.x, -PI * 0.45, delta * 4.0)
	if down_t > 2.8:
		respawn(G.main.world.camp_point)
		G.hud.big_message("", "")
		G.toast("You wake at the camp. (Dropping your pack on death comes later.)", Color(0.9, 0.9, 1.0))


func _fell() -> void:
	G.toast("You fell into the dark.", Color(1.0, 0.6, 0.5))
	hp -= 25.0
	if hp <= 0.0:
		hp = max_hp
		respawn(G.main.world.camp_point)
	else:
		respawn(safe_pos)


func respawn(p: Vector3) -> void:
	global_position = p
	velocity = Vector3.ZERO
	state = S.AIR
	model.rotation = Vector3.ZERO
	if hp <= 1.0:
		hp = max_hp
	stamina = max_stamina
	winded = false
	fall_speed = 0.0
	G.main.on_player_respawn()


func _stamina(delta: float) -> void:
	if state == S.CLIMB:
		return
	if blocking:
		stamina_wait = max(stamina_wait, 0.3)
	if bow_draw >= 0.7:
		stamina = max(stamina - 4.0 * delta, 0.0)
		stamina_wait = 0.5
	stamina_wait -= delta
	if stamina_wait <= 0.0:
		var rate := 26.0 if state == S.GROUND else 10.0
		stamina = min(stamina + rate * delta, max_stamina)
	if winded and stamina > 35.0:
		winded = false


# ---------- Melee ----------

func _start_attack() -> void:
	if atk_phase != 0 and atk_phase != 3:
		atk_queued = true
		return
	if atk_phase == 3 and atk_t < 0.08:
		atk_queued = true
		return
	if bow_draw >= 0.0 or not use_stamina(14.0):
		return
	combo = (combo + 1) % 3 if atk_phase == 3 else 0
	atk_phase = 1
	atk_t = 0.0
	atk_hits = {}
	atk_queued = false
	blocking = false
	if lock_target:
		var to := lock_target.global_position - global_position
		facing = atan2(-to.x, -to.z)
	else:
		var best := _best_target(3.5, 0.0)
		if best:
			var to := best.global_position - global_position
			facing = atan2(-to.x, -to.z)


func _update_attack(delta: float) -> void:
	if atk_phase == 0:
		return
	if state != S.GROUND and state != S.AIR:
		atk_phase = 0
		return
	atk_t += delta
	match atk_phase:
		1:
			if atk_t > 0.17:
				atk_phase = 2
				G.sound("swing", global_position + Vector3(0, 1.2, 0), -4.0)
				atk_t = 0.0
				if state == S.GROUND:
					velocity += _fwd() * 3.0
		2:
			_melee_hits()
			if atk_t > 0.13:
				atk_phase = 3
				atk_t = 0.0
				make_noise(11.0)
		3:
			if atk_queued and atk_t > 0.08:
				atk_queued = false
				_start_attack()
			elif atk_t > 0.36:
				atk_phase = 0
				combo = 0


func _melee_hits() -> void:
	var dmg := 26.0 if combo < 2 else 38.0
	if atk_hits.size() >= 2:
		return
	for c in G.creatures():
		if atk_hits.has(c):
			continue
		var to: Vector3 = c.global_position - global_position
		if abs(to.y) > 2.2:
			continue
		to.y = 0
		var d := to.length()
		if d < 3.0 and (d < 0.8 or _fwd().dot(to / d) > 0.35):
			atk_hits[c] = true
			c.take_damage(dmg * (1.0 if atk_hits.size() == 1 else 0.6), global_position, to.normalized() * (5.0 if combo < 2 else 9.0))
			G.sound("hit", c.global_position + Vector3(0, 0.6, 0), 0.0)
			G.main.spark(c.global_position + Vector3(0, 0.7, 0) - to.normalized() * 0.4)
			if atk_hits.size() == 1:
				G.main.hit_pause(0.07 if combo < 2 else 0.11)
			if atk_hits.size() >= 2:
				return
			G.cam.add_shake(0.2)


func _best_target(max_d: float, min_dot: float, wolves_only := false) -> Node3D:
	var best: Node3D = null
	var bs := -INF
	var cf: Vector3 = G.cam.cam_forward()
	var list: Array = G.wolves if wolves_only else G.creatures()
	for c in list:
		if not is_instance_valid(c) or not c.alive():
			continue
		var to: Vector3 = c.global_position + Vector3(0, 0.5, 0) - G.cam.camera.global_position
		var d := to.length()
		if d > max_d + 6.0:
			continue
		if c.global_position.distance_to(global_position) > max_d:
			continue
		var dot := cf.dot(to / d)
		if dot < min_dot:
			continue
		var score := dot * 2.0 - d / max_d
		if c.get("is_leader"):
			score += 0.15
		if score > bs:
			bs = score
			best = c
	return best


func _toggle_lock() -> void:
	if lock_target:
		lock_target = null
		return
	_pick_lock(false)


func _pick_lock(quiet: bool) -> void:
	var t := _best_target(32.0, 0.3, true)
	if t == null:
		t = _best_target(32.0, -1.0, true)
	if t == null:
		if not quiet:
			G.toast("No wolf in sight to target", Color(0.85, 0.85, 0.85))
		return
	lock_target = t


# ---------- Bow ----------

func _update_bow(delta: float, inp) -> void:
	var can := state == S.GROUND or state == S.AIR
	if bow_draw < 0.0:
		if inp.held["bow"] and can and atk_phase == 0:
			bow_draw = 0.0
			G.sound("bow_draw", global_position + Vector3(0, 1.4, 0), -8.0)
			blocking = false
	else:
		if not can:
			bow_draw = -1.0
			return
		bow_draw = min(bow_draw + delta, 0.7)
		aim_target = lock_target if lock_target else _best_target(45.0, 0.93)
		if not inp.held["bow"]:
			if bow_draw >= 0.12 and use_stamina(8.0):
				_fire()
			bow_draw = -1.0
			aim_target = null


func _fire() -> void:
	G.sound("bow_release", global_position + Vector3(0, 1.4, 0), -3.0)
	var power := draw_fraction()
	var speed: float = 26.0 + 24.0 * power
	var from := global_position + Vector3(0, 1.45, 0) + _fwd() * 0.5
	var dirv: Vector3 = G.cam.cam_forward()
	if aim_target and is_instance_valid(aim_target):
		var tp: Vector3 = aim_target.global_position + Vector3(0, aim_target.get("aim_height") if aim_target.get("aim_height") != null else 0.6, 0)
		var tv: Vector3 = aim_target.velocity if aim_target.get("velocity") != null else Vector3.ZERO
		var t := from.distance_to(tp) / speed
		tp += tv * t * 0.8
		tp.y += 0.5 * ArrowScript.GRAVITY * t * t
		dirv = (tp - from).normalized()
	else:
		# Aim at what the camera centre looks at.
		var cam_from: Vector3 = G.cam.camera.global_position
		var hit := G.ray(cam_from, cam_from + dirv * 80.0)
		var tp: Vector3 = hit.position if hit else cam_from + dirv * 80.0
		dirv = (tp - from).normalized()
	var a: Node3D = ArrowScript.new()
	G.main.add_child(a)
	a.launch(from, dirv * speed, 12.0 + 28.0 * power, self)
	G.stats.arrows += 1
	facing = atan2(-dirv.x, -dirv.z)
	make_noise(6.0)


# ---------- Animation ----------

func _animate(delta: float) -> void:
	anim_t += delta
	model.rotation.y = lerp_angle(model.rotation.y, facing, clamp(delta * 20.0, 0.0, 1.0))
	body_mat.set_shader_parameter("flash", hurt_flash * 0.7)
	var hv := Vector3(velocity.x, 0, velocity.z).length()
	var swing: float = sin(anim_t * 10.0) * clamp(hv / WALK, 0.0, 1.0)
	var crouch := 0.0
	cloak.visible = state == S.GLIDE
	bow_mesh.position = Vector3(0.1, 1.15, 0.34)
	bow_mesh.rotation = Vector3(0, 0, 0.6)
	var al := Vector3(swing * 0.7, 0, 0)
	var ar := Vector3(-swing * 0.7, 0, 0)
	var ll := Vector3(-swing * 0.8, 0, 0)
	var lr := Vector3(swing * 0.8, 0, 0)
	var sp := Vector3(0.0, 0, 0)
	match state:
		S.CLIMB, S.MANTLE:
			var c := sin(anim_t * 7.0) * (1.0 if G.inp.move.length() > 0.1 else 0.0)
			al = Vector3(PI * 0.85 + c * 0.4, 0, -0.2)
			ar = Vector3(PI * 0.85 - c * 0.4, 0, 0.2)
			ll = Vector3(0.5 - c * 0.4, 0, 0)
			lr = Vector3(0.5 + c * 0.4, 0, 0)
			sp = Vector3(PI * 0.5, 0, 0)
		S.GLIDE:
			al = Vector3(0, 0, -PI * 0.5)
			ar = Vector3(0, 0, PI * 0.5)
			ll = Vector3(-0.3, 0, 0)
			lr = Vector3(-0.3, 0, 0)
		S.AIR:
			al = Vector3(-0.6, 0, -0.5)
			ar = Vector3(-0.6, 0, 0.5)
			ll = Vector3(0.4, 0, 0)
			lr = Vector3(-0.2, 0, 0)
		S.DODGE:
			crouch = 0.5
			model.rotation.x = -fmod(dodge_t / 0.35, 1.0) * TAU
		S.STAGGER:
			al = Vector3(-1.2, 0, -0.6)
			ar = Vector3(-1.2, 0, 0.6)
	if state != S.DODGE and state != S.DOWN:
		model.rotation.x = 0.0
	if blocking:
		ar = Vector3(1.3, 0, 0.6)
		al = Vector3(1.3, 0, -0.6)
		sp = Vector3(0, 0, 1.2)
	if atk_phase > 0:
		var t := 0.0
		match atk_phase:
			1: t = -0.6 * (atk_t / 0.17)
			2: t = -0.6 + 2.4 * (atk_t / 0.13)
			3: t = 1.8 * (1.0 - atk_t / 0.36)
		ar = Vector3(1.4 + t * 0.3, 0, 0)
		sp = Vector3(-t * 0.4, 0, 0)
		if combo == 1:
			ar = Vector3(1.4, 0, 0.6 - t * 0.6)
	if bow_draw >= 0.0:
		al = Vector3(PI * 0.5, 0, 0)
		ar = Vector3(PI * 0.5 - 0.1, 0, 0.3 + draw_fraction() * 0.2)
		bow_mesh.position = Vector3(-0.35, 1.42, -0.62)
		bow_mesh.rotation = Vector3(0, 0, 0)
	if sneaking and state == S.GROUND:
		crouch = 0.35
	arm_l.rotation = arm_l.rotation.lerp(al, clamp(delta * 18.0, 0.0, 1.0))
	arm_r.rotation = arm_r.rotation.lerp(ar, clamp(delta * 22.0, 0.0, 1.0))
	leg_l.rotation = leg_l.rotation.lerp(ll, clamp(delta * 18.0, 0.0, 1.0))
	leg_r.rotation = leg_r.rotation.lerp(lr, clamp(delta * 18.0, 0.0, 1.0))
	spear.rotation = spear.rotation.lerp(sp, clamp(delta * 18.0, 0.0, 1.0))
	model.position.y = lerp(model.position.y, -crouch * 0.35, clamp(delta * 10.0, 0.0, 1.0))
	model.scale = Vector3(1, 1.0 - crouch * 0.18, 1)
