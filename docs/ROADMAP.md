# Project Bladebound — Development Roadmap

> **Current Phase:** Milestone 1 — Staged Combat Prototype  
> **Active Stage:** **Visual Phase V1 — Dark Fantasy Visual Upgrade** *(Next Up — Stage 7A Verified & Complete; Stage 7B follows Visual Phase V1)*  
> **Rule:** Never mark a stage `[x] Complete` until all tests and verification checks pass in Godot 4.8.

---

## Milestone 1 — Staged Combat Prototype (Stages 1–8)

### Stage 1 — Project Foundation *(Verified & Complete)*
**Objective:** Install Godot 4.8 Standard Edition, configure `.gitignore` and `project.godot` (pixel-art integer scaling, 13 Input Map actions, 8 named 2D Physics Layers), initialize the 4 living project docs, and verify a runnable Test Arena with separated visuals and physics.

**Completion Criteria (Verify Inside Godot 4.8 & Git Before Marking Complete):**
- [x] Godot Engine 4.8 Standard opens the project with **0 errors and 0 warnings** in Output/Debugger.
- [x] Pressing **F5 (Run Project)** launches a `1280×720` window displaying `scenes/test_arena/test_arena.tscn` with crisp, sharp `640×360` integer-scaled pixel rendering (`viewport` / `keep` / `integer` / `Nearest`).
- [x] `scenes/test_arena/test_arena.tscn` contains only Stage 1 elements: `Polygon2D` visuals (`Visuals`) separated from Layer 1 `world` physics (`Collisions`), `PlayerSpawn` (`Marker2D`), and `ArenaCamera` (`Camera2D`)—no player or movement yet.
- [x] **Project Settings → Input Map** lists all **13 confirmed actions** (`move_up`, `move_down`, `move_left`, `move_right`, `attack`, `parry`, `dodge`, `ability_1`, `ability_2`, `ability_3`, `ability_4`, `interact`, `pause`).
- [x] **Project Settings → Layer Names → 2D Physics** lists all **8 named layers** (`world`, `player`, `enemies`, `player_hitbox`, `enemy_hitbox`, `player_hurtbox`, `enemy_hurtbox`, `interactables`).
- [x] Git check confirms `.godot/` and temporary files are ignored, all intended Stage 1 files exist, and no unintended files are staged or committed.

---

### Stage 2 — Player Movement & Camera *(Verified & Complete)*
- [x] Step 2.1 — Expanded `TestArena` (`896×512`) & 8-Directional Player Movement (`WASD`, normalized diagonal speed, smooth Layer 1 `world` wall/pillar collision, `"players"` group).
- [x] Step 2.2 — Smooth `Camera2D` following (`PlayerCamera` synced to Physics process, staying strictly centered on the player with no cursor look-ahead).
- [x] Step 2.3 — 360-degree mouse cursor aiming indicator (independent of movement direction).

### Stage 3 — Basic Sword Combat & Training Dummy *(Verified & Complete)*
- [x] Step 3.1 — Single directional sword swing (`attack` / `LMB`) with `AnimationPlayer`-driven slash arc aimed toward cursor.
- [x] Step 3.2 — Reusable `Hitbox` (`Layer 4: player_hitbox` → `Layer 7: enemy_hurtbox`) & `Hurtbox` components plus stationary **Training Dummy** with health and knockback.
- [x] Step 3.3 — Balanced Sword (*Iron Longsword*) 3-hit directional combo, timeout-based combo reset (no pause system), and input buffering.
- [x] Step 3.4 — Minimal Stage 3 `EventBus` autoload (`sword_swung`, `hit_landed`) and combat feedback (hit flash, carefully resumable hitstop starting in 40–70ms test range, impact sparks).

### Stage 4 — First Enemy AI *(Verified & Complete)*
- [x] Step 4.1 — *Forest Stalker* scene (`entities/enemies/`), `IDLE`/`CHASE` player detection via `"players"`, and `NavigationRegion2D`/`NavigationAgent2D` obstacle-avoiding chase around `TestArena` walls & pillars (with `TrainingDummy` preserved on the left side).
- [x] Step 4.2 — Visual-only telegraphed 2-hit lunge (`TELEGRAPH` → `LUNGE_1` → `LUNGE_2` → `RECOVER`) reusing `Hitbox` (`Layer 5: enemy_hitbox` → `Layer 6: player_hurtbox`, strictly 1 hit per lunge) + `EventBus.enemy_telegraph_started`.
- [x] Step 4.3 — Player `Hurtbox` (`Layer 6: player_hurtbox`), Player HP (`100 HP`), knockback, hit flash, post-hit invulnerability (`0.22s`, tuned cleanly against the 2-hit lunge spacing), and temporary `PlayerSpawn` reset at `0 HP`.
- [x] Step 4.4 — *Forest Stalker* `Hurtbox` (`Layer 7: enemy_hurtbox`), HP/knockback/hit flash, `EventBus.enemy_died`, defeat burst, and clean `queue_free()`.

### Stage 5 — Defensive Combat *(Verified & Complete)*
- [x] Step 5.1 — Directional Dash (`dodge` / `Space`) following `WASD` with mouse-cursor fallback when stationary (`420 px/s`, `0.18s` duration & *i-frames*, `0.55s` cooldown, swing attack-cancel, dash trail) plus optional `3.0s` `TestArena` practice respawn for *Forest Stalker*.
- [x] Step 5.2 — **Dodge-Counter** & `1.2s` **Flow Window** (`EventBus.dodge_counter_triggered`, `EventBus.flow_window_changed`, Flow aura visual, `1.35×` counter sword bonus).
- [x] Step 5.3 — **Perfect Parry** (`parry` / `RMB`) ~`200ms` guard stance, ~`300ms` whiff recovery penalty, clash hitstop + gold sparks, *Forest Stalker* `STAGGERED` punish window (`~0.90s`), `EventBus.perfect_parry_triggered`, and `1.2s` Flow Window.
- [x] Step 5.4 — Stage 5 signal & defensive combat sparring verification pass (ready for Stage 6 Spirit Energy & Break hookup).

### Stage 6 — Spirit Energy, Break & First Ability *(Verified & Complete)*
- [x] Step 6.1 — **Spirit Energy gauge (`0–100`)** wired cleanly to Stage 3/5 attack, Parry, and Dodge-Counter signals (`+6`/`+12`/`+15`/`+25`) + minimal corner HUD (`scenes/ui/combat_hud.tscn` via `EventBus`).
- [x] Step 6.2 — Enemy **Stagger/Break meter** beneath HP triggering **BROKEN** stun (~2.5–3s with amplified damage taken) at 100%.
- [x] Step 6.3 — First active ability (**Shadow Dash**, `ability_1` / `Q`) spending Spirit Energy (`20 SP`) with cooldown, **Marked** setup, and Flow-empowered slashing echo.
- [x] Step 6.4 — Stage 6 integration & sparring verification pass + PR #3.

### Stage 7A — Weapon System & Greatsword *(Verified & Complete)*
- [x] Step 7A.1 — Data-driven `WeaponData` & `WeaponAttackStep` Godot `Resource` foundation (`balanced_sword.tres` — *Iron Longsword*) with 100% Stage 3–6 parity + `EventBus.weapon_equipped`.
- [x] Step 7A.2 — **Greatsword** (`greatsword.tres` — *Stonebreaker Claymore*) with heavy slower animations (`greatsword_swing_1..3`), wider/longer reach, strong knockback, and high Break damage.
- [x] Step 7A.3 — Prototype sword swap toggle (`weapon_swap` / `Tab`) + minimal `CombatHud` active-weapon badge.
- [x] Step 7A.4 — Stage 7A integration & sparring verification pass, living docs (`GDD.md`, `DEC-019`, `CHANGELOG.md` `[0.7.0]`), and PR #4.

### Stage 7B — Full Ability Kit, Combos & Enemy Variety *(Not Started)*
- [ ] Remaining 3 active abilities: *Shatter Cleave* (`E`), *Phantom Thrust* (`R`), *Tempest Arc* (`Shift`).
- [ ] Full **Setup → Payoff** (*Marked*, *Armor Crack*, *Broken*) and **Flow Window** synergies + 4-slot HUD.
- [ ] *Moss Sentinel* (Heavy Bruiser) and *Ruin Wisp* (Ranged Caster with parriable bolts).

### Stage 8 — First Boss Encounter & Checkpoints *(Not Started)*
- [ ] 2-phase **Prototype Boss** with distinct patterns, Break bar, and a telegraphed **Climax Attack**.
- [ ] Boss Arena & **Forgiving Shrine** checkpoint (respawns keeping 100% of EXP/loot/gear while resetting encounters).
- [ ] Full Milestone 1 end-to-end playtest and balance pass.

---

## Future Milestones (High-Level)

- **Milestone 2 — Core RPG Loop:** EXP & leveling, 3 assignable core stats (`VIT`, `MGT`, `SPR`), Skill Points & compact 3-branch Skill Tree, lean Equipment/Inventory UI (`Sword + Armor + 3 Charms`), Blacksmith `+1..+5` upgrades, Save/Load system.
- **Milestone 3 — Central Hub & First Complete Biome:** *Aetherhaven Sanctuary* hub (Blacksmith, Sword Master, Bounty Board, NPCs) + *Whispering Wilds* handcrafted biome (secrets, rare monster, light environmental puzzles, hidden mini-boss, Major Boss + unique boss sword).
- **Milestone 4 — Depth & Expansion:** Katana & Dual Swords + Weapon Mastery, Weapon Evolution, enemy armor/shields/elements, *Sunken Reliquary* biome, controller support, optional 2-sword mid-combat swapping.
- **Milestone 5 — Co-op & Full World:** Invite-only 2–4 player Host/Client co-op (scaled dungeons/bosses, item trading), *Cinderpeak Caldera*, *Frostveil Citadel*, *The Riftscar*, endgame hunts, custom art & audio polish.
