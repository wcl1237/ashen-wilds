# Ashen Wilds - Development Plan

## Week 1: Foundation ✅

### 1. Project Setup & Basic TileMap ✅
- **Status:** done
- **Targets:** project.godot, scenes/world.tscn, scripts/world_generator.gd
- **Goal:** Create a working Godot project with procedurally generated terrain

### 2. Player Character & Movement ✅
- **Status:** done
- **Targets:** scenes/player.tscn, scripts/player_controller.gd, scripts/player_stats.gd
- **Goal:** Implement responsive player movement with dash mechanic

### 3. UI System ✅
- **Status:** done
- **Targets:** scenes/ui.tscn, scripts/ui_controller.gd
- **Goal:** Implement basic HUD for health and stamina

### 4. Pixel Art Assets ✅
- **Status:** done
- **Targets:** assets/img/
- **Goal:** Generate or create placeholder pixel art assets

### 5. Integration & Polish ✅
- **Status:** done
- **Targets:** scenes/main.tscn, scripts/game_manager.gd
- **Goal:** Combine all systems into playable demo

---

## Week 2: Survival Core ✅

### 1. Day/Night Cycle System ✅
- **Status:** done
- **Targets:** scripts/day_night_cycle.gd, scenes/day_night_cycle.tscn
- **Features:**
  - ✅ Game time system (accelerated time flow)
  - ✅ Phase transitions (Dawn → Day → Dusk → Night)
  - ✅ Sky color gradient
  - ✅ Ambient light changes
  - ✅ Time display UI

### 2. Survival Stats System ✅
- **Status:** done
- **Targets:** scripts/player_stats.gd (expanded)
- **Features:**
  - ✅ HP (Health)
  - ✅ Hunger (decreases over time, causes damage when empty)
  - ✅ Fatigue (increases over time, faster at night)
  - ✅ Stats affect gameplay (speed penalty, regen penalty)
  - ✅ Visual feedback on UI

### 3. Gathering System ✅
- **Status:** done
- **Targets:** scripts/resource_node.gd, scripts/resource_spawner.gd, scripts/player_interaction.gd
- **Features:**
  - ✅ Resource nodes (Tree, Stone, Berry, Herb, Iron)
  - ✅ Procedural resource placement
  - ✅ Interaction system (press E to harvest)
  - ✅ Multiple hits required
  - ✅ Resource respawn system
  - ✅ Visual feedback on harvest

### 4. Inventory UI ✅
- **Status:** done
- **Targets:** scripts/inventory_ui.gd, scenes/inventory_ui.tscn, scenes/inventory_slot.tscn
- **Features:**
  - ✅ Inventory panel
  - ✅ Item icons (placeholder pixel art)
  - ✅ Item count display
  - ✅ Open/close with I or Tab
  - ✅ Item usage (berry = food, herb = heal)

---

## Week 3: Followers & Combat

### W3-1. Follower System
- **Status:** in_progress
- **Targets:** scenes/follower.tscn, scripts/follower_ai.gd, scripts/build_follower.gd
- **Goal:** Implement 1-3 follower companions that follow the player, show speech bubbles, and display status
- **Requirements:**
  - Follower CharacterBody2D with pixel art appearance (distinct from player)
  - Follow-the-leader pathfinding (move toward player if too far, idle when close)
  - Speech bubble node (Label in CanvasLayer) with auto-hide timer
  - Follower stats display (small HP bar above head)
  - Spawn 2 followers in main.tscn near player start
  - Followers have unique names (Ember, Ash)
- **Verify:** Screenshot shows player with 2 followers trailing behind, speech bubbles visible

### W3-2. Combat System
- **Status:** pending
- **Targets:** scripts/combat_manager.gd, scripts/hitbox.gd, scripts/hurtbox.gd
- **Goal:** Player attack with J key, hitbox detection, damage numbers, particle hit effect
- **Requirements:**
  - Attack animation (sprite flash/color change since no spritesheet animation)
  - Hitbox Area2D extends forward in facing direction when attacking
  - Hurtbox on enemies detects hits
  - Damage number popup (floating label)
  - Hit particle effect (CPUParticles2D burst of sparks)
  - Attack cooldown 0.5s
  - Followers also attack nearby enemies automatically
- **Verify:** Screenshot shows hit particles and damage number when player attacks enemy

### W3-3. Slime Enemy
- **Status:** pending
- **Targets:** scenes/slime.tscn, scripts/slime_ai.gd, scenes/build_enemies.gd
- **Goal:** Slime enemy with patrol/chase/attack AI states
- **Requirements:**
  - Slime CharacterBody2D with pixel art green blob sprite (32x32)
  - States: IDLE (bob animation), PATROL (wander randomly), CHASE (move toward player if in range 150px), ATTACK (deal damage when touching)
  - HP: 30, damage: 5 per hit
  - Death: dissolve particles, remove from scene
  - Spawn 5 slimes across the world map
  - HurtBox to receive player attacks
- **Verify:** Screenshot shows slimes on map, one chasing player

### W3-4. Wolf Enemy + Territory
- **Status:** pending
- **Targets:** scenes/wolf.tscn, scripts/wolf_ai.gd, scripts/territory_marker.gd
- **Goal:** Wolf enemy with territory AI, howl behavior, and visual territory marker
- **Requirements:**
  - Wolf CharacterBody2D with pixel art gray wolf sprite (48x48)
  - States: PATROL (within territory radius 200px), ALERT (howl animation), CHASE (fast pursuit), ATTACK
  - Territory marker: semi-transparent red circle on ground showing patrol radius
  - HP: 60, damage: 12 per hit, faster than slime
  - Spawn 3 wolves with distinct territory zones
  - Returns to territory center if player escapes range
- **Verify:** Screenshot shows wolf with red territory circle, wolf in chase state

### W3-5. Integration & Polish
- **Status:** pending
- **Targets:** scenes/main.tscn, scripts/game_manager.gd
- **Goal:** Wire all Week 3 systems into main scene, verify no errors
- **Requirements:**
  - Add followers, enemies to main.tscn
  - Enemy HP bars visible above them
  - Kill count tracked in GameManager
  - Followers react to nearby combat (move toward enemies)
  - Godot headless --quit reports 0 errors
- **Verify:** Full game screenshot showing player + followers + enemies all active simultaneously