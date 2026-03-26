extends Node

# Difficulty: 0=Easy, 1=Medium, 2=Hard
var difficulty: int = 1

# Fall intervals per difficulty
const FALL_INTERVALS = {
	0: 1.2,   # Easy   - slow
	1: 0.7,   # Medium - average
	2: 0.3,   # Hard   - fast
}

const DIFFICULTY_NAMES = ["Easy", "Medium", "Hard"]

# Save state for Continue
var has_saved_game: bool = false
var saved_board = []
var saved_score: int = 0
var saved_level: int = 1
var saved_lines: int = 0
var saved_piece_type: int = 0
var saved_piece_pos: Vector2 = Vector2.ZERO
var saved_piece_cells: Array = []
var saved_next_piece = null

# High score per difficulty
var high_scores = {0: 0, 1: 0, 2: 0}

func get_base_interval() -> float:
	return FALL_INTERVALS[difficulty]

func save_game(board, score, level, lines, piece_type, piece_pos, piece_cells, next_piece):
	has_saved_game = true
	saved_board = []
	for row in board:
		saved_board.append(row.duplicate())
	saved_score = score
	saved_level = level
	saved_lines = lines
	saved_piece_type = piece_type
	saved_piece_pos = piece_pos
	saved_piece_cells = piece_cells.duplicate()
	saved_next_piece = next_piece

func update_high_score(score: int):
	if score > high_scores[difficulty]:
		high_scores[difficulty] = score

func clear_saved_game():
	has_saved_game = false
	saved_board = []
