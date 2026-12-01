extends CanvasLayer
## Minimal HUD: small health and stamina bars that fade when full, a wind marker, target and aim marks,
## short messages, plus the start, pause and finish screens.

var draw_layer: Control
var toast_box: VBoxContainer
var banner_label: Label
var banner_t := 0.0
var big_label: Label
var big_sub: Label
var loot_label: Label
var fps_label: Label
var overlay: Control
var pause_menu: Control
var bars_alpha := 0.0
var hp_shown := 100.0
var unit := 20.0
var elapsed := 0.0


func _ready() -> void:
	G.hud = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	var vs := get_viewport().get_visible_rect().size
	unit = max(min(vs.x, vs.y) / 36.0, 12.0)
	draw_layer = Control.new()
	draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_layer.draw.connect(_draw_hud)
	add_child(draw_layer)

	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.position = Vector2(-unit * 16, unit * 4.2)
	toast_box.size = Vector2(unit * 32, unit * 8)
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(toast_box)

	banner_label = _label(int(unit * 1.5), Color(1.0, 0.85, 0.5))
	banner_label.set_anchors_preset(Control.PRESET_CENTER)
	banner_label.position = Vector2(-unit * 20, -unit * 6)
	banner_label.size = Vector2(unit * 40, unit * 3)
	add_child(banner_label)

	big_label = _label(int(unit * 2.0), Color(1, 0.8, 0.75))
	big_label.set_anchors_preset(Control.PRESET_CENTER)
	big_label.position = Vector2(-unit * 20, -unit * 2)
	big_label.size = Vector2(unit * 40, unit * 3)
	add_child(big_label)
	big_sub = _label(int(unit * 1.0), Color(1, 1, 1, 0.8))
	big_sub.set_anchors_preset(Control.PRESET_CENTER)
	big_sub.position = Vector2(-unit * 20, unit * 1.2)
	big_sub.size = Vector2(unit * 40, unit * 2)
	add_child(big_sub)

	loot_label = _label(int(unit * 0.75), Color(1, 1, 1, 0.75))
	loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	loot_label.position = Vector2(unit * 0.8, unit * 3.0)
	loot_label.size = Vector2(unit * 20, unit)
	add_child(loot_label)

	fps_label = _label(int(unit * 0.7), Color(1, 1, 0.6))
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fps_label.position = Vector2(unit * 0.8, unit * 4.1)
	fps_label.size = Vector2(unit * 20, unit)
	add_child(fps_label)
	_start_screen()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", max(int(size / 5.0), 3))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func toast(text: String, color := Color.WHITE) -> void:
	var l := _label(int(unit * 0.85), color)
	l.text = text
	l.custom_minimum_size = Vector2(unit * 32, 0)
	toast_box.add_child(l)
	while toast_box.get_child_count() > 3:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := l.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func banner(text: String) -> void:
	banner_label.text = text
	banner_t = 4.0


func big_message(a: String, b: String) -> void:
	big_label.text = a
	big_sub.text = b


func _process(delta: float) -> void:
	elapsed += delta if G.started and not G.finished and not get_tree().paused else 0.0
	banner_t -= delta
	banner_label.modulate.a = clamp(banner_t, 0.0, 1.0)
	var p = G.player
	if p:
		var full: bool = p.hp >= p.max_hp - 0.5 and p.stamina >= p.max_stamina - 0.5
		bars_alpha = move_toward(bars_alpha, 0.0 if full else 1.0, delta * (0.7 if full else 4.0))
		hp_shown = move_toward(hp_shown, p.hp, delta * 60.0)
	var l := G.loot
	var bits: Array = []
	for k in ["meat", "hide", "feathers", "shells"]:
		if l[k] > 0:
			bits.append("%s %d" % [k.capitalize(), l[k]])
	loot_label.text = "  ".join(bits)
	fps_label.visible = G.show_fps
	if G.show_fps:
		fps_label.text = "%d fps  %d draws  %d objects" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)]
	draw_layer.queue_redraw()


func _draw_hud() -> void:
	var c := draw_layer
	var p = G.player
	if p == null or not G.started:
		return
	var s := c.get_viewport_rect().size
	var font := ThemeDB.fallback_font
	# Bars (top-left), fading out when full.
	var a := bars_alpha
	if a > 0.01:
		var x := unit * 0.8
		var y := unit * 0.8
		var w := unit * 11.0
		var h := unit * 0.55
		c.draw_rect(Rect2(x - 2, y - 2, w + 4, h + 4), Color(0, 0, 0, 0.45 * a))
		c.draw_rect(Rect2(x, y, w * hp_shown / p.max_hp, h), Color(0.95, 0.45, 0.35, 0.9 * a))
		c.draw_rect(Rect2(x, y, w * p.hp / p.max_hp, h), Color(0.85, 0.2, 0.2, 0.95 * a))
		y += h + unit * 0.35
		c.draw_rect(Rect2(x - 2, y - 2, w + 4, h * 0.8 + 4), Color(0, 0, 0, 0.45 * a))
		var sc := Color(0.95, 0.85, 0.3, 0.95 * a) if not p.winded else Color(1.0, 0.45, 0.2, (0.6 + 0.4 * sin(elapsed * 12.0)) * a)
		c.draw_rect(Rect2(x, y, w * p.stamina / p.max_stamina, h * 0.8), sc)

	# Wind marker (top centre): arrow shows where the wind blows relative to your view.
	var wc := Vector2(s.x * 0.5, unit * 1.9)
	var wind = G.wind
	var rel: float = wind.angle - G.cam.yaw
	# World direction (sin a, cos a) seen from a camera facing (-sin yaw, -cos yaw).
	var d3 := Vector3(sin(wind.angle), 0, cos(wind.angle))
	var sx: float = d3.dot(G.cam.right_flat())
	var sy: float = -d3.dot(G.cam.forward_flat())
	var dir2 := Vector2(sx, sy).normalized()
	var pulse := 0.0
	var col := Color(1, 1, 1, 0.6)
	if wind.warning():
		pulse = 0.5 + 0.5 * sin(elapsed * 14.0)
		col = Color(1.0, 0.9, 0.5, 0.9)
	elif wind.gusting():
		pulse = 1.0
		col = Color(1.0, 0.6, 0.3, 1.0)
	var r := unit * (1.0 + pulse * 0.35)
	c.draw_arc(wc, r, 0, TAU, 24, Color(col.r, col.g, col.b, 0.35), 2.0)
	var tip := wc + dir2 * r * 0.9
	var back := wc - dir2 * r * 0.6
	var perp := Vector2(-dir2.y, dir2.x) * r * 0.4
	c.draw_colored_polygon(PackedVector2Array([tip, back + perp, wc - dir2 * r * 0.25, back - perp]), col)
	var label := "WIND" if not wind.warning() else "GUST COMING"
	if wind.gusting():
		label = "GUST!"
	var fs := int(unit * 0.6)
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(font, wc + Vector2(-tw * 0.5, r + fs * 1.2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	var cam: Camera3D = G.cam.camera
	# Lock-on marker
	if p.lock_target and is_instance_valid(p.lock_target):
		var wp: Vector3 = p.lock_target.global_position + Vector3(0, 1.6 if p.lock_target.get("is_leader") else 1.3, 0)
		if not cam.is_position_behind(wp):
			var sp := cam.unproject_position(wp)
			var lc := Color(1.0, 0.45, 0.3) if p.lock_target.get("is_leader") else Color(1, 1, 1)
			c.draw_arc(sp, unit * 0.7, 0, TAU, 20, lc, 3.0)
			c.draw_circle(sp, unit * 0.15, lc)
			if p.lock_target.get("is_leader"):
				c.draw_string(font, sp + Vector2(-unit * 1.4, -unit * 1.0), "LEADER", HORIZONTAL_ALIGNMENT_LEFT, -1, int(unit * 0.6), lc)
			var hpf: float = p.lock_target.hp / p.lock_target.max_hp
			c.draw_rect(Rect2(sp.x - unit, sp.y + unit, unit * 2.0, unit * 0.22), Color(0, 0, 0, 0.5))
			c.draw_rect(Rect2(sp.x - unit, sp.y + unit, unit * 2.0 * hpf, unit * 0.22), lc)
	# Bow aim
	if p.bow_draw >= 0.0:
		var sp := s * 0.5
		var col2 := Color(1, 1, 1, 0.8)
		if p.aim_target and is_instance_valid(p.aim_target):
			var ap: Vector3 = p.aim_target.global_position + Vector3(0, 0.6, 0)
			if not cam.is_position_behind(ap):
				sp = cam.unproject_position(ap)
				col2 = Color(1.0, 0.85, 0.4, 0.95)
		var rr: float = unit * (1.4 - p.draw_fraction() * 0.8)
		c.draw_arc(sp, rr, 0, TAU, 20, col2, 2.0)
		c.draw_circle(sp, 3.0, col2)
	# Hurt vignette
	if p.hurt_flash > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.8, 0.0, 0.0, p.hurt_flash * 0.18))


# ---------- Screens ----------

func _panel(title: String, body: String) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.06, 0.03, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(unit * 34, 0)
	box.position = Vector2(-unit * 17, -unit * 13)
	box.add_theme_constant_override("separation", int(unit * 0.5))
	root.add_child(box)
	var t := _label(int(unit * 2.0), Color(1.0, 0.86, 0.55))
	t.text = title
	box.add_child(t)
	var b := _label(int(unit * 0.8), Color(1, 1, 1, 0.92))
	b.text = body
	box.add_child(b)
	root.set_meta("box", box)
	return root


func _button(box: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", int(unit * 1.0))
	b.custom_minimum_size = Vector2(unit * 16, unit * 3.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	box.add_child(b)
	return b


const HELP := "Left side: drag to move.  Right side: drag to look.\nWalk into a trunk to climb (uses stamina). Leap climbs fast; Let go drops.\nJump, then tap Glide in the air to open the glider cloak. Rising air lifts you.\nHit, Block (hold), Roll. Hold Bow to draw, release to shoot. Target locks onto a wolf.\nSneak makes you quieter. Gusts are announced at the top: hold on, or stay off thin limbs.\nRead the prey: birds burst up, grazers bolt, crawlers freeze when the wolves are near.\nFind the pale pack leader. Wound it and the pack falters."


func _start_screen() -> void:
	var vs := get_viewport().get_visible_rect().size
	var turn := "Turn your phone sideways for the best view.\n\n" if vs.y > vs.x else ""
	overlay = _panel("The Pit: the Hanging Forest", turn + "Tap anywhere to start.\n\nThe Delvers' lift has set you down on the wall of the Pit. Climb down through the wall forest to the camp, cross the canopy, get past the wolf pack, and find the way down in their den.\n\n" + HELP)
	add_child(overlay)
	_button(overlay.get_meta("box"), "Start", _on_start)


func _input(event: InputEvent) -> void:
	# Any tap on the start screen starts the game (bigger target than the button).
	if overlay and not G.started and event is InputEventScreenTouch and not event.pressed:
		get_viewport().set_input_as_handled()
		_on_start()


func _on_start() -> void:
	if overlay == null:
		return
	overlay.queue_free()
	overlay = null
	G.started = true
	if G.sfx:
		G.sfx.start_ambience()
	G.inp.enabled = true
	G.toast("You step off the Delvers' lift onto the wall forest. The camp is far below.", Color(0.9, 1.0, 0.85))


func open_pause() -> void:
	if pause_menu or not G.started:
		return
	get_tree().paused = true
	G.inp.release_all()
	G.inp.enabled = false
	pause_menu = _panel("Paused", HELP)
	add_child(pause_menu)
	var box: Control = pause_menu.get_meta("box")
	_button(box, "Resume", close_pause)
	_button(box, "Restart", _restart)
	var fps := _button(box, "FPS: " + ("on" if G.show_fps else "off"), func(): pass)
	fps.pressed.connect(func():
		G.show_fps = not G.show_fps
		fps.text = "FPS: " + ("on" if G.show_fps else "off"))
	var sh := _button(box, "Shadows: " + ("on" if G.shadows else "off"), func(): pass)
	sh.pressed.connect(func():
		G.shadows = not G.shadows
		G.main.apply_quality()
		sh.text = "Shadows: " + ("on" if G.shadows else "off"))
	_button(box, "Report a bug", _report_bug)


## Opens a new GitHub issue in Elpis- with what's happening in the game filled in.
func _report_bug() -> void:
	var p = G.player
	var info := "Where: %s\nPosition: %s\nHealth %d, stamina %d\nPack: %s, leader %s\nFPS: %d, draws: %d\nTime in run: %ds\nDevice: %s" % [
		G.chunk_near(p.global_position).chunk_name if G.chunk_near(p.global_position) else "?",
		p.global_position.snapped(Vector3(0.1, 0.1, 0.1)), int(p.hp), int(p.stamina),
		G.pack.mode, G.pack.leader_state, Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		int(elapsed), OS.get_name()]
	if OS.has_feature("web"):
		var ua = JavaScriptBridge.eval("navigator.userAgent", true)
		if typeof(ua) == TYPE_STRING:
			info += "\nBrowser: " + ua
	var body := "**What happened?**\n\n\n**What did you expect?**\n\n\n---\nGame info (filled in automatically):\n```\n%s\n```" % info
	var url := "https://github.com/ChristianHReed/Elpis-/issues/new?labels=bug&title=%s&body=%s" % [
		"Bug: ".uri_encode(), body.uri_encode()]
	if OS.has_feature("web"):
		# Same-tab navigation isn't blocked as a pop-up on iOS Safari.
		JavaScriptBridge.eval("window.location.href = %s;" % JSON.stringify(url))
	else:
		OS.shell_open(url)


func close_pause() -> void:
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
	get_tree().paused = false
	G.inp.enabled = true


func _restart() -> void:
	get_tree().paused = false
	G.main.restart()


func finish() -> void:
	G.sound("chime")
	G.finished = true
	G.inp.release_all()
	G.inp.enabled = false
	var leader: String = G.pack.leader_state
	var lt: String = {"healthy": "The leader is still out there.", "wounded": "You left the leader wounded.", "dead": "You brought down the pack leader."}[leader]
	var t := int(elapsed)
	overlay = _panel("You found the way down", "%s\nTime: %d:%02d\n\nThe understory and the Rootdark wait below. This is where the prototype ends.\nTell Claude what felt good and what didn't." % [lt, t / 60, t % 60])
	add_child(overlay)
	_button(overlay.get_meta("box"), "Play again", _restart)
