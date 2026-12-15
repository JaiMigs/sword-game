# Project Bladebound — Changelog

All notable project setup, design, implementation, and verified test changes are recorded here chronologically.

---

## [0.7.0] — Stage 7A: Weapon System & Greatsword (Verified)

### Added
- `combat/weapons/weapon_attack_step.gd`, `combat/weapons/weapon_attack_step.gd.uid`, `combat/weapons/weapon_data.gd`, and `combat/weapons/weapon_data.gd.uid`: typed Godot `Resource` classes (`WeaponAttackStep`, `WeaponData`) storing per-hit combo damage/knockback/Break/Spirit values, animation names, recovery timings, movement multipliers, `cancel_lockout_duration`, `SwordHitbox` capsule geometry, visual scaling/tinting, and HUD accent color.
- `data/weapons/balanced_sword.tres`: *Iron Longsword* (`balanced_sword`) resource preserving 100% Stage 3–6 parity (`15 / 18 / 28` damage, `12 / 15 / 25` Break, `150 / 165 / 250` knockback, `+6 / +6 / +12` Spirit, `0.45×` swing move speed, `r=11 / h=46 / offset=21` capsule).
- `data/weapons/greatsword.tres`: *Stonebreaker Claymore* (`greatsword`) heavy archetype (`24 / 30 / 44` damage, `26 / 32 / 48` Break [`106` total], `210 / 240 / 330` knockback, `+9 / +10 / +16` Spirit, `0.22×` swing move speed, `0.10s` chain / `0.32s` finisher recovery, `0.95s` combo reset, `0.05s` opening commitment permitting Dash, Parry, and Shadow Dash cancels, expanded `r=16 / h=68 / offset=30` capsule hitbox, broader forged blade, and amber-gold cleave arcs).
- `combat/event_bus.gd`: added Stage 7 signal contract `weapon_equipped(player, weapon_data)`.
- `docs/ART_DIRECTION.md`: new reusable style bible establishing the approved **Option B + A Hybrid (Proposal 2 + Proposal 3 transient combat light flashes)** dark-fantasy direction and post-Stage-7A incremental rollout (`Visual Phase V1`–`V2+`) with strict combat/hitbox/collision preservation.

### Changed
- `project.godot`: added the confirmed **14th** Input Map action `weapon_swap` bound to **`Tab`**.
- `entities/player/player.tscn` and `entities/player/player.gd`: refactored combo playback to read `equipped_weapon: WeaponData` dynamically (`equip_weapon()`, `_can_cancel_active_attack()`), added 3 slower heavy Greatsword animations (`greatsword_swing_1..3` at `0.42s / 0.40s / 0.56s`), `--weapon=greatsword` CLI playtest support, and `Tab` prototype swap toggling via `prototype_weapons` / `request_weapon_swap()` (blocked cleanly during active swings, dashes, parries, and Shadow Dash).
- `scenes/ui/combat_hud.tscn` and `scenes/ui/combat_hud.gd`: added the bottom-right `WeaponPanel` (`[Tab] Weapon`) badge displaying the equipped weapon name and accent border color via `EventBus.weapon_equipped`.
- `docs/GDD.md`, `docs/DECISIONS.md`, and `docs/ROADMAP.md`: logged `DEC-019` (Stage 7A weapon system & `Tab` swap) and `DEC-020` (Option B + A Hybrid visual direction revision), updated `GDD.md` to 14 actions + approved art direction, and completed Stage 7A Steps 7A.1–7A.4.

### Verified
- Godot 4.8 headless boot checks (`--headless --quit` default Longsword and `-- --weapon=greatsword`) passed with `0 errors` and `0 warnings`.
- All **11** headless real-physics test suites (`verify_stage7a_step1.gd`–`verify_stage7a_step4.gd`, `verify_stage6_step1.gd`–`verify_stage6_step4.gd`, `verify_stage5_step4.gd`, and `verify_stage4_step3.gd`–`verify_stage4_step4.gd`) exited `0` with `0 errors` and `0 warnings` (including live Dodge-Counter + Parry → `Tab` swap to Greatsword → Flow `BROKEN` shatter & amplified kill → swap back to Longsword → Shadow Dash).
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed across Steps 7A.1, 7A.2, and 7A.3.

---

## [0.6.0] — Stage 6: Spirit Energy, Break & First Ability (Verified)

### Added
- `scenes/ui/combat_hud.tscn`, `scenes/ui/combat_hud.gd`, and `scenes/ui/combat_hud.gd.uid`: decoupled `CanvasLayer` combat HUD (`mouse_filter = 2`, sized for `640×360` integer scaling) displaying player HP (green/amber/red thresholds), cyan Spirit Energy gauge (`0–100`), active `FLOW · DODGE` / `FLOW · PARRY` indicator, and `[Q] Shadow Dash` Slot 1 readout (`20 SP` ready, violet `20 SP · ECHO` in Flow, and live `3.5s` cooldown countdown).
- `combat/abilities/shadow_echo.tscn`, `combat/abilities/shadow_echo.gd`, and `combat/abilities/shadow_echo.gd.uid`: standalone delayed phantom slash sub-scene spawned along Flow-empowered *Shadow Dash* corridors (raycast-clamped against Layer 1 `world` walls, `0.28s` telegraph shimmer, `14` base / `19` Marked dmg + `12` Break, finisher hitstop/sparks, clean fade + `queue_free()`).
- `combat/event_bus.gd`: added Stage 6 signal contracts `player_health_changed`, `player_spirit_changed`, `enemy_broken`, `ability_used`, and `ability_cooldowns_reset`.
- `entities/player/player.gd` and `entities/player/player.tscn`: added Spirit Energy gauge (`0–100`, `+6` basic hit / `+12` finisher or Flow Counter-Strike / `+15` Dodge-Counter / `+25` Perfect Parry, resets on respawn), Break damage values (`12`/`15`/`25` sword combo with `1.4×` Flow Counter multiplier, `20` Dodge-Counter, `50` Perfect Parry), and first active ability **Shadow Dash (`ability_1` / `Q`)** (`20 SP`, `3.5s` cooldown, cursor-aimed `540 px/s` × `0.20s` pierce via `ShadowDashHitbox`, pierce-only invulnerability separate from Dodge-Counter, `18` dmg / `15` Break / `5.0s` `Marked` setup, zero Spirit refund on ability hits, Flow-empowered *Shadow Echo*, and respawn cooldown reset).
- `entities/enemies/forest_stalker.tscn` and `entities/enemies/forest_stalker.gd`: added amber `Visuals/BreakBar` (`max_break = 100.0`, `3.5s` decay delay, `12.0/s` decay), `State.BROKEN` (`2.8s` stun, tremor visual, `1.35×` amplified damage taken, `EventBus.enemy_broken`, deferred `LungeHitbox` disable), and **`Marked`** status (`Visuals/MarkIndicator` pulsing violet diamond, `apply_mark()`, `consume_mark_multiplier()` granting `+35%` next-ability damage).

### Changed
- `combat/components/hitbox.gd`: added optional `@export var break_damage: float = 0.0`, optional trailing `new_break_damage` on `configure_attack(...)`, and `@export var is_ability_attack: bool = false` so ability hitboxes cleanly apply duck-typed `apply_break_damage()` and `consume_mark_multiplier()` without modifying existing `Hurtbox` or `TrainingDummy` behavior.
- `combat/feedback/combat_feedback.gd` and `combat/feedback/hit_sparks.gd`: added Break shatter response (`85ms` hitstop + 28-particle amber `play_break_shatter_burst()`) on `EventBus.enemy_broken` and 16-particle violet `play_shadow_dash_burst()` on `EventBus.ability_used` (`&"shadow_dash"`).
- `scenes/test_arena/test_arena.tscn`: instanced `CombatHud`.
- `docs/DECISIONS.md` and `docs/ROADMAP.md`: logged `DEC-016`, `DEC-017`, and `DEC-018` and completed Stage 6 Steps 6.1–6.4.

### Verified
- Godot 4.8 headless clean boot (`--headless --quit`) passed with `0 errors` and `0 warnings`.
- Headless real-physics verification suites passed across Stage 6 Steps 6.1–6.4 (including live `LUNGE_1` Dodge-Counter -> `LUNGE_2` Perfect Parry -> Flow *Shadow Dash* -> `0.28s` *Shadow Echo* `+35%` Marked payoff -> `Hit 1` Break shatter -> amplified `1.35×` combo kill and clean `queue_free()`) plus Stage 4–5 regressions.
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed across Steps 6.1, 6.2, and 6.3.

---

## [0.5.0] — Stage 5: Defensive Combat (Verified)

### Added
- `scenes/test_arena/test_arena.gd` and `scenes/test_arena/test_arena.gd.uid`: listens to `EventBus.enemy_died` and optionally respawns *Forest Stalker* at `(312, -96)` after `3.0s` (`respawn_forest_stalker_enabled = true`) for continuous defensive sparring.
- `combat/event_bus.gd`: added Stage 5 signal contracts `dodge_counter_triggered`, `perfect_parry_triggered`, and `flow_window_changed`.
- `entities/player/player.tscn` and `entities/player/player.gd`: added `Visuals/FlowAura`, `Visuals/DashPivot/DashTrail`, and `Visuals/ParryPivot/ParryArc` plus complete Stage 5 defense mechanics:
  - Directional Dash (`dodge` / `Space`, `420 px/s`, `0.18s` duration & *i-frames*, `0.55s` cooldown) following `WASD` with 360° cursor fallback when stationary and active-swing cancelation.
  - **Dodge-Counter:** passing through an active enemy hitbox during dash *i-frames* (max once per dash, excluded from post-hit *i-frames*) negates damage and opens a cyan `1.2s` **Flow Window** (`1.35×` damage / `1.2×` knockback + finisher hitstop/sparks on the next swing).
  - **Perfect Parry (`parry` / `RMB`):** tight `0.20s` guard window with `0.30s` whiff recovery penalty; timed parries skip whiff recovery, grant brief `0.20s` clash grace, open a gold `1.2s` Flow Window, stagger attackers via `apply_parry_stagger(push_dir)`, and emit `EventBus.perfect_parry_triggered`.

### Changed
- `entities/enemies/forest_stalker.gd`: added `State.STAGGERED` (`0.90s` gold punish window, `175 px/s` recoil, canceling `LUNGE_2` and deferring `LungeHitbox` disable cleanly inside physics callbacks).
- `combat/feedback/combat_feedback.gd` and `combat/feedback/hit_sparks.gd`: added Dodge-Counter (`45ms` hitstop + 16 cyan sparks) and Perfect Parry (`75ms` clash hitstop + 22 gold sparks) responses via shared burst helpers.
- `scenes/test_arena/test_arena.tscn`: attached `res://scenes/test_arena/test_arena.gd`.
- `docs/DECISIONS.md`: logged `DEC-014` (dash priority & practice respawn) and `DEC-015` (parry, whiff, stagger, and Flow Window contracts).

### Verified
- Godot 4.8 headless load check (`--headless --quit`) passed with `0 errors` and `0 warnings`.
- Headless real-physics verification suites passed across Stage 5 Steps 5.1–5.4 (incl. live Dodge-Counter `LUNGE_1` -> Perfect Parry `LUNGE_2` -> Stagger Punish loop, whiff interruption, and respawn cleanup) plus Stage 4 Steps 4.3–4.4 regressions.
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed across Steps 5.1, 5.2, and 5.3.

---

## [0.4.0] — Stage 4: First Enemy AI (Verified)

### Added
- `entities/enemies/forest_stalker.tscn`, `entities/enemies/forest_stalker.gd`, and `entities/enemies/forest_stalker.gd.uid`: first active skirmisher enemy (`CharacterBody2D`, Layer 3 `enemies` / Mask 1 `world`, `"enemies"` group) featuring a 7-state AI FSM (`IDLE`, `CHASE`, `TELEGRAPH`, `LUNGE_1`, `BETWEEN_LUNGES`, `LUNGE_2`, `RECOVER`), `NavigationAgent2D` obstacle-aware pathfinding, Layer 1 `world` line-of-sight attack gating, visual-only windup telegraphs, reusable `Hitbox` (`Layer 5: enemy_hitbox` → `Layer 6: player_hurtbox`, strictly 1 hit per lunge: `12` / `16` damage, `140` / `190` knockback), reusable `Hurtbox` (`Layer 7: enemy_hurtbox`), `80 HP` with in-world red HP bar, knockback recoil, `0.08s` white hit flash preserving telegraph colors, deferred collision shutdown, and clean `queue_free()` on defeat.

### Changed
- `scenes/test_arena/test_arena.tscn`: added `ArenaNavigation` (`NavigationRegion2D` with a T-junction-free `NavigationPolygon` clearing arena walls and both pillars by `12px`), repositioned `TrainingDummy` to `(-144, 40)`, and instanced `ForestStalker` at `(312, -96)`.
- `entities/player/player.tscn` and `entities/player/player.gd`: attached reusable `Hurtbox` (`Layer 6: player_hurtbox`), added `100 HP`, green/amber/red in-world `HealthBar`, knockback recoil, `0.10s` coral-red hit flash, post-hit invulnerability (`0.22s` tuned below *Forest Stalker*'s `0.24s` inter-lunge coil with alpha flicker), and temporary `0 HP` respawn at `PlayerSpawn` (`(0, 72)`) with `cancel_attack()` and `0.50s` spawn grace.
- `combat/event_bus.gd`: added Stage 4 signals `enemy_telegraph_started` and `enemy_died`.
- `combat/feedback/combat_feedback.gd` and `combat/feedback/hit_sparks.gd`: wired `EventBus.enemy_died` to finisher-weight hitstop and a 24-particle crimson self-freeing defeat burst (`play_defeat_burst()`).
- `docs/DECISIONS.md`: logged `DEC-012` (dual arena layout, visual-only Stage 4 telegraphs, `NavigationRegion2D` + `NavigationAgent2D` pathfinding) and `DEC-013` (`0.22s` player post-hit invulnerability vs. 2-hit lunge spacing).

### Verified
- All Godot 4.8 headless real-physics verification suites passed across Steps 4.1–4.4 with `0 errors` and `0 warnings` (pillar navigation, line-of-sight gating, single-hit lunge deduplication, live 2-hit lunge vs. `0.22s` i-frames, HP bar color thresholds, attack-cancel respawn, 3-hit combo kill, `EventBus.enemy_died`, defeat burst, clean `queue_free()`, and zero physics-flush errors).
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed across all 4 Stage 4 steps.

---

## [0.3.0] — Stage 3: Basic Sword Combat & Training Dummy (Verified)

### Added
- `combat/components/hitbox.gd` and `combat/components/hurtbox.gd`: reusable `Area2D` combat components (`class_name Hitbox` / `Hurtbox`) using locked Layer 4 (`player_hitbox`) → Layer 7 (`enemy_hurtbox`) masks with single-hit-per-swing deduplication.
- `entities/dummy/training_dummy.tscn` and `entities/dummy/training_dummy.gd`: stationary `CharacterBody2D` practice target (Layer 3 `enemies` / Mask 1 `world`) with `Hurtbox` (Layer 7), `100 HP`, knockback recoil, in-world `Polygon2D` health bar, `0.08s` white hit flash, console HP logs, and auto-reset at `0 HP`.
- `combat/event_bus.gd` (registered as `EventBus` Autoload in `project.godot`): minimal Stage 3 signal relay exposing only `sword_swung` and `hit_landed`.
- `combat/feedback/combat_feedback.tscn`, `combat/feedback/combat_feedback.gd`, `combat/feedback/hit_sparks.tscn`, and `combat/feedback/hit_sparks.gd`: decoupled `EventBus.hit_landed` listener providing monotonic wall-clock (`Time.get_ticks_usec()`) resumable hitstop (`Engine.time_scale = 0.05`, `40ms` normal / `70ms` finisher initial test values, `_exit_tree()` failsafe) and self-freeing cyan/gold `CPUParticles2D` hit sparks.

### Changed
- `entities/player/player.tscn` and `entities/player/player.gd`: added separated `Visuals/SlashPivot` (`SlashArc` + `BladePivot/SwordBlade`), `AttackPivot/SwordHitbox` (`CapsuleShape2D`), and `AttackAnimationPlayer` (`RESET`, `sword_swing_1`, `sword_swing_2`, `sword_swing_3`); implemented Balanced Sword 3-hit directional combo (`15` → `18` → `28` damage, `150` → `165` → `250` knockback), `0.16s` input buffering, `0.65s` timeout-based combo reset, mid-combo re-aiming, `cancel_attack()`, and `EventBus` signal emissions.
- `scenes/test_arena/test_arena.tscn`: instanced `TrainingDummy` at `(0, -32)` and `CombatFeedback`.
- `project.godot`: registered `EventBus="*res://combat/event_bus.gd"` under `[autoload]`.

### Verified
- All Godot 4.8 headless real-physics assertions passed across Steps 3.1–3.4 with `0 errors` and `0 warnings` (hit deduplication, wall safety, buffered combo chaining, timeout reset, `cancel_attack()`, hit flash color restoration, spark spawning, and hitstop automatic + `_exit_tree()` recovery).
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed across all 4 Stage 3 steps.

---

## [0.2.0] — Stage 2: Player Movement & Camera (Verified)

### Added
- `entities/player/player.tscn` and `entities/player/player.gd`: standalone `CharacterBody2D` (`MOTION_MODE_FLOATING`, Layer 2 `player` / Mask 1 `world`, `"players"` group) with responsive normalized 8-directional `WASD` movement (`move_speed = 150.0`, `acceleration = 1400.0`, `friction = 1600.0`), separated `Visuals` (`Shadow` + `Body` `Polygon2D`, `CircleShape2D` foot collider), and 360° mouse cursor aiming (`Visuals/AimPivot` + gold `AimIndicator` chevron, dead-center stability guard, `_process` aiming independent of movement).
- `scenes/camera/player_camera.tscn` and `scenes/camera/player_camera.gd`: standalone smooth-following `Camera2D` synced to Physics process callback (`position_smoothing_enabled = true`, `position_smoothing_speed = 8.0`, `limit_smoothed = true`), tracking the `"players"` group and staying strictly centered on the player (no cursor look-ahead).

### Changed
- Expanded `scenes/test_arena/test_arena.tscn` from `576×320` to `896×512` (preserving symmetrical layout and `Visuals` / `Collisions` separation), repositioned walls, pillars, and `PlayerSpawn` (`(0, 72)`), instanced `Player` at `(0, 72)`, and replaced temporary static `ArenaCamera` with `PlayerCamera` (`limit_left = -480`, `limit_top = -288`, `limit_right = 480`, `limit_bottom = 288`).

### Verified
- All Godot 4.8 headless assertions passed for Steps 2.1, 2.2, and 2.3 with `0 errors` and `0 warnings`.
- Manual playtesting in Godot 4.8 (`Godot_v4.8-stable_win64_console.exe`) passed for 8-way movement, corner sliding around pillars, smooth arena-bounded camera scrolling, independent 360° cursor aiming, and dead-center stability.

---

## [0.1.0] — Stage 1: Project Foundation (Verified)

### Added
- `.gitignore` tailored for Godot 4 (ignores `.godot/`, exports, translations, and OS/editor temporary files while keeping `*.import` files tracked).
- `project.godot` configured for **Godot Engine 4.8 (Forward Plus)**:
  - Main scene set to `res://scenes/test_arena/test_arena.tscn` and icon to `res://assets/icon.svg`.
  - Pixel-art integer display settings: `640×360` viewport, `1280×720` window override, `viewport` stretch mode, `keep` aspect, `integer` scale mode, and `Nearest` (`0`) default texture filter.
  - All **13** confirmed Input Map actions (`move_up`, `move_down`, `move_left`, `move_right`, `attack`, `parry`, `dodge`, `ability_1`–`ability_4`, `interact`, `pause`).
  - All **8** named 2D Physics Layers (`world`, `player`, `enemies`, `player_hitbox`, `enemy_hitbox`, `player_hurtbox`, `enemy_hurtbox`, `interactables`).
- `scenes/test_arena/test_arena.tscn` runnable Stage 1 sandbox scene:
  - Separated `Visuals` (`Polygon2D` backdrop, stone floor, courtyard inlay, 4 walls, 2 pillars) from `Collisions` (6 `StaticBody2D` + `CollisionShape2D` bodies on Layer 1 `world`).
  - `PlayerSpawn` (`Marker2D`) and temporary centered `ArenaCamera` (`Camera2D`).
- `assets/icon.svg.import` (auto-generated by Godot 4.8 on first editor import so icon import settings stay consistent across clones).
- Living project documentation in `docs/`:
  - `docs/GDD.md`
  - `docs/DECISIONS.md`
  - `docs/ROADMAP.md`
  - `docs/CHANGELOG.md`

### Verified
- Opened cleanly in `Godot Engine v4.8.stable.official.6b1d9928d` (`Vulkan 1.4.315 - Forward+`) with `0 errors` and `0 warnings`.
- Confirmed crisp integer-scaled `640×360` pixel-art rendering (`viewport` / `keep` / `integer` / `Nearest`) and clean `Visuals` / `Collisions` separation in `TestArena`.
- Verified all 13 Input Map actions and all 8 named 2D Physics Layers via Godot 4.8 headless assertions.
- Verified `git status --ignored --short` shows `!! .godot/` ignored and existing `README.md` and `assets/icon.svg` untouched.

### Preserved
- Existing `README.md` and `assets/icon.svg` preserved unmodified.

---

## [0.0.0] — Pre-Production

### Completed
- Completed 4-round Game Design Interview covering perspective, pixel-art aesthetic, PC controls, Spirit Energy & Parry/Dodge-Counter combat, handcrafted weapons & abilities, hybrid RPG progression, Central Hub + Biomes, forgiving checkpoints, and future 2–4 player invite-only co-op readiness.
- Approved **Godot 4 + GDScript**, **Staged Prototype Development** (Stages 1–8 including Stage 3 Training Dummy, Stage 5→6 Signal handoff, and Stage 7A/7B split), and all **10 Development Rules**.
