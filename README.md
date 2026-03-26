# Tetris Mobile — Godot 4

A complete Tetris game for Android/iOS built with Godot 4.

## Setup

1. **Install Godot 4.3+** from https://godotengine.org/download
2. Open Godot → **Import** → select the `tetris/` folder → Open `project.godot`
3. Press **F5** to run in editor, or export for mobile

## Controls

### Mobile (Touch)
| Gesture | Action |
|---|---|
| Tap | Rotate piece |
| Drag left/right | Move piece |
| Swipe down | Soft drop |
| Swipe up | Rotate |
| Double tap | Hard drop |

### Keyboard
| Key | Action |
|---|---|
| ← → | Move |
| ↑ | Rotate |
| ↓ | Soft drop |
| Space | Hard drop |
| Esc | Pause |

## Export to Android

1. In Godot: **Project → Export → Add → Android**
2. Follow the Android export setup guide in Godot docs
3. Click **Export Project**

## Export to iOS

1. In Godot: **Project → Export → Add → iOS**
2. Requires macOS with Xcode installed
3. Click **Export Project**

## Features
- All 7 tetrominoes (I, O, T, S, Z, J, L)
- Ghost piece preview
- Next piece preview
- Scoring system (single/double/triple/tetris)
- Progressive leveling (speeds up every 10 lines)
- Wall kicks for rotation
- Portrait orientation locked
- Works on 480×854 and scales to any screen
