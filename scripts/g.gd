extends Node
## Global references shared by the prototype's systems.

var main: Node3D
var player: CharacterBody3D
var cam: Node3D
var wind: Node
var pack: Node
var hud: CanvasLayer
var sfx: Node
var inp: Control
var chunks: Array = []
var wolves: Array = []
var prey: Array = []
var updrafts: Array = []
var loot := {"meat": 0, "hide": 0, "feathers": 0, "shells": 0}
var stats := {"strikes": 0, "lunges": 0, "hits_on_player": 0, "arrows": 0, "arrow_hits": 0}
var started := false
var finished := false
var show_fps := true
var shadows := false

const L_WORLD := 1
const L_PLAYER := 2
const L_CREATURE := 4


func reset() -> void:
	chunks.clear()
	wolves.clear()
	prey.clear()
	updrafts.clear()
	loot = {"meat": 0, "hide": 0, "feathers": 0, "shells": 0}
	started = false
	finished = false
	stats = {"strikes": 0, "lunges": 0, "hits_on_player": 0, "arrows": 0, "arrow_hits": 0}


func chunk_at(pos: Vector3) -> Node:
	for c in chunks:
		if c.contains(pos):
			return c
	return null


## The chunk under or nearest to a position, preferring ones below it.
func chunk_near(pos: Vector3) -> Node:
	var best: Node = null
	var bd := INF
	for c in chunks:
		var d: float = Vector2(pos.x - c.center.x, pos.z - c.center.z).length() - c.radius
		d = max(d, 0.0) + abs(pos.y - c.top_y()) * 0.6
		if c.top_y() > pos.y + 4.0:
			d += 20.0
		if d < bd:
			bd = d
			best = c
	return best


## Can a gliding wolf get from chunk a to chunk b in one leap?
func chunk_link(a: Node, b: Node) -> bool:
	var dh: float = b.top_y() - a.top_y()
	var dd := Vector2(b.center.x - a.center.x, b.center.z - a.center.z).length()
	return dh <= 8.0 and dd < 52.0


## First chunk to leap to on the way from a to b, or null if there's no route.
func next_hop(a: Node, b: Node) -> Node:
	if a == null or b == null or a == b:
		return null
	var prev := {a: null}
	var queue: Array = [a]
	while not queue.is_empty():
		var c: Node = queue.pop_front()
		if c == b:
			break
		for n in chunks:
			if not prev.has(n) and chunk_link(c, n):
				prev[n] = c
				queue.append(n)
	if not prev.has(b):
		return null
	var step: Node = b
	while prev[step] != a:
		step = prev[step]
	return step


func creatures() -> Array:
	var out: Array = []
	for w in wolves:
		if is_instance_valid(w) and w.alive():
			out.append(w)
	for p in prey:
		if is_instance_valid(p) and p.alive():
			out.append(p)
	return out


func ray(from: Vector3, to: Vector3, mask := L_WORLD, exclude: Array = [], areas := false) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	q.collide_with_areas = areas
	return main.get_world_3d().direct_space_state.intersect_ray(q)


func sound(n: String, pos = null, vol_db := 0.0, cooldown := 0.0) -> void:
	if sfx:
		sfx.play(n, pos, vol_db, 0.08, cooldown)


func toast(text: String, color := Color.WHITE) -> void:
	if hud:
		hud.toast(text, color)
