extends Control
## Touch-first input: a floating stick on the left, camera drag on the right, big action buttons.
## Keyboard and mouse also work, for testing on a computer later.

var move := Vector2.ZERO          ## x = right, y = forward. Length 0..1.
var look := Vector2.ZERO          ## Pixels of camera drag since last read.
var held := {}
var _pressed_at := {}
var _released_at := {}
var buttons: Array = []
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var look_index := -1
var look_last := Vector2.ZERO
var unit := 60.0
var keys := {}
var enabled := true

const MOUSE_INDEX := 99
## Once a real touch arrives, mouse events are copies of touches made by the browser or engine:
## ignore them, or a finger on the stick would also turn the camera.
var touch_seen := false
const ACTIONS := ["jump", "attack", "block", "dodge", "bow", "lock", "sneak", "pause"]


func _ready() -> void:
	G.inp = self
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in ACTIONS:
		held[a] = false
		_pressed_at[a] = -10.0
		_released_at[a] = -10.0
	get_viewport().size_changed.connect(_layout)
	_layout()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _layout() -> void:
	var s := get_viewport_rect().size
	unit = clamp(min(s.y, s.x) * 0.085, 34.0, 110.0)
	var r := unit
	var m := r * 0.55
	var a := Vector2(s.x - m - r * 1.45, s.y - m - r * 1.45)
	buttons = [
		{"name": "attack", "c": a, "r": r * 1.4, "t": -1},
		{"name": "jump", "c": a + Vector2(0.2 * r, -2.9 * r), "r": r * 1.05, "t": -1},
		{"name": "dodge", "c": a + Vector2(-2.85 * r, 0.45 * r), "r": r, "t": -1},
		{"name": "block", "c": a + Vector2(-2.55 * r, -2.1 * r), "r": r, "t": -1},
		{"name": "bow", "c": a + Vector2(-1.2 * r, -4.9 * r), "r": r, "t": -1},
		{"name": "lock", "c": a + Vector2(-4.6 * r, -1.0 * r), "r": r * 0.75, "t": -1},
		{"name": "sneak", "c": Vector2(m + r * 0.8, s.y * 0.42), "r": r * 0.75, "t": -1},
		{"name": "pause", "c": Vector2(s.x - m - r * 0.5, m + r * 0.5), "r": r * 0.55, "t": -1},
	]
	queue_redraw()


func just_pressed(action: String, window := 0.15) -> bool:
	if _now() - _pressed_at[action] <= window:
		_pressed_at[action] = -10.0
		return true
	return false


func just_released(action: String, window := 0.2) -> bool:
	if _now() - _released_at[action] <= window:
		_released_at[action] = -10.0
		return true
	return false


func take_look() -> Vector2:
	var l := look
	look = Vector2.ZERO
	return l


func _press(a: String) -> void:
	if not held[a]:
		held[a] = true
		_pressed_at[a] = _now()
		queue_redraw()


func _release(a: String) -> void:
	if held[a]:
		held[a] = false
		_released_at[a] = _now()
		queue_redraw()


func release_all() -> void:
	for a in ACTIONS:
		_release(a)
	for b in buttons:
		b.t = -1
	joy_index = -1
	look_index = -1
	move = Vector2.ZERO


func _button_at(p: Vector2) -> Dictionary:
	for b in buttons:
		if p.distance_to(b.c) <= b.r * 1.15:
			return b
	return {}


func _touch_down(index: int, p: Vector2) -> void:
	var b := _button_at(p)
	if not b.is_empty() and b.t == -1:
		b.t = index
		_press(b.name)
		return
	var s := get_viewport_rect().size
	if p.x < s.x * 0.42 and p.y > s.y * 0.22 and joy_index == -1:
		joy_index = index
		joy_origin = p
		joy_pos = p
		_update_joy()
	elif look_index == -1:
		look_index = index
		look_last = p


func _touch_up(index: int) -> void:
	for b in buttons:
		if b.t == index:
			b.t = -1
			_release(b.name)
	if index == joy_index:
		joy_index = -1
		move = Vector2.ZERO
		queue_redraw()
	if index == look_index:
		look_index = -1


func _touch_drag(index: int, p: Vector2, rel: Vector2) -> void:
	if index == joy_index:
		joy_pos = p
		_update_joy()
	elif index == look_index:
		# Work out the movement ourselves: with two fingers down, the browser build's own
		# "relative" can be measured from the other finger, which made the camera jump.
		var d := p - look_last
		look_last = p
		var cap := unit * 3.0
		if d.length() > cap:
			d = d.normalized() * cap
		look += d


func _update_joy() -> void:
	var maxr := unit * 1.25
	var v := joy_pos - joy_origin
	if v.length() > maxr:
		# Let the base trail the thumb so the stick never "runs out".
		joy_origin = joy_pos - v.normalized() * maxr
		v = joy_pos - joy_origin
	var n := v / maxr
	if n.length() < 0.12:
		n = Vector2.ZERO
	move = Vector2(n.x, -n.y)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch_seen = true
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_touch_drag(event.index, event.position, event.relative)
	elif event is InputEventMouseButton and event.device != -1 and not touch_seen:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch_down(MOUSE_INDEX, event.position)
			else:
				_touch_up(MOUSE_INDEX)
	elif event is InputEventMouseMotion and event.device != -1 and not touch_seen:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_touch_drag(MOUSE_INDEX, event.position, event.relative)
	elif event is InputEventKey and not event.echo:
		_key(event.physical_keycode, event.pressed)


func _key(code: int, down: bool) -> void:
	keys[code] = down
	var map := {KEY_SPACE: "jump", KEY_J: "attack", KEY_K: "block", KEY_L: "dodge", KEY_I: "bow",
		KEY_TAB: "lock", KEY_Q: "lock", KEY_C: "sneak", KEY_ESCAPE: "pause", KEY_SHIFT: "dodge"}
	if map.has(code):
		if down:
			_press(map[code])
		else:
			_release(map[code])


func _process(delta: float) -> void:
	if joy_index == -1:
		var k := Vector2.ZERO
		if keys.get(KEY_W, false): k.y += 1
		if keys.get(KEY_S, false): k.y -= 1
		if keys.get(KEY_A, false): k.x -= 1
		if keys.get(KEY_D, false): k.x += 1
		move = k.normalized() if k != Vector2.ZERO else Vector2.ZERO
	var kl := Vector2.ZERO
	if keys.get(KEY_LEFT, false): kl.x -= 1
	if keys.get(KEY_RIGHT, false): kl.x += 1
	if keys.get(KEY_UP, false): kl.y -= 1
	if keys.get(KEY_DOWN, false): kl.y += 1
	look += kl * 500.0 * delta
	queue_redraw()


func _label(name: String) -> String:
	var p = G.player
	match name:
		"attack": return "Hit"
		"jump":
			if p and p.is_gliding(): return "Fold"
			if p and p.is_climbing(): return "Leap"
			if p and p.in_air(): return "Glide"
			return "Jump"
		"dodge":
			if p and p.is_climbing(): return "Let go"
			return "Roll"
		"block": return "Block"
		"bow": return "Bow"
		"lock": return "Target"
		"sneak": return "Sneak"
		"pause": return "II"
	return name


func _active(name: String) -> bool:
	var p = G.player
	if held.get(name, false):
		return true
	if p == null:
		return false
	match name:
		"sneak": return p.sneaking
		"lock": return p.lock_target != null
	return false


func _draw() -> void:
	if not visible or not G.started or G.finished:
		return
	var font := ThemeDB.fallback_font
	# Stick
	var s := get_viewport_rect().size
	if joy_index != -1:
		draw_circle(joy_origin, unit * 1.25, Color(1, 1, 1, 0.12))
		draw_arc(joy_origin, unit * 1.25, 0, TAU, 32, Color(1, 1, 1, 0.35), 2.0)
		var knob := joy_origin + Vector2(move.x, -move.y) * unit * 1.25
		draw_circle(knob, unit * 0.55, Color(1, 1, 1, 0.45))
	else:
		var ghost := Vector2(unit * 2.4, s.y - unit * 2.4)
		draw_arc(ghost, unit * 1.25, 0, TAU, 32, Color(1, 1, 1, 0.16), 2.0)
		draw_circle(ghost, unit * 0.5, Color(1, 1, 1, 0.1))
	for b in buttons:
		var on := _active(b.name)
		var base := Color(0.08, 0.1, 0.06, 0.38) if not on else Color(1.0, 0.85, 0.45, 0.55)
		if b.name == "attack":
			base = Color(0.35, 0.08, 0.05, 0.42) if not on else Color(1.0, 0.5, 0.3, 0.6)
		draw_circle(b.c, b.r, base)
		draw_arc(b.c, b.r, 0, TAU, 32, Color(1, 1, 1, 0.55 if on else 0.32), 2.0)
		var txt := _label(b.name)
		var fs := int(b.r * (0.5 if txt.length() <= 4 else 0.38))
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, b.c + Vector2(-tw * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))
	# Bow draw ring
	var p = G.player
	if p and p.bow_draw >= 0.0:
		for b in buttons:
			if b.name == "bow":
				draw_arc(b.c, b.r + 6, -PI * 0.5, -PI * 0.5 + TAU * p.draw_fraction(), 32, Color(1, 0.9, 0.5, 0.9), 5.0)
