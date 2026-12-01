extends Node3D
## An arrow: falls with gravity, sticks where it lands, hurts creatures it hits.

const GRAVITY := 7.0

var vel := Vector3.ZERO
var damage := 20.0
var shooter: Node = null
var flying := true
var life := 0.0


func _ready() -> void:
	var shaft := Toon.cyl(0.025, 0.025, 0.8, Color(0.75, 0.6, 0.4), 4, false)
	shaft.rotation = Vector3(PI * 0.5, 0, 0)
	add_child(shaft)
	var fl := Toon.box(Vector3(0.12, 0.01, 0.16), Color(0.95, 0.95, 0.9))
	fl.position = Vector3(0, 0, 0.35)
	add_child(fl)


func launch(from: Vector3, v: Vector3, dmg: float, by: Node) -> void:
	global_position = from
	vel = v
	damage = dmg
	shooter = by
	_orient()


func _orient() -> void:
	if vel.length() > 0.1:
		look_at(global_position + vel, Vector3.UP if abs(vel.normalized().y) < 0.99 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	life += delta
	if not flying:
		if life > 12.0:
			queue_free()
		return
	vel.y -= GRAVITY * delta
	var from := global_position
	var to := from + vel * delta
	# Generous creature check along the segment first (feels fair on a touch screen).
	for c in G.creatures():
		var cp: Vector3 = c.global_position + Vector3(0, c.aim_height, 0)
		var seg := to - from
		var u: float = clamp((cp - from).dot(seg) / max(seg.length_squared(), 0.0001), 0.0, 1.0)
		var r: float = c.hit_radius if c.get("hit_radius") != null else 0.6
		if (from + seg * u).distance_to(cp) < r:
			c.take_damage(damage, from, vel.normalized() * 4.0, true)
			G.stats.arrow_hits += 1
			G.sound("hit", cp, -3.0)
			G.main.spark(cp)
			queue_free()
			return
	var hit := G.ray(from, to, G.L_WORLD | G.L_CREATURE, [], true)
	if hit:
		var col = hit.collider
		var creature = col.get_meta("creature") if col and col.has_meta("creature") else (col if col and col.has_method("take_damage") else null)
		if creature and creature != shooter and creature.alive():
			creature.take_damage(damage, from, vel.normalized() * 4.0, true)
			G.stats.arrow_hits += 1
			queue_free()
			return
		global_position = hit.position
		flying = false
		G.sound("arrow_hit", hit.position, -4.0)
		life = 0.0
		if col is Node3D:
			call_deferred("reparent", col, true)
		return
	global_position = to
	_orient()
	if life > 6.0:
		queue_free()
