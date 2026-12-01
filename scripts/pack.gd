extends Node
## The pack brain. The leader senses with the pack, barks orders, and moves the others:
## a presser in front, flankers to the sides, a cutter between you and safety, driving you to the edge.
## Wound the leader and its orders falter. Kill it and the pack breaks apart.

const WolfScript := preload("res://scripts/wolf.gd")

var wolves: Array = []
var leader: Node = null
var mode := "patrol"                ## patrol, alert, hunt, broken
var awareness := 0.0
var last_known := Vector3.ZERO
var lost_t := 0.0
var route := ["den", "step west", "meadow", "pond", "step east", "den", "step west", "meadow", "low grove", "meadow", "step east"]
var route_i := 0
var patrol_t := 18.0
var wander_t := 0.0
var order_t := 0.0
var slot_t := 0.0
var pattern := 0
var leader_state := "healthy"       ## healthy, wounded, dead
var regroup_t := 0.0
var strikes: Array = []             ## [time_left, wolf, knock]
var sense_t := 0.0
var told := {}
var target_chunk: Node = null


func spawn(den: Node) -> void:
	leader = _make(true, den)
	for i in 4:
		_make(false, den)
	for i in wolves.size():
		wolves[i].role = ["leader", "presser", "flank_l", "flank_r", "cutter"][i]


func _make(is_leader: bool, c: Node) -> Node:
	var w: CharacterBody3D = WolfScript.new()
	w.setup(is_leader, self)
	G.main.add_child(w)
	w.global_position = c.random_point(4.0)
	w.heading = randf() * TAU
	wolves.append(w)
	return w


func living() -> Array:
	return wolves.filter(func(w): return w.alive())


func followers() -> Array:
	return wolves.filter(func(w): return w.alive() and w != leader)


func _tell(key: String, text: String, color := Color(1.0, 0.75, 0.5)) -> void:
	if not told.has(key):
		told[key] = true
		G.toast(text, color)


func _player_dist() -> float:
	var l := living()
	var best := INF
	for w in l:
		best = min(best, w.global_position.distance_to(G.player.global_position))
	return best


# ---------- Events from wolves ----------

func on_wolf_hurt(w: Node, ranged: bool) -> void:
	last_known = G.player.global_position
	if mode == "patrol" or mode == "alert":
		awareness = 1.2
		_set_mode("hunt")
	if w == leader and leader_state == "healthy" and w.hp <= w.max_hp * 0.5 and w.hp > 0.0:
		leader_state = "wounded"
		regroup_t = 2.5
		G.toast("The leader is wounded. Its commands falter.", Color(1.0, 0.85, 0.4))
		order_t = 1.0


func on_wolf_dead(w: Node) -> void:
	if w == leader:
		leader_state = "dead"
		G.hud.banner("The pack leader is down! The pack falters.")
		_set_mode("broken")
		for f in followers():
			f.hesitate = randf_range(1.0, 2.2)
			f.face(w.global_position)
			f.pending_attack = false
			if randf() < 0.55:
				f.scattered = true
				var far := _far_chunk_from(G.player.global_position, f)
				if far:
					f.leap_to(far.random_point(2.5), randf_range(1.2, 2.5))
		strikes.clear()
	elif followers().is_empty() and leader_state != "dead":
		G.toast("The leader stands alone.", Color(1.0, 0.8, 0.5))


func _far_chunk_from(p: Vector3, w: Node) -> Node:
	var best: Node = null
	var bd := -1.0
	for c in G.chunks:
		if not w.can_reach(c):
			continue
		var d := Vector2(c.center.x - p.x, c.center.z - p.z).length()
		if d > bd:
			bd = d
			best = c
	return best


func _set_mode(m: String) -> void:
	if mode == m:
		return
	if mode == "broken":
		return
	mode = m
	match m:
		"alert":
			if leader and leader.alive():
				leader.howl()
				G.sound("howl", leader.global_position + Vector3(0, 1.2, 0), 4.0)
			for f in followers():
				f.clear_goal()
				f.face(last_known)
			if _player_dist() < 60.0:
				_tell("alert", "A sharp bark... the pack is alert.")
		"hunt":
			order_t = 0.3
			if leader and leader.alive():
				leader.howl()
			_tell("hunt", "The pack is hunting you! Watch the pale leader: it gives the orders.", Color(1.0, 0.6, 0.4))
		"patrol":
			strikes.clear()
			for w in living():
				w.pending_attack = false
			if _player_dist() < 60.0:
				G.toast("The pack lost your trail.", Color(0.8, 0.95, 0.8))


# ---------- Update ----------

func _physics_process(delta: float) -> void:
	if not G.started or G.finished:
		return
	var p = G.player
	sense_t -= delta
	if sense_t <= 0.0:
		sense_t = 0.1
		_sense(0.1)
	_run_strikes(delta)
	match mode:
		"patrol": _patrol(delta)
		"alert": _alert(delta)
		"hunt":
			if leader_state == "dead":
				_set_mode("broken")
			else:
				_hunt(delta)
		"broken": _broken(delta)
	if p.is_down():
		strikes.clear()


func _sense(dt: float) -> void:
	var p = G.player
	var seen := false
	var gain := 0.0
	var scent := false
	for w in living():
		if w.scattered:
			continue
		var s: Dictionary = w.sense_player()
		if s.sight > 0.0:
			gain = max(gain, 1.8 * s.sight)
			seen = true
		if s.sound > 0.0:
			gain = max(gain, 1.4)
			seen = true
		if s.scent > 0.0:
			gain = max(gain, 0.7 * s.scent)
			scent = true
			seen = true
	if p.is_down():
		seen = false
		gain = 0.0
	if seen:
		awareness = min(awareness + gain * dt, 1.5)
		last_known = p.global_position
		lost_t = 0.0
	else:
		awareness = max(awareness - (0.05 if mode == "hunt" else 0.12) * dt, 0.0)
		lost_t += dt
	if scent and mode != "hunt":
		_tell("scent", "The wind carries your scent to the wolves. Approach from downwind.", Color(0.9, 0.9, 1.0))
	if mode == "patrol" and awareness > 0.35:
		_set_mode("alert")
	elif mode == "alert":
		if awareness >= 1.0:
			_set_mode("hunt")
		elif awareness < 0.1:
			mode = "patrol"
	elif mode == "hunt" and (lost_t > 14.0 or p.is_down()):
		awareness = 0.0
		_set_mode("patrol")


func _patrol(delta: float) -> void:
	if leader == null or not leader.alive():
		return
	patrol_t -= delta
	var here: Node = leader.my_chunk()
	if patrol_t <= 0.0 and not leader.busy():
		patrol_t = randf_range(20.0, 30.0)
		for i in route.size():
			route_i = (route_i + 1) % route.size()
			var c: Node = G.main.world.chunks[route[route_i]]
			if c != here and leader.can_reach(c):
				target_chunk = c
				var lp: Vector3 = c.random_point(3.0)
				leader.leap_to(lp, 0.0)
				var k := 0
				for f in followers():
					k += 1
					f.leap_to(c.clamp_point(lp + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 1.5), 0.4 + k * randf_range(0.3, 0.6))
				break
		return
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(2.5, 4.5)
		if here and not leader.busy():
			leader.set_goal(here.clamp_point(leader.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 2.0))
		for f in followers():
			if f.busy():
				continue
			var fc: Node = f.my_chunk()
			if here and fc != here and f.can_reach(here):
				f.leap_to(here.clamp_point(leader.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 1.5), randf_range(0.2, 1.0))
			elif fc:
				f.set_goal(fc.clamp_point(leader.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 1.5))


func _alert(delta: float) -> void:
	# Freeze and stare toward where they last sensed you; the leader edges closer.
	for w in living():
		w.face(last_known)
	if leader and leader.alive() and not leader.busy():
		var c: Node = leader.my_chunk()
		if c:
			leader.set_goal(c.clamp_point(leader.global_position.lerp(last_known, 0.15), 2.0))


## The chunk the hunt is fought on: the player's, or the one under/near them.
func _fight_chunk() -> Node:
	var c := G.chunk_at(last_known)
	if c == null:
		c = G.chunk_near(last_known)
	return c


func _hunt(delta: float) -> void:
	var p = G.player
	var target: Vector3 = p.global_position if lost_t < 0.5 else last_known
	var fc := _fight_chunk()
	if fc == null:
		return
	var on_chunk: bool = G.chunk_at(target) == fc and p.weight_on() > 0.0

	# Get the pack onto the fight chunk.
	for w in living():
		if w.busy():
			continue
		var wc: Node = w.my_chunk()
		if wc != null and wc != fc:
			var spot: Vector3 = fc.clamp_point(target + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 1.5)
			w.travel_to(fc, spot, randf_range(0.1, 0.9) if w != leader else 0.4)

	regroup_t -= delta
	if regroup_t > 0.0 and leader.alive():
		# Wounded leader calls the pack back to guard it.
		for f in followers():
			if not f.busy():
				f.set_goal(leader.global_position + (f.global_position - leader.global_position).normalized() * 2.5)
				f.pending_attack = false
		_place_leader(fc, target, delta)
		return

	order_t -= delta
	if order_t <= 0.0:
		order_t = 2.4 if leader_state == "healthy" else 4.6
		_issue_orders(fc, target, on_chunk)

	slot_t -= delta
	if slot_t <= 0.0:
		slot_t = 0.25
		_update_slots(fc, target, on_chunk)
	_place_leader(fc, target, delta)


func _edge_dir(fc: Node, target: Vector3) -> Vector3:
	var out: Vector3 = target - fc.center
	out.y = 0
	if out.length() < 1.0:
		out = target - leader.global_position
		out.y = 0
	return out.normalized() if out.length() > 0.01 else Vector3.FORWARD


func _update_slots(fc: Node, target: Vector3, on_chunk: bool) -> void:
	var outward := _edge_dir(fc, target)
	var inward := -outward
	var noise := 0.0 if leader_state == "healthy" else 0.7
	for f in followers():
		if f.busy() or f.pending_attack or f.scattered:
			continue
		var slot := target
		if on_chunk:
			match f.role:
				"presser":
					slot = target + inward.rotated(Vector3.UP, 0.35) * 3.6
				"flank_l":
					slot = target + inward.rotated(Vector3.UP, 1.75 + randf_range(-noise, noise)) * 4.5
				"flank_r":
					slot = target + inward.rotated(Vector3.UP, -1.75 + randf_range(-noise, noise)) * 4.5
				"cutter":
					slot = target + inward * 7.0
				_:
					slot = target + inward * 5.0
		else:
			# You're up a trunk, on a limb or in the air: spread out below and wait for you to come down.
			var idx := followers().find(f)
			var a: float = float(idx) / max(followers().size(), 1) * TAU
			slot = target + Vector3(cos(a), 0, sin(a)) * 3.5
		f.set_goal(fc.clamp_point(slot, 1.2))
		f.face(target)


func _place_leader(fc: Node, target: Vector3, delta: float) -> void:
	if not leader.alive() or leader.busy() or leader.pending_attack:
		return
	var inward := -_edge_dir(fc, target)
	var back := 11.0 if leader_state == "healthy" else 16.0
	leader.set_goal(fc.clamp_point(target + inward.rotated(Vector3.UP, 0.6) * back, 1.5))
	leader.face(target)


func _issue_orders(fc: Node, target: Vector3, on_chunk: bool) -> void:
	if not leader.alive():
		return
	var fs := followers().filter(func(w): return not w.scattered)
	if leader.global_position.distance_to(target) < 45.0:
		leader.howl()
	for f in fs:
		f.order_ack()
	_tell("orders", "The leader barks and the pack moves as one.", Color(1.0, 0.75, 0.5))
	# Reassign roles by nearest slot so the pack reshapes around you.
	var roles := ["presser", "flank_l", "flank_r", "cutter"]
	var outward := _edge_dir(fc, target)
	var inward := -outward
	var spots := {
		"presser": target + inward.rotated(Vector3.UP, 0.35) * 3.6,
		"flank_l": target + inward.rotated(Vector3.UP, 1.75) * 4.5,
		"flank_r": target + inward.rotated(Vector3.UP, -1.75) * 4.5,
		"cutter": target + inward * 7.0,
	}
	var free := fs.duplicate()
	for r in roles:
		if free.is_empty():
			break
		var best: Node = null
		var bd := INF
		for f in free:
			var d: float = f.global_position.distance_to(spots[r])
			if d < bd:
				bd = d
				best = f
		best.role = r
		free.erase(best)

	if not on_chunk:
		return
	var p = G.player
	var by_role := {}
	for f in fs:
		by_role[f.role] = f
	var edge: float = fc.edge_factor(target)
	var sloppy := leader_state == "wounded"
	if p.hp < 35.0 and fs.size() > 0:
		# Go for the kill: everyone, leader included.
		var k := 0.0
		for f in fs:
			strikes.append([k, f, 8.0])
			k += 0.3
		strikes.append([k, leader, 9.0])
		_tell("rush", "The leader smells weakness. The whole pack rushes in!", Color(1.0, 0.5, 0.4))
	elif edge > 0.6:
		# Drive you over the edge: press and cut together, hitting outward hard.
		if by_role.has("presser"):
			strikes.append([0.0, by_role["presser"], 12.0])
		if by_role.has("cutter"):
			strikes.append([0.25 if not sloppy else 1.2, by_role["cutter"], 12.0])
		_tell("drive", "They're driving you toward the edge! Move to the middle.", Color(1.0, 0.6, 0.4))
	else:
		pattern = (pattern + 1) % 2
		if pattern == 0:
			# Pin from the front, then flank from the sides.
			if by_role.has("presser"):
				strikes.append([0.0, by_role["presser"], 6.0])
			if by_role.has("flank_l"):
				strikes.append([0.75 if not sloppy else 1.8, by_role["flank_l"], 7.0])
			if by_role.has("flank_r") and not sloppy:
				strikes.append([1.4, by_role["flank_r"], 7.0])
		else:
			# Feint left, strike right.
			if by_role.has("flank_r"):
				strikes.append([0.0, by_role["flank_r"], 7.0])
			if by_role.has("flank_l"):
				strikes.append([0.55 if not sloppy else 1.6, by_role["flank_l"], 7.0])


func _run_strikes(delta: float) -> void:
	for s in strikes:
		s[0] -= delta
	var keep: Array = []
	for s in strikes:
		if s[0] <= 0.0:
			var w: Node = s[1]
			if is_instance_valid(w) and w.alive() and not w.busy():
				w.start_attack(s[2])
				G.stats.strikes += 1
		else:
			keep.append(s)
	strikes = keep


func _broken(delta: float) -> void:
	# No leader: each wolf for itself. They bunch up, hesitate and attack whenever they like.
	var p = G.player
	for w in living():
		if w.busy():
			continue
		if w.scattered:
			var d: float = w.global_position.distance_to(p.global_position)
			if d < 6.0 and not p.is_down():
				w.scattered = false
				w.start_attack(6.0, 0.8)
			else:
				var wc: Node = w.my_chunk()
				if wc and randf() < delta * 0.3:
					w.set_goal(wc.random_point(2.0))
			continue
		w.solo_cd -= delta
		var wc: Node = w.my_chunk()
		var pc := G.chunk_at(p.global_position)
		if pc and wc and wc != pc and randf() < delta * 0.5:
			w.travel_to(pc, pc.clamp_point(p.global_position, 1.5), 0.0)
			continue
		if wc:
			w.set_goal(wc.clamp_point(p.global_position + (w.global_position - p.global_position).normalized() * 2.5, 1.0))
		w.face(p.global_position)
		if w.solo_cd <= 0.0 and w.global_position.distance_to(p.global_position) < 4.0:
			w.solo_cd = randf_range(1.6, 3.6)
			if randf() < 0.7:
				w.start_attack(6.0, 0.9)
			else:
				w.hesitate = randf_range(0.6, 1.4)
