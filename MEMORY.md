# MEMORY.md — Ashen Wilds Development Notes

## W3-5 Integration & Polish (Mar 22 2026)

### Parse error fixes
- `var x := dict[key]` → use `var x: Type = dict[key]` (Variant inference)
- `var x := some_method()` where return type is unknown → use `var x = some_method()`
- `Environment.AMBIENT_COLOR` → correct is `Environment.AMBIENT_SOURCE_COLOR`

### Player must add_to_group("player") in _ready()
- `follower_ai.gd` and `slime_ai.gd` both search `get_nodes_in_group("player")` to find the player.
- `player_controller.gd` was NOT adding itself to the "player" group — added `add_to_group("player")` to fix.
- Without this, followers never found the player and enemies never chased.

### GameManager kill_count integration
- Added `kill_count: int` and `increment_kills()` to `game_manager.gd`.
- Added `setup_kill_label(parent: CanvasLayer)` to dynamically create a HUD label.
- `combat_system.on_enemy_died()` calls `GameManager.increment_kills()` via root children search (autoload-safe pattern).
- Label appears at position (10, 70) on the UI CanvasLayer — orange colored for visibility.

### build_main.gd wires kill label
- Added `GameManager.setup_kill_label(get_node_or_null("UI"))` in `_register_systems()`.
- Works because UI is a CanvasLayer sibling of Main.

### main.tscn entity counts (all pre-populated)
- Player (1), Ember + Ash followers (2), 5 Slimes, 3 Wolves — all present before integration task.
- Total enemies in "enemy" group: 8 (5 slimes + 3 wolves, all correct).

### Frame00000049.png = hero shot
- 1.5x zoom on player shows: player center, both followers (blue Ash + orange Ember) nearby, 2 slimes visible, full HUD with Kills label.



### Standalone CharacterBody2D — DO NOT extend enemy_base.gd
- Pre-existing `wolf_ai.gd` extended `enemy_base.gd` which was a dead-end pattern. Rewrote as standalone CharacterBody2D following slime_ai.gd pattern exactly.
- All enemy scripts should extend CharacterBody2D directly for pixel-art sprite enemies.

### Territory Marker fill color vs green background
- Red fill with alpha 0.15–0.35 on a green background creates brown/maroon via multiplicative alpha blending — unavoidable. The territory is still visually distinct from surroundings.
- The dashed border with high alpha (0.85) and bright red is the key visual indicator — keep the border bright and use it as the primary territory visual.
- Setting border_color alpha to 0.85 with width=3.0 makes the dashed circle very visible on any background.

### 48x48 wolf pixel art
- Wolf sprite uses `_draw_triangle()` (barycentric test) helper for ear triangles — works well for pixel art shapes.
- `_fill_rect()` helper for leg rectangles.
- Outline pass: iterate all pixels, check if any neighbor is transparent, mark as outline color. Works correctly.
- Tail drawn as series of overlapping circles (array of center points + radius 3 check).
- Eyes placed AFTER outline pass then re-applied — otherwise outline overwrites eyes.

### Territory marker Node2D with script
- In scene builder: create Node2D, call `set_script(load("res://scripts/territory_marker.gd"))`, then set properties via `set()`. Works correctly.
- In wolf_ai._ready(): `get_node_or_null("TerritoryMarker")` finds existing node from .tscn, then `set_script()` applies the script and `set()` updates radius/color.

### Alert/Howl label positioning
- Alert "!" label: position (-6, -52) above HP bar. size (20,24) with font_size 16.
- Howl "Awoooo!" label: position (-20, -66) further above. size (70,20) with font_size 10.
- Both use z_index = 6 to render above everything.

### ALERT state: 1.5s freeze then transition to CHASE
- Wolf freezes for 1.5 seconds on ALERT (plays "!" and "Awoooo!"), then automatically moves to CHASE.
- State enum: PATROL=0, ALERT=1, CHASE=2, ATTACK=3, RETURN=4, DEAD=5

### ATTACK state == 3 (not 4)
- Note: attack state index is 3, not 2 (ALERT occupies 1, so CHASE=2, ATTACK=3). This came up in test assertions.



### Standalone CharacterBody2D — DO NOT extend enemy_base.gd for visual slimes
- The pre-existing `slime_ai.gd` extended `enemy_base.gd` (a base enemy class). Rewriting it as a standalone CharacterBody2D was the correct approach for the task's pixel art sprite requirement.
- `enemy_base.gd` uses `CombatSystem.instance` directly (not via root search). If referencing from `slime_ai.gd` which extends CharacterBody2D standalone, use `_get_combat_system()` that searches `root.get_children()` for the autoload by name — **cannot use `CombatSystem.instance` in standalone scripts that don't inherit the base**.
- Actually: `CombatSystem.instance` IS available as a static var — GDScript static vars on classes ARE accessible from other scripts via `CombatSystem.instance` if the class is loaded. Works fine.

### Pixel art sprite in _ready()
- 32x32 Image drawn pixel-by-pixel with `Image.create()` + `img.set_pixel()` — works great.
- `ImageTexture.create_from_image(img)` produces the texture. No import step needed for procedural textures.
- Oval blob: center (16,18), rx=13, ry=11 — good proportions for a bottom-heavy slime.
- Eyes at y=10, x=10 and x=20 are visible at 2x zoom. Pupils at (10,10) and (20,10).

### MOTION_MODE_FLOATING required for top-down 2D
- Set `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING` in `_ready()` for top-down slime movement. Without it, gravity drags them down.

### Camera2D.make_current() — must call in _process frame 1, not _initialize()
- Per quirks.md: `make_current()` before being in tree logs "Condition `!enabled || !is_inside_tree()` is true".
- Fix: use `_initialized` flag + call `make_current()` on frame 1 in `_process()`.
- **Camera2D has NO `.current` property** — `_cam.current = true` crashes. Use `_cam.make_current()` only.

### Scene builder with CharacterBody2D root
- Scene builders can use `CharacterBody2D.new()` as root — the script attached via `set_script()` extends CharacterBody2D directly, no mismatch.
- `StyleBoxFlat` overrides (`"fill"`, `"background"`) on ProgressBar must be set in scene builder AND in `_ready()` of the script (since script runs after builder) — the builder-set styles persist in .tscn.

### Slime test assertions (all pass)
- IDLE bob: sprite y-position oscillates via `sin(Time.get_ticks_msec() / 400.0) * 4.0` — detected range ~2.3px.
- CHASE: triggered at frame 53 (about 5 seconds) when dummy player moved within 150px detect_range.
- ATTACK: "Dummy player hit for 5" — damage dealt via `take_damage()`.

## W3-2 Combat System (Mar 22 2026)

### CombatSystem autoload was pre-existing (stub)
- `scripts/combat_system.gd` already existed as a stub with `CombatSystem.instance` pattern.
- It was NOT registered as an autoload — added to project.godot as `CombatSystem="*res://scripts/combat_system.gd"`.
- All three scripts (player_controller, follower_ai, enemy_base) already reference `CombatSystem.instance` — the singleton was expected but missing.

### Floating damage numbers — use Node2D, NOT Label directly on root
- Adding a `Label` (Control) directly to the scene tree root does NOT render correctly — position is in screen-space but `get_canvas_transform()` returns identity during `_process()` in SceneTree scripts.
- **Fix:** Wrap the Label in a `Node2D` container, set `container.position = world_pos`. Node2D renders in world space (camera transform applied), Label inside it renders relative to parent.
- Font size 8px in world units → 16px on screen at 2x zoom.

### get_canvas_transform() returns identity in SceneTree --script mode
- `root.get_viewport().get_canvas_transform()` returns `Transform2D.IDENTITY` even when Camera2D is active, during headless/movie capture with `--script`.
- Cannot use this to convert world→screen for Control nodes in test harnesses.
- Workaround: use Node2D containers for world-space UI elements.

### CombatSystem current_scene fallback
- `get_tree().current_scene` is `null` when running `--script` (no main scene loaded).
- Added fallback: `if main == null: main = get_tree().root` in both `show_damage_number` and `create_hit_particles`.

### player_controller _enable/_disable_hitbox fix
- Original code: `hit_box.get_node("CollisionShape2D").disabled = false` — crashes with "Node not found" because the packed scene has a modification warning ("vanished").
- **Fix:** Use `get_node_or_null("CollisionShape2D")` and `set_deferred("disabled", value)` to avoid crash and collision state mutation in callbacks.

### CPUParticles2D visibility at 2x zoom
- `scale_amount_min/max = 2.0/4.0` with `lifetime = 0.3` and `speed_scale = 2.0` — particles clean up before frame 12 at 10fps.
- Better: `scale_amount = 3.0/6.0`, `lifetime = 0.5`, `speed_scale = 1.0`, `initial_velocity 40-90` → visible for 5 frames at 10fps.

## W3-1 Follower System (Mar 22 2026)

### Sprite color modulation
- **Problem:** Drawing pixel art with warm orange/brown tones, then applying a `Color(0.55, 0.7, 0.9)` blue modulate results in dark brown, not blue/gray. Multiplicative color blending kills blue against warm base.
- **Fix:** Draw sprite with neutral gray palette (light gray skin=0.85, mid gray body=0.65, dark gray legs=0.45). Blue modulate on neutral gray produces clear blue/gray. Orange modulate on neutral gray produces clear orange.

### HP bar styling in scene builder
- `ProgressBar` needs explicit `StyleBoxFlat` for "fill" and "background" overrides to be visible in-game. Default theme is invisible against game backgrounds.
- Use `hp_bar.add_theme_stylebox_override("fill", style)` and `("background", style)`.

### Label sizing at Camera2D zoom 2x
- Labels in world space appear 2x larger on screen. A 10px font-size label in world coords reads fine at 2x zoom.
- But label `size` property (rect bounds) must be wide enough for the text. "Ember" at 5 chars needs ~60px wide rect for font size 10 at 2x zoom.
- Use `z_index = 5` on UI labels to ensure they render above sprites.

### SpeechCanvas as Node2D (not CanvasLayer)
- Task spec said use CanvasLayer for speech bubble, but CanvasLayer as a child of CharacterBody2D does NOT follow parent position in world space (it renders in screen space at fixed coordinates).
- **Fix:** Use `Node2D` as the speech container instead. Speech bubble then follows follower in world space correctly.

### Camera2D.make_current() in SceneTree script
- `make_current()` must be called AFTER the camera node is added to the scene tree (after `root.add_child(cam)`).
- In `_initialize()`, calling `make_current()` before the node is in the tree causes: `Condition "!enabled || !is_inside_tree()" is true`.
- **Fix:** Call `make_current()` in `_process()` on the first frame using `_initialized` flag.

### ColorRect background in world-space tests
- Don't use `anchors_preset = 15` (full screen) for backgrounds in SceneTree test scripts — these anchors are relative to viewport Control root, not world space.
- **Fix:** Set `position = Vector2(-640, -360)` and `size = Vector2(1280, 720)` for a world-space rect that covers the view when camera is at origin with zoom 1x. At zoom 2x, need: `position = Vector2(-320, -180)`.
- Actually: at zoom 2x, world units visible = 1280/2 × 720/2 = 640×360. So rect at `(-320, -180)` size `(640, 360)` covers full view. Use larger margin for safety.

### Follower group membership
- `add_to_group("follower")` in `_ready()` works correctly and persists for `get_nodes_in_group()` queries.
- Player group "player" is searched each physics frame for the follow target — resilient to late spawning.

### Pre-existing script errors (not from follower task)
- `player_interaction.gd`, `ui_controller.gd`, `day_night_cycle.gd`, `build_main.gd` have pre-existing parse errors in the project. These are NOT blocking the follower system.
- `inventory_ui.gd` has node-not-found errors at runtime (missing child nodes in scene). Also pre-existing.

### XQuartz display on macOS
- `xvfb-run` is NOT available on macOS. Use XQuartz display: `DISPLAY=$DISPLAY godot --write-movie ...`
- XQuartz display path: `/private/tmp/com.apple.launchd.*/org.xquartz:0`
- Hardware rendering works via Metal: `Metal 3.2 - Forward+ - Using Device #0: Apple - Apple M1 Pro`
