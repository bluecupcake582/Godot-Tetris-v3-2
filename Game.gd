extends Node2D

const COLS = 10
const ROWS = 20
const CELL_SIZE = 36

var board = []
var next_piece = null
var score = 0
var level = 1
var lines_cleared = 0
var game_over = false
var paused = false

var fall_timer = 0.0
var fall_interval = 0.8
var base_interval = 0.8

# Touch
var touch_start = Vector2.ZERO
var touch_start_time = 0.0
var swipe_threshold = 40.0
var tap_threshold = 15.0
var tap_time_limit = 0.3
var last_drag_x = 0.0
var drag_col_accumulator = 0.0
var soft_drop_active = false

var board_offset = Vector2.ZERO

const COLORS = {
	0: Color(0,0,0,0),
	1: Color(0.0,  0.90, 0.90),
	2: Color(0.90, 0.80, 0.00),
	3: Color(0.60, 0.00, 0.90),
	4: Color(0.00, 0.60, 0.90),
	5: Color(0.90, 0.22, 0.22),
	6: Color(0.15, 0.42, 0.95),
	7: Color(0.90, 0.50, 0.00),
}

const PIECES = {
	1: [Vector2(0,1), Vector2(1,1), Vector2(2,1), Vector2(3,1)],
	2: [Vector2(0,0), Vector2(1,0), Vector2(0,1), Vector2(1,1)],
	3: [Vector2(1,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
	4: [Vector2(1,0), Vector2(2,0), Vector2(0,1), Vector2(1,1)],
	5: [Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(2,1)],
	6: [Vector2(0,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
	7: [Vector2(2,0), Vector2(0,1), Vector2(1,1), Vector2(2,1)],
}

var piece_type = 0
var piece_pos  = Vector2.ZERO
var piece_cells = []

# Pause overlay button rects
var btn_resume: Rect2
var btn_new:    Rect2
var btn_menu:   Rect2

# Side panel geometry
var panel_x: float
var board_w: float
var board_h: float

func _ready():
	var ss = get_viewport().get_visible_rect().size
	board_w = COLS * CELL_SIZE
	board_h = ROWS * CELL_SIZE
	board_offset = Vector2(
		(ss.x - board_w) / 2.0,
		(ss.y - board_h) / 2.0 + 28
	)
	panel_x = board_offset.x + board_w + 10

	base_interval  = GameData.get_base_interval()
	fall_interval  = base_interval

	if GameData.has_saved_game:
		_load_saved_game()
	else:
		init_board()
		spawn_piece()

	queue_redraw()

func _load_saved_game():
	board = []
	for row in GameData.saved_board:
		board.append(row.duplicate())
	score         = GameData.saved_score
	level         = GameData.saved_level
	lines_cleared = GameData.saved_lines
	piece_type    = GameData.saved_piece_type
	piece_pos     = GameData.saved_piece_pos
	piece_cells   = GameData.saved_piece_cells.duplicate()
	next_piece    = GameData.saved_next_piece

func init_board():
	board = []
	for _r in ROWS:
		var row = []
		for _c in COLS:
			row.append(0)
		board.append(row)

func spawn_piece():
	piece_type  = next_piece if next_piece != null else randi() % 7 + 1
	next_piece  = randi() % 7 + 1
	piece_cells = PIECES[piece_type].duplicate()
	piece_pos   = Vector2(3, 0)
	if not can_place(piece_cells, piece_pos):
		game_over = true
		GameData.update_high_score(score)
		GameData.clear_saved_game()
		queue_redraw()

func rotate_cells(cells):
	var rot = []
	for c in cells:
		rot.append(Vector2(-c.y, c.x))
	var mx = 999; var my = 999
	for c in rot:
		mx = min(mx, c.x); my = min(my, c.y)
	var out = []
	for c in rot:
		out.append(Vector2(c.x - mx, c.y - my))
	return out

func can_place(cells, pos):
	for c in cells:
		var nx = int(pos.x + c.x)
		var ny = int(pos.y + c.y)
		if nx < 0 or nx >= COLS or ny >= ROWS: return false
		if ny >= 0 and board[ny][nx] != 0:    return false
	return true

func lock_piece():
	for c in piece_cells:
		var nx = int(piece_pos.x + c.x)
		var ny = int(piece_pos.y + c.y)
		if ny >= 0: board[ny][nx] = piece_type
	clear_lines()
	spawn_piece()

func clear_lines():
	var cleared = 0
	var nb = []
	for r in ROWS:
		var full = true
		for c in COLS:
			if board[r][c] == 0: full = false; break
		if not full: nb.append(board[r])
		else: cleared += 1
	while nb.size() < ROWS:
		var row = []; for _c in COLS: row.append(0)
		nb.insert(0, row)
	board = nb
	if cleared > 0:
		lines_cleared += cleared
		var pts = [0, 100, 300, 500, 800]
		score += pts[min(cleared, 4)] * level
		level = int(lines_cleared / 10) + 1
		fall_interval = max(base_interval * 0.12, base_interval - (level-1) * (base_interval * 0.08))

func get_ghost_pos():
	var g = piece_pos
	while can_place(piece_cells, g + Vector2(0,1)):
		g.y += 1
	return g

func _process(delta):
	if game_over or paused: return
	fall_timer += delta
	var eff = 0.04 if soft_drop_active else fall_interval
	if fall_timer >= eff:
		fall_timer = 0.0
		if can_place(piece_cells, piece_pos + Vector2(0,1)):
			piece_pos.y += 1
		else:
			lock_piece()
		queue_redraw()

# ---- DRAW ----

func _draw():
	var ss = get_viewport().get_visible_rect().size
	var font = ThemeDB.fallback_font

	# Background
	draw_rect(Rect2(0, 0, ss.x, ss.y), Color(0.05, 0.05, 0.09))

	# Very subtle full-screen grid
	for ci in COLS + 20:
		var lx = ci * CELL_SIZE
		draw_line(Vector2(lx, 0), Vector2(lx, ss.y), Color(0.09, 0.09, 0.15, 0.28), 1.0)
	for ri in ROWS + 20:
		var ly = ri * CELL_SIZE
		draw_line(Vector2(0, ly), Vector2(ss.x, ly), Color(0.09, 0.09, 0.15, 0.28), 1.0)

	_draw_board(font)
	_draw_side_panel(font, ss)

	if game_over:  _draw_game_over(font)
	if paused and not game_over: _draw_pause(font)

func _draw_board(font):
	# Board shadow
	draw_rect(Rect2(board_offset.x + 4, board_offset.y + 4, board_w, board_h),
		Color(0,0,0,0.45))

	# Board bg
	draw_rect(Rect2(board_offset.x, board_offset.y, board_w, board_h),
		Color(0.07, 0.07, 0.12))

	# Board inner grid lines
	for ci in COLS + 1:
		var lx = board_offset.x + ci * CELL_SIZE
		draw_line(Vector2(lx, board_offset.y), Vector2(lx, board_offset.y + board_h),
			Color(0.14, 0.14, 0.22, 0.55), 1.0)
	for ri in ROWS + 1:
		var ly = board_offset.y + ri * CELL_SIZE
		draw_line(Vector2(board_offset.x, ly), Vector2(board_offset.x + board_w, ly),
			Color(0.14, 0.14, 0.22, 0.55), 1.0)

	# Board border — double line for depth
	draw_rect(Rect2(board_offset.x - 3, board_offset.y - 3, board_w + 6, board_h + 6),
		Color(0.18, 0.12, 0.35, 0.70), false, 3.0)
	draw_rect(Rect2(board_offset.x - 1, board_offset.y - 1, board_w + 2, board_h + 2),
		Color(0.45, 0.28, 0.90, 0.60), false, 1.5)

	# Placed cells
	for r in ROWS:
		for c in COLS:
			if board[r][c] != 0:
				_draw_cell(c, r, COLORS[board[r][c]])

	# Ghost
	if not game_over and not paused:
		var gp = get_ghost_pos()
		for c in piece_cells:
			var gx = int(gp.x + c.x)
			var gy = int(gp.y + c.y)
			if gy >= 0 and gy < ROWS:
				var rx = board_offset.x + gx * CELL_SIZE + 1
				var ry = board_offset.y + gy * CELL_SIZE + 1
				var gc = COLORS[piece_type]
				draw_rect(Rect2(rx, ry, CELL_SIZE - 2, CELL_SIZE - 2), gc * Color(1,1,1,0.12))
				draw_rect(Rect2(rx, ry, CELL_SIZE - 2, CELL_SIZE - 2), gc * Color(1,1,1,0.40), false, 1.5)

	# Active piece
	if not game_over:
		for c in piece_cells:
			var px = int(piece_pos.x + c.x)
			var py2 = int(piece_pos.y + c.y)
			if py2 >= 0:
				_draw_cell(px, py2, COLORS[piece_type])

	# Pause button — top-right corner of board
	var pr = Rect2(board_offset.x + board_w - 38, board_offset.y - 30, 38, 26)
	draw_rect(pr, Color(0.12, 0.08, 0.26, 0.90))
	draw_rect(pr, Color(0.50, 0.28, 0.90, 0.65), false, 1.2)
	draw_string(ThemeDB.fallback_font, Vector2(pr.position.x + 9, pr.position.y + 18),
		"II", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.72, 0.52, 1.0))

func _draw_cell(col: int, row: int, color: Color):
	var rx = board_offset.x + col * CELL_SIZE
	var ry = board_offset.y + row * CELL_SIZE
	# Fill
	draw_rect(Rect2(rx + 1, ry + 1, CELL_SIZE - 2, CELL_SIZE - 2), color)
	# Top-left bevel highlight
	draw_rect(Rect2(rx + 1, ry + 1, CELL_SIZE - 2, 4), color.lightened(0.50))
	draw_rect(Rect2(rx + 1, ry + 1, 4, CELL_SIZE - 2), color.lightened(0.38))
	# Bottom-right shadow
	draw_rect(Rect2(rx + 1, ry + CELL_SIZE - 4, CELL_SIZE - 2, 3), color.darkened(0.42))
	draw_rect(Rect2(rx + CELL_SIZE - 4, ry + 1, 3, CELL_SIZE - 2), color.darkened(0.32))
	# Inner gloss dot
	draw_rect(Rect2(rx + 5, ry + 5, 6, 4), color.lightened(0.65) * Color(1,1,1,0.6))

func _draw_side_panel(font, ss: Vector2):
	var px = panel_x
	var pw = ss.x - px - 8
	var py = board_offset.y

	# Panel background
	draw_rect(Rect2(px - 4, py - 4, pw + 8, board_h + 8), Color(0.07, 0.06, 0.13, 0.85))
	draw_rect(Rect2(px - 4, py - 4, pw + 8, board_h + 8), Color(0.30, 0.18, 0.55, 0.40), false, 1.2)

	# --- SCORE ---
	_panel_section(font, px, py + 14, pw, "SCORE", str(score), Color(0.70, 0.70, 0.95), Color(1,1,1), 13, 21)

	# --- LEVEL ---
	_panel_section(font, px, py + 74, pw, "LEVEL", str(level), Color(0.70, 0.70, 0.95), Color(1,1,1), 13, 21)

	# --- LINES ---
	_panel_section(font, px, py + 134, pw, "LINES", str(lines_cleared), Color(0.70, 0.70, 0.95), Color(1,1,1), 13, 21)

	# --- DIFFICULTY BADGE ---
	var diff_names  = ["EASY", "MED", "HARD"]
	var diff_colors = [Color(0.22,0.90,0.22), Color(0.28,0.68,1.00), Color(1.00,0.32,0.32)]
	var dc = diff_colors[GameData.difficulty]
	var dn = diff_names[GameData.difficulty]
	var badge = Rect2(px, py + 182, pw - 4, 22)
	draw_rect(badge, dc * Color(1,1,1,0.18))
	draw_rect(badge, dc * Color(1,1,1,0.55), false, 1.2)
	draw_rect(Rect2(px, py + 182, 3, 22), dc)
	draw_string(font, Vector2(px + 8, py + 198), dn,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, dc)

	# --- NEXT PIECE ---
	draw_string(font, Vector2(px, py + 224), "NEXT",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.60, 0.60, 0.82))
	if next_piece != null:
		var pc = PIECES[next_piece]
		var ps = 13
		var ox = px + 2
		var oy = py + 232
		for c in pc:
			var col = COLORS[next_piece]
			var rx = ox + c.x * (ps + 1)
			var ry = oy + c.y * (ps + 1)
			draw_rect(Rect2(rx, ry, ps, ps), col)
			draw_rect(Rect2(rx, ry, ps, 2), col.lightened(0.45))
			draw_rect(Rect2(rx, ry, 2, ps), col.lightened(0.32))

	# --- BEST ---
	draw_string(font, Vector2(px, py + 308), "BEST",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.60, 0.60, 0.82))
	draw_string(font, Vector2(px, py + 328), str(GameData.high_scores[GameData.difficulty]),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.85, 0.0))

	# Divider
	draw_rect(Rect2(px, py + 340, pw - 4, 1), Color(0.30, 0.20, 0.55, 0.45))

	# --- CONTROLS HINT ---
	var hy = py + board_h - 82
	var hc = Color(0.32, 0.32, 0.48)
	draw_string(font, Vector2(px, hy),      "← →  move",   HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hc)
	draw_string(font, Vector2(px, hy + 16), "↑     rotate", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hc)
	draw_string(font, Vector2(px, hy + 32), "↓     soft drop", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hc)
	draw_string(font, Vector2(px, hy + 48), "2×tap hard drop", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hc)

func _panel_section(font, px, py, pw, label, value, lc, vc, lsz, vsz):
	draw_string(font, Vector2(px, py), label, HORIZONTAL_ALIGNMENT_LEFT, -1, lsz, lc)
	draw_rect(Rect2(px, py + 3, pw - 4, 1), Color(0.25, 0.18, 0.45, 0.35))
	draw_string(font, Vector2(px, py + 22), value, HORIZONTAL_ALIGNMENT_LEFT, -1, vsz, vc)

func _draw_game_over(font):
	draw_rect(Rect2(board_offset.x, board_offset.y, board_w, board_h), Color(0,0,0,0.84))

	var cx = board_offset.x + board_w / 2.0
	var my = board_offset.y + board_h / 2.0

	# "GAME OVER"
	draw_string(font, Vector2(cx - 82, my - 52), "GAME OVER",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.22, 0.22))

	# Score display
	draw_string(font, Vector2(cx - 55, my - 8), "Score: " + str(score),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1,1,1))

	# Best score
	var best = GameData.high_scores[GameData.difficulty]
	draw_string(font, Vector2(cx - 45, my + 20), "Best: " + str(best),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.85, 0.0))

	var bw = board_w - 28
	var bx = board_offset.x + 14

	# Play Again
	var pa = Rect2(bx, my + 54, bw, 50)
	draw_rect(pa, Color(0.10, 0.42, 0.10))
	draw_rect(pa, Color(0.28, 1.0, 0.28, 0.70), false, 1.8)
	draw_rect(Rect2(pa.position + Vector2(2,2), Vector2(pa.size.x - 4, 5)), Color(1,1,1,0.06))
	draw_string(font, Vector2(bx + bw/2 - 62, my + 88), "▶  PLAY AGAIN",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.35, 1.0, 0.35))

	# Main Menu
	var mm = Rect2(bx, my + 114, bw, 50)
	draw_rect(mm, Color(0.18, 0.10, 0.34))
	draw_rect(mm, Color(0.58, 0.28, 1.0, 0.70), false, 1.8)
	draw_rect(Rect2(mm.position + Vector2(2,2), Vector2(mm.size.x - 4, 5)), Color(1,1,1,0.06))
	draw_string(font, Vector2(bx + bw/2 - 58, my + 148), "⌂  MAIN MENU",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.75, 0.48, 1.0))

func _draw_pause(font):
	draw_rect(Rect2(board_offset.x, board_offset.y, board_w, board_h), Color(0,0,0,0.82))

	var cx = board_offset.x + board_w / 2.0
	var my = board_offset.y + board_h / 2.0

	draw_string(font, Vector2(cx - 58, my - 58), "PAUSED",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.70, 0.48, 1.0))

	var bw = board_w - 32
	var bx = board_offset.x + 16

	btn_resume = Rect2(bx, my - 12, bw, 50)
	btn_new    = Rect2(bx, my + 50, bw, 50)
	btn_menu   = Rect2(bx, my + 112, bw, 50)

	_pause_btn(btn_resume, "▶  RESUME",    Color(0.10,0.40,0.10), Color(0.28,1.0,0.28))
	_pause_btn(btn_new,    "↺  NEW GAME",  Color(0.08,0.28,0.52), Color(0.28,0.68,1.00))
	_pause_btn(btn_menu,   "⌂  MAIN MENU", Color(0.18,0.10,0.34), Color(0.60,0.30,1.00))

func _pause_btn(r: Rect2, label: String, bg: Color, tc: Color):
	draw_rect(r, bg)
	draw_rect(Rect2(r.position + Vector2(2,2), Vector2(r.size.x - 4, 5)), Color(1,1,1,0.06))
	draw_rect(r, tc * Color(1,1,1,0.65), false, 1.8)
	draw_rect(Rect2(r.position, Vector2(5, r.size.y)), tc * Color(1,1,1,0.80))
	var font = ThemeDB.fallback_font
	draw_string(font, Vector2(r.position.x + r.size.x/2 - label.length()*5.5, r.position.y + 34),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, tc)

# ---- INPUT ----

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT:   move_horizontal(-1)
			KEY_RIGHT:  move_horizontal(1)
			KEY_UP:     rotate_piece()
			KEY_DOWN:   soft_drop_active = true
			KEY_SPACE:  hard_drop()
			KEY_ESCAPE:
				if not game_over: _toggle_pause()
	if event is InputEventKey and not event.pressed:
		if event.keycode == KEY_DOWN: soft_drop_active = false

	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start      = event.position
			touch_start_time = Time.get_ticks_msec() / 1000.0
			last_drag_x      = event.position.x
			drag_col_accumulator = 0.0
		else:
			soft_drop_active = false
			var dx = event.position.x - touch_start.x
			var dy = event.position.y - touch_start.y
			var duration = Time.get_ticks_msec() / 1000.0 - touch_start_time
			var dist = Vector2(dx, dy).length()

			if game_over:
				var bw = board_w - 28
				var bx = board_offset.x + 14
				var my = board_offset.y + board_h / 2.0
				if Rect2(bx, my + 54,  bw, 50).has_point(event.position): restart()
				elif Rect2(bx, my + 114, bw, 50).has_point(event.position): go_to_menu()
				return

			if paused:
				if btn_resume.has_point(event.position):
					_toggle_pause()
				elif btn_new.has_point(event.position):
					paused = false
					restart()
				elif btn_menu.has_point(event.position):
					go_to_menu()
				return

			# Pause button hit test
			var pr = Rect2(board_offset.x + board_w - 38, board_offset.y - 30, 38, 26)
			if pr.has_point(event.position):
				_toggle_pause()
				return

			if dist < tap_threshold and duration < tap_time_limit:
				rotate_piece()
			elif abs(dy) > swipe_threshold and dy < 0 and abs(dy) > abs(dx):
				rotate_piece()

	if event is InputEventScreenDrag:
		if game_over or paused: return
		var dx = event.position.x - last_drag_x
		drag_col_accumulator += dx
		var col_move = int(drag_col_accumulator / CELL_SIZE)
		if col_move != 0:
			move_horizontal(col_move)
			drag_col_accumulator -= col_move * CELL_SIZE
		last_drag_x = event.position.x
		if event.position.y - touch_start.y > swipe_threshold:
			soft_drop_active = true
		queue_redraw()

func _toggle_pause():
	paused = !paused
	if paused:
		GameData.save_game(board, score, level, lines_cleared,
			piece_type, piece_pos, piece_cells, next_piece)
	queue_redraw()

func move_horizontal(dir):
	if game_over or paused: return
	var np = piece_pos + Vector2(dir, 0)
	if can_place(piece_cells, np):
		piece_pos = np
		queue_redraw()

func rotate_piece():
	if game_over or paused or piece_type == 2: return
	var rot = rotate_cells(piece_cells)
	for kick in [Vector2(0,0), Vector2(-1,0), Vector2(1,0), Vector2(-2,0), Vector2(2,0)]:
		if can_place(rot, piece_pos + kick):
			piece_cells = rot
			piece_pos  += kick
			queue_redraw()
			return

func hard_drop():
	if game_over or paused: return
	piece_pos = get_ghost_pos()
	lock_piece()
	queue_redraw()

func restart():
	score = 0; level = 1; lines_cleared = 0
	game_over = false; paused = false
	fall_interval = base_interval; fall_timer = 0.0
	soft_drop_active = false; next_piece = null
	GameData.clear_saved_game()
	init_board(); spawn_piece()
	queue_redraw()

func go_to_menu():
	if not game_over:
		GameData.save_game(board, score, level, lines_cleared,
			piece_type, piece_pos, piece_cells, next_piece)
	get_tree().change_scene_to_file("res://MainMenu.tscn")
