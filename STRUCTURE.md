# Ashen Wilds

## Dimension: 2D

A pixel art survival adventure game with procedural terrain generation, day/night cycle, survival stats, resource gathering, and inventory system.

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
| inventory | I, Tab |

## Scenes

### Main
- **File:** res://scenes/main.tscn
- **Root type:** Node2D
- **Children:** SkyBackground, WorldEnvironment, DayNightCycle, World, Player, UI, InventoryUI

### World
- **File:** res://scenes/world.tscn
- **Root type:** Node2D
- **Children:** TileMap, ResourceSpawner

### Player
- **File:** res://scenes/player.tscn
- **Root type:** CharacterBody2D
- **Children:** CollisionShape2D, Sprite2D, Camera2D, HitBox, HurtBox, Stats, Interaction

### UI
- **File:** res://scenes/ui.tscn
- **Root type:** CanvasLayer
- **Children:** Control (HealthContainer, StaminaBar, HungerBar, FatigueBar, TimeLabel, DayLabel, PhaseLabel)

### InventoryUI
- **File:** res://scenes/inventory_ui.tscn
- **Root type:** Control
- **Children:** Background (TitleLabel, CloseButton, GridContainer)

### ResourceNode
- **File:** res://scenes/resource_node.tscn
- **Root type:** Area2D
- **Children:** CollisionShape2D, Sprite2D, InteractionArea

## Scripts

### GameManager
- **File:** res://scripts/game_manager.gd
- **Extends:** Node (Autoload)
- **Purpose:** Global game state, time system integration
- **Signals emitted:** game_started, game_paused, game_resumed

### DayNightCycle
- **File:** res://scripts/day_night_cycle.gd
- **Extends:** Node
- **Purpose:** Day/night time system, sky colors, ambient lighting
- **Signals emitted:** time_changed(hour, minute), phase_changed(phase)
- **Phases:** DAWN, DAY, DUSK, NIGHT

### PlayerController
- **File:** res://scripts/player_controller.gd
- **Extends:** CharacterBody2D
- **Attaches to:** Player
- **Signals emitted:** attacked, damaged, died
- **Features:** 8-directional movement, dash with cooldown, speed modifier from stats

### PlayerStats
- **File:** res://scripts/player_stats.gd
- **Extends:** Node
- **Purpose:** Health, stamina, hunger, fatigue, inventory management
- **Signals emitted:** health_changed, stamina_changed, hunger_changed, fatigue_changed, died
- **Features:** Stat decay over time, speed penalties, item management

### PlayerInteraction
- **File:** res://scripts/player_interaction.gd
- **Extends:** Node
- **Purpose:** Handle player interactions with world objects
- **Features:** Detect nearby interactables, harvest resources

### WorldGenerator
- **File:** res://scripts/world_generator.gd
- **Extends:** Node2D
- **Attaches to:** World
- **Purpose:** Procedural tilemap generation using noise
- **Signals emitted:** generation_complete

### ResourceSpawner
- **File:** res://scripts/resource_spawner.gd
- **Extends:** Node
- **Purpose:** Spawn resource nodes on terrain
- **Features:** Tree, stone, berry spawning based on terrain type

### ResourceNode
- **File:** res://scripts/resource_node.gd
- **Extends:** Area2D
- **Purpose:** Harvestable resource objects
- **Signals emitted:** harvested, depleted
- **Types:** TREE, STONE, BERRY, HERB, IRON

### UIController
- **File:** res://scripts/ui_controller.gd
- **Extends:** CanvasLayer
- **Attaches to:** UI
- **Purpose:** HUD display and updates
- **Features:** Health hearts, stamina bar, hunger/fatigue bars, time display

### InventoryUI
- **File:** res://scripts/inventory_ui.gd
- **Extends:** Control
- **Attaches to:** InventoryUI
- **Purpose:** Inventory panel display and interaction
- **Features:** Grid slots, item icons, usage system

## Signal Map

- DayNightCycle:time_changed -> UIController._on_time_changed
- DayNightCycle:phase_changed -> UIController._on_phase_changed
- PlayerStats:health_changed -> UIController._on_health_changed
- PlayerStats:stamina_changed -> UIController._on_stamina_changed
- PlayerStats:hunger_changed -> UIController._on_hunger_changed
- PlayerStats:fatigue_changed -> UIController._on_fatigue_changed
- WorldGenerator:generation_complete -> ResourceSpawner.spawn_resources

## Asset Hints

- Player character sprite (32x32 pixel art, 4-frame walk animation)
- Tileset for terrain (16x16 tiles: grass, dirt, stone, water, sand)
- UI elements (health hearts, stamina bar, inventory slots)
- Environmental objects (trees, rocks, bushes - 16x16 to 48x48)
- Item icons (32x32: wood, stone, berry, herb, iron)

## Game Systems

### Day/Night Cycle
- 10 real minutes = 1 game day
- 4 phases: Dawn (5-7), Day (7-17), Dusk (17-19), Night (19-5)
- Sky and ambient light colors change per phase

### Survival Stats
- Health: Damage when hunger reaches 0
- Hunger: Decreases over time, restored by eating
- Fatigue: Increases over time (faster at night), affects speed
- Stamina: Used for dash, regenerates over time

### Gathering
- Press E near resources to harvest
- Multiple hits required per resource
- Resources respawn after time
- Items added to inventory

### Inventory
- 20 slots for items
- Press I or Tab to toggle
- Click items to use (berry = food, herb = heal)