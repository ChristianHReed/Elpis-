extends Node
## Sound effects: a small pool of 3D players (so you can hear where wolves are) and 2D ones,
## plus the wind bed that swells with gusts and hums over updrafts.

var streams := {}
var pool3d: Array = []
var pool2d: Array = []
var next3d := 0
var next2d := 0
var wind_player: AudioStreamPlayer
var gust_was := false
var muted := false

const NAMES := ["arrow_hit", "bark0", "bark1", "block", "bow_draw", "bow_release", "chime", "chirp",
	"crack", "flock", "flutter", "glide_open", "grab0", "grab1", "gust", "hit", "hooves", "howl",
	"hurt", "land", "leader_bark", "snarl", "step0", "step1", "step2", "swing", "updraft_loop",
	"wind_loop", "yelp"]


func _ready() -> void:
	G.sfx = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var s = load("res://sounds/%s.wav" % n)
		if s:
			streams[n] = s
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 90.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		pool3d.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool2d.append(p)
	wind_player = AudioStreamPlayer.new()
	wind_player.stream = _looped("wind_loop")
	wind_player.volume_db = -18.0
	add_child(wind_player)
	for u in G.updrafts:
		var p := AudioStreamPlayer3D.new()
		p.stream = _looped("updraft_loop")
		p.unit_size = 5.0
		p.max_distance = 40.0
		p.volume_db = -6.0
		p.position = u.pos + Vector3(0, 30, 0)
		add_child(p)
		p.set_meta("loop", true)


func _looped(n: String) -> AudioStream:
	var s: AudioStreamWAV = streams.get(n)
	if s == null:
		return null
	s = s.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func start_ambience() -> void:
	if wind_player.stream and not wind_player.playing:
		wind_player.play()
	for c in get_children():
		if c.has_meta("loop") and not c.playing:
			c.play()


## Plays a sound at a world position (3D) or flat (pos == null).
var last_played := {}


func play(n: String, pos = null, vol_db := 0.0, pitch_var := 0.08, cooldown := 0.0) -> void:
	if muted or not streams.has(n):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if cooldown > 0.0 and now - last_played.get(n, -99.0) < cooldown:
		return
	last_played[n] = now
	if pos == null:
		var p: AudioStreamPlayer = pool2d[next2d]
		next2d = (next2d + 1) % pool2d.size()
		p.stream = streams[n]
		p.volume_db = vol_db
		p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
		p.play()
	else:
		# Skip sounds too far to hear, and reuse the oldest player.
		if G.cam and (pos as Vector3).distance_to(G.cam.global_position) > 90.0:
			return
		var p: AudioStreamPlayer3D = pool3d[next3d]
		next3d = (next3d + 1) % pool3d.size()
		p.stream = streams[n]
		p.global_position = pos
		p.volume_db = vol_db
		p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
		p.play()


func _process(delta: float) -> void:
	var w = G.wind
	if w == null:
		return
	# Wind bed swells before and during gusts; gust whoosh when one hits.
	var target: float = -18.0 + 14.0 * w.gust_power
	wind_player.volume_db = lerp(wind_player.volume_db, target, clamp(delta * 3.0, 0.0, 1.0))
	if w.gusting() and not gust_was:
		play("gust", null, -2.0, 0.05)
	gust_was = w.gusting()
