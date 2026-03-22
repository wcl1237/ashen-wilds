# Ashen Wilds - Development Plan

## Week 1: Foundation

### 1. Project Setup & Basic TileMap
- **Status:** in_progress
- **Targets:** project.godot, scenes/world.tscn, scripts/world_generator.gd
- **Goal:** Create a working Godot project with procedurally generated terrain
- **Requirements:**
  - Initialize Godot 4 project with pixel-perfect rendering
  - Implement TileMap-based terrain generation
  - Use FastNoiseLite for procedural terrain (grass, dirt, water)
  - Camera follows player position
- **Verify:**
  - Game runs without errors
  - Terrain generates on startup
  - Different tile types visible (at least 3 terrain types)
  - Camera positioned correctly

### 2. Player Character & Movement
- **Status:** pending
- **Targets:** scenes/player.tscn, scripts/player_controller.gd, scripts/player_stats.gd
- **Goal:** Implement responsive player movement with dash mechanic
- **Requirements:**
  - CharacterBody2D with pixel-art sprite
  - 8-directional movement (WASD/Arrow keys)
  - Sprint/dash ability with cooldown
  - Collision with terrain
  - Basic animations (idle, walk, dash)
- **Verify:**
  - Player moves smoothly in all directions
  - Dash works with visible cooldown
  - Player collides with terrain correctly
  - Animations play correctly

### 3. UI System
- **Status:** pending
- **Targets:** scenes/ui.tscn, scripts/ui_controller.gd
- **Goal:** Implement basic HUD for health and stamina
- **Requirements:**
  - CanvasLayer-based UI
  - Health bar (hearts or bar style)
  - Stamina bar for dash cooldown
  - Pixel-art style matching game aesthetic
- **Verify:**
  - UI renders correctly on screen
  - Health/stamina bars update in real-time
  - UI scales correctly with window

### 4. Pixel Art Assets
- **Status:** pending
- **Targets:** assets/img/
- **Goal:** Generate or create placeholder pixel art assets
- **Requirements:**
  - Player sprite (32x32, 4-direction walk animation)
  - Basic tileset (16x16: grass, dirt, stone, water)
  - UI elements (hearts, bars, frames)
- **Verify:**
  - All sprites import correctly
  - No visual artifacts
  - Consistent pixel-perfect rendering

### 5. Integration & Polish
- **Status:** pending
- **Targets:** scenes/main.tscn, scripts/game_manager.gd
- **Goal:** Combine all systems into playable demo
- **Requirements:**
  - Main scene loads all components
  - GameManager handles state transitions
  - Smooth gameplay loop
  - Basic game feel (juice/polish)
- **Verify:**
  - Complete gameplay loop works
  - No runtime errors
  - Performance is acceptable (60fps)
  - Camera and movement feel good