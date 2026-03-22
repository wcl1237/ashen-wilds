# Ashen Wilds

## Dimension: 2D

A pixel art survival adventure game with procedural terrain generation, character movement, and resource gathering.

## Input Actions

| Action | Keys |
|--------|------|
| move_up | W, Up Arrow |
| move_down | S, Down Arrow |
| move_left | A, Left Arrow |
| move_right | D, Right Arrow |
| attack | J |
| interact | E |
| dash | Shift |

## Scenes

### Main
- **File:** res://scenes/main.tscn
- **Root type:** Node2D
- **Children:** World, Player, UI

### World
- **File:** res://scenes/world.tscn
- **Root type:** Node2D
- **Children:** TileMap, Environment

### Player
- **File:** res://scenes/player.tscn
- **Root type:** CharacterBody2D
- **Children:** Sprite2D, CollisionShape2D, HitBox, HurtBox

### UI
- **File:** res://scenes/ui.tscn
- **Root type:** CanvasLayer
- **Children:** HealthBar, InventoryBar, StaminaBar

## Scripts

### GameManager
- **File:** res://scripts/game_manager.gd
- **Extends:** Node
- **Purpose:** Global game state, scene transitions, save/load
- **Signals emitted:** game_started, game_paused, game_resumed

### PlayerController
- **File:** res://scripts/player_controller.gd
- **Extends:** CharacterBody2D
- **Attaches to:** Player
- **Signals emitted:** attacked, damaged, died
- **Signals received:** HurtBox.area_entered -> _on_hurt_entered

### WorldGenerator
- **File:** res://scripts/world_generator.gd
- **Extends:** Node2D
- **Attaches to:** World
- **Purpose:** Procedural tilemap generation using noise
- **Signals emitted:** generation_complete

### PlayerStats
- **File:** res://scripts/player_stats.gd
- **Extends:** Node
- **Purpose:** Health, stamina, inventory management
- **Signals emitted:** health_changed, stamina_changed, died

## Signal Map

- Player:HurtBox.area_entered -> PlayerController._on_hurt_entered
- WorldGenerator:generation_complete -> GameManager._on_world_ready
- PlayerStats:health_changed -> UI._update_health_bar
- PlayerStats:stamina_changed -> UI._update_stamina_bar

## Asset Hints

- Player character sprite (32x32 pixel art, 4-frame walk animation)
- Tileset for terrain (16x16 tiles: grass, dirt, stone, water, sand)
- UI elements (health bar, stamina bar, inventory slots)
- Environmental objects (trees, rocks, bushes - 16x16 to 48x48)