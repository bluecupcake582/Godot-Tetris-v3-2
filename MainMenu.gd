extends Node2D

const COLORS = {
	1: Color(0.0, 0.9, 0.9, 0.6),
	2: Color(0.9, 0.8, 0.0, 0.6),
	3: Color(0.6, 0.0, 0.9, 0.6),
	4: Color(0.0, 0.6, 0.9, 0.6),
	5: Color(0.9, 0.2, 0.2, 0.6),
	6: Color(0.1, 0.4, 0.9, 0.6),
	7: Color(0.9, 0.5, 0.0, 0.6),
}

const PIECES = {
	1: [Vector2(0,0), Vector2(1,0), Vector2(2,0), Vector2(3,0)],
	2: [Vector2(0,0), Vector2(1,0), Vector2(0,1), Vector2(1,1)],
	3: [Vector2(1,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
	4: [Vector2(1,0), Vector2(2,0), Vector2(0,1), Vector2(1,1)],
	5: [Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(2,1)],
	6: [Vector2(0,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
	7: [Vector2(2,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
}

var screen_size: Vector2
var bg_pieces = []
var anim_time = 0.0

var btn_new_game: Rect2
var btn_continue: Rect2
var btn_high_score: Rect2
var btn_settings: Rect2
var btn_quit: Rect2
var btn_hover = -1

var current_screen = "menu"
var diff_btns: Array = []
var back_rect_settings: Rect2
var back_rect_highscore: Rect2

func _ready():
	screen_size = get_viewport().get_visible_rect().size
	_build_layout()
	_spawn_bg_pieces()
	queue_redraw()

func _build_layout():
	var cx = screen_size.x / 2.0
	var btn_w = 270.0
	var btn_h = 58.0
	var btn_x = cx - btn_w / 2.0
	var start_y = screen_size.y * 0.40

	btn_new_game   = Rect2(btn_x, start_y,       btn_w, btn_h)
	btn_continue   = Rect2(btn_x, start_y + 70,  btn_w, btn_h)
	btn_high_score = Rect2(btn_x, start_y + 140, btn_w, btn_h)
	btn_settings   = Rect2(btn_x, start_y + 210, btn_w, btn_h)
	btn_quit       = Rect2(btn_x, start_y + 300, btn_w, btn_h)

	# Difficulty buttons — 3 equal buttons spaced inside 344px panel
	var dw = 88.0
	var dh = 50.0
	var d_start_x = cx - 148.0
	var dy = screen_size.y * 0.25 + 170.0
	diff_btns = [
		Rect2(d_start_x,          dy, dw, dh),
		Rect2(d_start_x + 104.0,  dy, dw, dh),
		Rect2(d_start_x + 208.0,  dy, dw, dh),
	]

	var s_panel_bottom = screen_size.y * 0.25 + screen_size.y * 0.56
	back_rect_settings  = Rect2(cx - 90, s_panel_bottom - 72, 180, 50)
	var h_panel_bottom  = screen_size.y * 0.22 + screen_size.y * 0.60
	back_rect_highscore = Rect2(cx - 90, h_panel_bottom - 72, 180, 50)

# ---- BACKGROUND (lane-based, no overlap) ----

func _spawn_bg_pieces():
	bg_pieces = []
	var lane_w = 52.0
	var num_lanes = int(screen_size.x / lane_w) + 1
	for i in num_lanes:
		var t = randi() % 7 + 1
		var cs = randi_range(13, 20)
		bg_pieces.append({
			"type":    t,
			"cells":   PIECES[t].duplicate(),
			"lane":    i,
			"lane_w":  lane_w,
			"cs":      cs,
			"x":       i * lane_w + 2.0,
			"y":       randf_range(-screen_size.y, 0.0),
			"speed":   randf_range(24, 52),
		})

func _reset_piece(p: Dictionary):
	var t = randi() % 7 + 1
	var cs = randi_range(13, 20)
	p["type"]  = t
	p["cells"] = PIECES[t].duplicate()
	p["cs"]    = cs
	p["x"]     = p["lane"] * p["lane_w"] + 2.0
	p["y"]     = randf_range(-100, -30)
	p["speed"] = randf_range(24, 52)

func _process(delta):
	anim_time += delta
	for p in bg_pieces:
		p["y"] += p["speed"] * delta
		if p["y"] > screen_size.y + 80:
			_reset_piece(p)
	queue_redraw()

# ---- DRAW ----

func _draw():
	draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), Color(0.04, 0.04, 0.10))

	# Grid lines
	var gs = 36
	for xi in range(0, int(screen_size.x) + gs, gs):
		draw_line(Vector2(xi, 0), Vector2(xi, screen_size.y), Color(0.11, 0.11, 0.20, 0.32), 1.0)
	for yi in range(0, int(screen_size.y) + gs, gs):
		draw_line(Vector2(0, yi), Vector2(screen_size.x, yi), Color(0.11, 0.11, 0.20, 0.32), 1.0)

	# Falling bg pieces
	for p in bg_pieces:
		var cs = p["cs"]
		for c in p["cells"]:
			var rx = p["x"] + c.x * (cs + 1)
			var ry = p["y"] + c.y * (cs + 1)
			var col = COLORS[p["type"]]
			draw_rect(Rect2(rx, ry, cs, cs), col)
			draw_rect(Rect2(rx, ry, cs, 2), col.lightened(0.35))
			draw_rect(Rect2(rx, ry, 2, cs), col.lightened(0.25))

	# Central readability vignette
	var vw = screen_size.x * 0.90
	var vh = screen_size.y * 0.90
	draw_rect(Rect2((screen_size.x - vw)/2, (screen_size.y - vh)/2, vw, vh),
		Color(0.04, 0.04, 0.10, 0.52))

	match current_screen:
		"menu":      _draw_menu()
		"settings":  _draw_settings()
		"highscore": _draw_highscore()

# ---- MENU ----

func _draw_menu():
	var cx = screen_size.x / 2.0
	var font = ThemeDB.fallback_font

	var title_y = screen_size.y * 0.22

	# Glow
	for g in 4:
		var gs2 = (4 - g) * 8.0
		draw_rect(Rect2(cx - 162 - gs2, title_y - 50 - gs2, 324 + gs2*2, 92 + gs2*2),
			Color(0.28, 0.08, 0.70, 0.04))

	# Panel
	var tp = Rect2(cx - 160, title_y - 48, 320, 88)
	draw_rect(tp, Color(0.06, 0.04, 0.16, 0.96))
	draw_rect(tp, Color(0.55, 0.22, 1.0, 0.75), false, 2.5)
	var pulse = (sin(anim_time * 2.2) + 1.0) / 2.0
	draw_rect(Rect2(tp.position.x, tp.position.y, tp.size.x, 4),
		Color(0.45 + pulse*0.35, 0.15, 1.0, 0.90))

	# "TETRIS" — each letter drawn individually at fixed offsets to guarantee no gaps
	var letter_data = [
		["T", Color(0.0,  0.90, 0.90)],
		["E", Color(0.90, 0.80, 0.00)],
		["T", Color(0.65, 0.20, 1.00)],
		["R", Color(0.0,  0.75, 0.90)],
		["I", Color(0.90, 0.25, 0.25)],
		["S", Color(0.20, 0.50, 1.00)],
	]
	var fsz = 44
	var cw  = 28.0   # fixed char advance for size 44 default font
	var total_w = letter_data.size() * cw
	var lx = cx - total_w / 2.0
	for ld in letter_data:
		draw_string(font, Vector2(lx, title_y - 2), ld[0],
			HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ld[1])
		lx += cw

	# "ENHANCED"
	var enh = "ENHANCED"
	var enh_cw = 12.5
	var enh_w = enh.length() * enh_cw
	draw_string(font, Vector2(cx - enh_w / 2.0, title_y + 36),
		enh, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.72, 0.50, 1.0, 0.95))

	# Buttons
	var btn_defs = [
		[btn_new_game,   "NEW GAME",   "▶", Color(0.12, 0.50, 0.12), Color(0.25, 1.00, 0.25)],
		[btn_continue,   "CONTINUE",   "↺", Color(0.08, 0.28, 0.52), Color(0.25, 0.65, 1.00)],
		[btn_high_score, "HIGH SCORE", "★", Color(0.45, 0.30, 0.00), Color(1.00, 0.78, 0.00)],
		[btn_settings,   "SETTINGS",   "⚙", Color(0.20, 0.12, 0.40), Color(0.65, 0.38, 1.00)],
		[btn_quit,       "QUIT GAME",  "✕", Color(0.45, 0.08, 0.08), Color(1.00, 0.30, 0.30)],
	]

	for i in btn_defs.size():
		var bd     = btn_defs[i]
		var rect: Rect2 = bd[0]
		var label: String = bd[1]
		var icon: String  = bd[2]
		var bg_c: Color   = bd[3]
		var tx_c: Color   = bd[4]

		var disabled = (i == 1 and not GameData.has_saved_game)
		if disabled:
			bg_c = Color(0.10, 0.10, 0.16)
			tx_c = Color(0.35, 0.35, 0.46)

		var hov = (btn_hover == i and not disabled)
		if hov:
			draw_rect(Rect2(rect.position - Vector2(4,4), rect.size + Vector2(8,8)),
				tx_c * Color(1,1,1,0.12))

		draw_rect(rect, bg_c)
		draw_rect(Rect2(rect.position + Vector2(2,2), Vector2(rect.size.x - 4, 5)),
			Color(1,1,1, 0.07))
		draw_rect(rect, tx_c * Color(1,1,1, 0.65 if hov else 0.40), false, 1.8)
		draw_rect(Rect2(rect.position, Vector2(5, rect.size.y)), tx_c * Color(1,1,1,0.85))

		var ty2 = rect.position.y + rect.size.y / 2.0 + 8.0
		draw_string(font, Vector2(rect.position.x + 14, ty2), icon,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 19, tx_c)
		draw_string(font, Vector2(rect.position.x + 38, ty2), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tx_c)

# ---- SETTINGS ----

func _draw_settings():
	var cx = screen_size.x / 2.0
	var font = ThemeDB.fallback_font

	var pw = 344.0
	var ph = screen_size.y * 0.56
	var px = cx - pw / 2.0
	var py = screen_size.y * 0.25

	draw_rect(Rect2(px, py, pw, ph), Color(0.06, 0.04, 0.14, 0.97))
	draw_rect(Rect2(px, py, pw, ph), Color(0.52, 0.20, 1.0, 0.65), false, 2.2)
	draw_rect(Rect2(px, py, pw, 5),  Color(0.52, 0.20, 1.0, 0.90))

	# "SETTINGS" — centered
	var s_title = "SETTINGS"
	var s_w = s_title.length() * 17.0
	draw_string(font, Vector2(cx - s_w/2, py + 52), s_title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 1, 1))

	draw_rect(Rect2(px + 20, py + 64, pw - 40, 2), Color(0.45, 0.20, 0.80, 0.45))

	# "DIFFICULTY" — centered
	var d_title = "DIFFICULTY"
	var d_w = d_title.length() * 14.0
	draw_string(font, Vector2(cx - d_w/2, py + 118), d_title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.72, 0.50, 1.0))

	# Diff buttons
	var dlabels = ["EASY", "MEDIUM", "HARD"]
	var dactive = [Color(0.08,0.48,0.08), Color(0.08,0.30,0.55), Color(0.50,0.06,0.06)]
	var dtextc  = [Color(0.30,1.00,0.30), Color(0.30,0.72,1.00), Color(1.00,0.32,0.32)]

	for i in 3:
		var r: Rect2 = diff_btns[i]
		var sel = (GameData.difficulty == i)
		var bg  = dactive[i] if sel else Color(0.10, 0.10, 0.20)
		var tc  = dtextc[i]  if sel else Color(0.38, 0.38, 0.52)

		draw_rect(r, bg)
		draw_rect(r, tc if sel else Color(0.28, 0.28, 0.42), false, 2.0 if sel else 1.2)
		if sel:
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), tc * Color(1,1,1,0.7))

		var lbl_w = dlabels[i].length() * 8.2
		draw_string(font, Vector2(r.position.x + r.size.x/2 - lbl_w/2, r.position.y + r.size.y/2 + 7),
			dlabels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tc)

	# Description — fixed y, well below buttons
	var desc_y = diff_btns[0].position.y + diff_btns[0].size.y + 26
	var descs = [
		"Slow  —  blocks fall gently",
		"Average  —  normal pace",
		"Fast  —  blocks fall quickly",
	]
	var dcols = [Color(0.30,1.00,0.30,0.85), Color(0.30,0.72,1.00,0.85), Color(1.00,0.32,0.32,0.85)]
	var dstr = descs[GameData.difficulty]
	var dstr_w = dstr.length() * 7.2
	draw_string(font, Vector2(cx - dstr_w/2, desc_y), dstr,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dcols[GameData.difficulty])

	# Back button
	draw_rect(back_rect_settings, Color(0.16, 0.09, 0.30))
	draw_rect(back_rect_settings, Color(0.55, 0.25, 1.0, 0.70), false, 1.8)
	var back_lx = back_rect_settings.position.x + back_rect_settings.size.x/2 - 38
	draw_string(font, Vector2(back_lx, back_rect_settings.position.y + 34),
		"◀  BACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.80, 0.60, 1.0))

# ---- HIGH SCORE ----

func _draw_highscore():
	var cx = screen_size.x / 2.0
	var font = ThemeDB.fallback_font

	# Wider panel: 390px so "◀ CURRENT" is fully inside
	var pw = 390.0
	var ph = screen_size.y * 0.60
	var px = cx - pw / 2.0
	var py = screen_size.y * 0.22

	draw_rect(Rect2(px, py, pw, ph), Color(0.06, 0.05, 0.13, 0.97))
	draw_rect(Rect2(px, py, pw, ph), Color(1.0, 0.75, 0.0, 0.60), false, 2.2)
	draw_rect(Rect2(px, py, pw, 5),  Color(1.0, 0.75, 0.0, 0.92))

	var hs_title = "HIGH SCORES"
	var hs_w = hs_title.length() * 16.0
	draw_string(font, Vector2(cx - hs_w/2, py + 52), hs_title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.88, 0.0))
	draw_rect(Rect2(px + 20, py + 64, pw - 40, 2), Color(1.0, 0.75, 0.0, 0.38))

	var dnames  = ["EASY", "MEDIUM", "HARD"]
	var dcolors = [Color(0.30,1.00,0.30), Color(0.30,0.72,1.00), Color(1.00,0.40,0.40)]
	var row_y = py + 108.0

	for i in 3:
		var is_cur = (GameData.difficulty == i)
		var row_rect = Rect2(px + 16, row_y - 22, pw - 32, 50)

		draw_rect(row_rect, Color(0.12, 0.10, 0.24) if is_cur else Color(0.08, 0.07, 0.16))
		if is_cur:
			draw_rect(Rect2(px + 16, row_y - 22, 5, 50), dcolors[i])
			draw_rect(row_rect, dcolors[i] * Color(1,1,1,0.28), false, 1.2)

		# Name
		draw_string(font, Vector2(px + 30, row_y + 10), dnames[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, dcolors[i])
		# Score
		draw_string(font, Vector2(px + 168, row_y + 10), str(GameData.high_scores[i]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1))
		# Current badge — right side, fully inside panel
		if is_cur:
			draw_string(font, Vector2(px + 270, row_y + 8), "◀ CURRENT",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, dcolors[i] * Color(1,1,1,0.82))

		row_y += 66.0

	# Back button
	draw_rect(back_rect_highscore, Color(0.18, 0.12, 0.05))
	draw_rect(back_rect_highscore, Color(1.0, 0.75, 0.0, 0.65), false, 1.8)
	var back_lx = back_rect_highscore.position.x + back_rect_highscore.size.x/2 - 38
	draw_string(font, Vector2(back_lx, back_rect_highscore.position.y + 34),
		"◀  BACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.85, 0.0))

# ---- INPUT ----

func _input(event):
	if event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)
	if event is InputEventMouseMotion:
		_update_hover(event.position)

func _update_hover(pos: Vector2):
	btn_hover = -1
	var btns = [btn_new_game, btn_continue, btn_high_score, btn_settings, btn_quit]
	for i in btns.size():
		if btns[i].has_point(pos):
			btn_hover = i
	queue_redraw()

func _handle_tap(pos: Vector2):
	match current_screen:
		"menu":      _handle_menu_tap(pos)
		"settings":  _handle_settings_tap(pos)
		"highscore": _handle_highscore_tap(pos)

func _handle_menu_tap(pos: Vector2):
	if btn_new_game.has_point(pos):
		GameData.clear_saved_game()
		get_tree().change_scene_to_file("res://Game.tscn")
	elif btn_continue.has_point(pos):
		if GameData.has_saved_game:
			get_tree().change_scene_to_file("res://Game.tscn")
	elif btn_high_score.has_point(pos):
		current_screen = "highscore"
		queue_redraw()
	elif btn_settings.has_point(pos):
		current_screen = "settings"
		queue_redraw()
	elif btn_quit.has_point(pos):
		get_tree().quit()

func _handle_settings_tap(pos: Vector2):
	for i in 3:
		if diff_btns[i].has_point(pos):
			GameData.difficulty = i
			queue_redraw()
			return
	if back_rect_settings.has_point(pos):
		current_screen = "menu"
		queue_redraw()

func _handle_highscore_tap(pos: Vector2):
	if back_rect_highscore.has_point(pos):
		current_screen = "menu"
		queue_redraw()
