# Project Bladebound — Game Design Document (GDD v1.0)

> **Working Title:** Project Bladebound (`sword-game`)  
> **Engine:** Godot Engine 4.8 (Standard Edition) + GDScript  
> **Genre:** Top-Down 2D Stylized Semi-Realistic Dark Fantasy Action RPG  
> **Target Platform:** PC-first (Keyboard + Mouse; controller support planned in Milestone 4)  
> **Development Approach:** Solo passion project built in small, tested stages (`Milestone 1` Stages 1–8, then `Milestones 2–5`)

---

## 1. High-Level Vision & Identity

**Project Bladebound** blends three equal pillars that support—rather than compete with—one another:

1. **Intelligent Combat (*Hyper Light Drifter* + *CrossCode*):** Skill-first, fast, responsive top-down swordplay built around reading enemy telegraphs, **Perfect Parries**, **Dodge-Counters**, **Stagger/Break**, and synergistic abilities powered by a **Spirit Energy** gauge.
2. **Meaningful Progression (*Terraria*):** Distinct sword archetypes that change how combat plays, handcrafted unique weapons, material crafting, upgrades, weapon evolution, and focused RPG character growth—never random stat-clutter drops.
3. **Rewarding Exploration:** A safe Central Hub (*Aetherhaven Sanctuary*) connected to handcrafted biomes filled with secret paths, rare wandering monsters, optional mini-bosses, hidden chests, and light environmental puzzles.

---

## 2. Visual Direction, Camera & Display Configuration

- **Perspective:** Top-down 2D with smooth `Camera2D` following (`PlayerCamera`).
- **Official Art Direction (Revised in `DEC-020`):** **Option B + A Hybrid — 2D Stylized Semi-Realistic Dark Fantasy (Proposal 2 + Proposal 3 transient combat light flashes)** (see [`docs/ART_DIRECTION.md`](ART_DIRECTION.md)): inked 2-tone cel characters and recognizable weapons paired with atmospheric hand-painted mossy stone ruins, dark obsidian/steel/gold HUD, and dramatic Cyan/Gold/Crimson/Violet combat VFX + transient Parry/Break/Shadow light bursts. Visual upgrades roll out incrementally inside `Visuals/` nodes starting in **Visual Phase V1** after Stage 7A merges, without altering combat timings or collision shapes.
- **Current Prototype Rendering Configuration (`DEC-009`, Retained Until Visual Step V1.1):**
  - **Base Viewport:** `640 × 360` (exact 16:9 integer divisor of 720p, 1080p, and 1440p; slated for verified HD `1280×720` migration + `PlayerCamera.zoom = Vector2(2, 2)` in Visual Step V1.1)
  - **Window Override:** `1280 × 720` (opens at crisp 2× scale on PC)
  - **Stretch Mode:** `viewport`
  - **Stretch Aspect:** `keep`
  - **Stretch Scale Mode:** `integer`
  - **Default Texture Filter:** `Nearest` (`0`)

---

## 3. Controls & Input Map (PC Keyboard + Mouse — 14 Actions)

Players move in 8 directions with `WASD` and aim sword attacks, directional dashes, and abilities 360° toward the **mouse cursor**:

| Category | Input Action | Default Binding | Purpose |
| :--- | :--- | :--- | :--- |
| **Movement (4)** | `move_up` | `W` | Move upward |
| | `move_down` | `S` | Move downward |
| | `move_left` | `A` | Move left |
| | `move_right` | `D` | Move right |
| **Core Combat (3)** | `attack` | `Left Mouse Button` | Basic sword combo toward cursor |
| | `parry` | `Right Mouse Button` | Timed Perfect Parry stance |
| | `dodge` | `Space` | Directional dash toward cursor / movement |
| **Abilities (4)** | `ability_1` | `Q` | Active Skill Slot 1 (*Shadow Dash*) |
| | `ability_2` | `E` | Active Skill Slot 2 (*Shatter Cleave*) |
| | `ability_3` | `R` | Active Skill Slot 3 (*Phantom Thrust*) |
| | `ability_4` | `Shift` | Active Skill Slot 4 (*Tempest Arc*) |
| **Utility (3)** | `interact` | `F` | Interact with Shrines, NPCs, chests, and doors |
| | `pause` | `Esc` | Pause / system menu |
| | `weapon_swap` | `Tab` | Swap equipped sword archetype (*Iron Longsword* ↔ *Stonebreaker Claymore*, added in Stage 7A) |

---

## 4. Standardized 2D Physics Layers (Layers 1–8)

Separating physics roles keeps sword swings from hitting walls or the player and prepares clean hitboxes/hurtboxes for Stage 3+:

| Layer # | Name | Role |
| :---: | :--- | :--- |
| **1** | `world` | Solid walls, pillars, cliffs, and static arena boundaries |
| **2** | `player` | Player physics body (`CharacterBody2D`) |
| **3** | `enemies` | Enemy and boss physics bodies (`CharacterBody2D`) |
| **4** | `player_hitbox` | Active damage area of player attacks and abilities (`Area2D`) |
| **5** | `enemy_hitbox` | Active damage area of enemy attacks and projectiles (`Area2D`) |
| **6** | `player_hurtbox` | Vulnerability area where the player can take hits (`Area2D`) |
| **7** | `enemy_hurtbox` | Vulnerability area where enemies/dummies can take hits (`Area2D`) |
| **8** | `interactables` | Shrines, NPCs, chests, switches, and biome transitions (`Area2D`) |

---

## 5. Combat System

### 5.1 Momentum & Spirit Energy (`0–100`)
Basic sword combos and dashes do **not** drain a stamina bar; combat stays fast and responsive (with short dash cooldown/recovery to prevent infinite dash spam). Instead, smart play fills **Spirit Energy**:
- Basic combo hits → small Spirit Energy gain
- Uninterrupted combo finishers → medium Spirit Energy gain
- **Dodge-Counter** → medium Spirit Energy gain
- **Perfect Parry** → large Spirit Energy gain

### 5.2 The Core Skill Triad
1. **Perfect Parry (`parry` / RMB):**
   - Tight timing window (~200ms) with a brief whiff recovery penalty if mistimed.
   - **Reward:** Negates incoming damage, triggers crisp hitstop + clash feedback, generates major Spirit Energy, inflicts heavy **Break** damage, and opens a **1.2s Flow Window**.
2. **Directional Dash & Dodge-Counter (`dodge` / Space):**
   - Fast directional dash with brief invulnerability frames (*i-frames*).
   - Dodging *through* an enemy strike right on time triggers a **Dodge-Counter / Flow Window**, awarding bonus Spirit Energy and an immediate counter-punish opening.
3. **Stagger / Break Meter:**
   - Tough enemies, mini-bosses, and bosses carry a Break bar beneath HP.
   - Parries, Dodge-Counters, heavy Greatsword swings, and guard-breaking skills fill Break to 100%, triggering **BROKEN** (~2.5–3s stun with amplified damage taken).

### 5.3 Game Feel & Anti-Spam Rules
- **Game Feel:** 40–80ms hitstop on heavy impacts/parries, input buffering during swings, readable enemy windup glints + audio cues, and clean cancel windows into Dash/Parry.
- **Anti-Spam:** Enemies punish mindless attack-mashing with telegraphed counters, defensive stances, or spacing retreats.
- **Gradual Complexity:** Prototype focuses on Parry + Dodge-Counter + Break; later biomes layer in armor plating, directional shields, and elemental traits.

---

## 6. Weapons, Gear & Abilities

### 6.1 Sword Archetypes (Added Gradually)
- **Milestone 1 Prototype (2 Archetypes, 1 equipped at a time):**
  1. **Balanced Sword** *(e.g., Iron Longsword)*: Crisp 3-hit directional combo, quick recovery, easy parry cancels.
  2. **Greatsword** *(e.g., Stonebreaker Claymore)*: Slower commitment, wider/longer arc, heavy knockback, high **Break** damage.
- **Future Milestones (M4+):** Katana, Dual Swords, Rapier, Magic Swords, plus optional 2-sword combat swapping.

### 6.2 Handcrafted Gear, Upgrades & Lean Loadout
- **Handcrafted Identity:** Unique swords come from bosses, rare monster drops, hidden chests, and blacksmith crafting—never randomized loot spam.
- **Longevity:** Blacksmith upgrades (`+1` to `+5`) and **Weapon Evolution** keep favorite blades viable into later biomes.
- **Loadout Slots:** `1× Sword` + `1× Armor/Outfit` + `3× Accessories/Charms` (build-shaping perks such as stronger parry rewards, shorter dash cooldowns, or extra Break damage).

### 6.3 Active Abilities (`Q`, `E`, `R`, `Shift`)
Every ability is useful standalone and combines two synergy layers:
- **Setup → Payoff:** Apply *Marked*, *Armor Crack*, or *Broken* to amplify follow-up skills.
- **Reactive / Flow:** Cast within the ~1.2s **Flow Window** after a Perfect Parry, Dodge-Counter, or Combo Finisher for an empowered bonus effect.

| Slot | Ability | Energy | Role | Synergy Interaction |
| :---: | :--- | :--- | :--- | :--- |
| **1 (`Q`)** | **Shadow Dash** | Low (20) | Mobility / Setup | Pierces through enemies toward cursor, applying **Marked** (+35% next-ability damage). *Flow (Dodge-Counter):* leaves a slashing echo. |
| **2 (`E`)** | **Shatter Cleave** | Med (35) | Break / Setup | Crescent wave with high **Break** damage; applies **Armor Crack** (+25% damage taken for 5s). |
| **3 (`R`)** | **Phantom Thrust** | Med (35) | Burst / Payoff | Fast piercing lunge; deals critical bonus burst against **Marked**, **Armor Cracked**, or **Broken** foes. *Flow (Parry):* instant zero-windup strike. |
| **4 (`Shift`)** | **Tempest Arc** | High (55) | AoE / Finisher | 360° whirlwind slash knocking back crowds; gains bonus hits/damage per active debuff or **Broken** state. |

---

## 7. Character Progression (Hybrid Model — Milestone 2+)

- **Levels & EXP:** Earned from defeating enemies, bosses, and bounties.
- **3 Assignable Core Stats:**
  - **Vitality (VIT):** Max HP & healing potency.
  - **Might (MGT):** Sword physical damage & Break power.
  - **Spirit (SPR):** Ability damage, Max Spirit Energy & Energy gain.
- **Skill Points + Compact 3-Branch Skill Tree:** *Guard Mastery* (Parry/Break), *Gale Arts* (Dash/Combo/Crit), *Spirit Arts* (Energy/Synergies).
- **Weapon Mastery (Milestone 4):** Unlocks passive perks per weapon archetype as more sword classes enter the game.

---

## 8. Enemies, Bosses, World & Multiplayer Readiness

- **Prototype Enemy Trio:**
  1. *Forest Stalker (Skirmisher)* — telegraphed 2-hit lunge teaching spacing & Perfect Parry.
  2. *Moss Sentinel (Heavy Bruiser)* — slow heavy slam + frontal guard teaching Dodge-Counters & Break.
  3. *Ruin Wisp (Ranged Caster)* — parriable bolts & short teleports teaching positioning & gap closing.
- **Bosses:** Multi-phase duels testing learned mechanics, Break bars, and clearly telegraphed **Climax Attacks** that turn high-risk dodges/parries into huge counter windows.
- **World Structure:** Central hub (**Aetherhaven Sanctuary** with Blacksmith, Sword Master, Bounty Board, NPCs) connecting to 5 handcrafted biomes (*Whispering Wilds*, *Sunken Reliquary*, *Cinderpeak Caldera*, *Frostveil Citadel*, *The Riftscar*).
- **Story & Checkpoints:** Moderate anime-fantasy main storyline + lore items + **Forgiving Shrines** (respawn keeping 100% of EXP, loot, and gear; enemies reset).
- **Future Multiplayer (Milestone 5+):** Strict single-player prototype (zero networking code in M1–M4). Light readiness habits only: track players via `"players"` group, keep input reading separate from actions, and keep weapons/abilities data-driven for future 2–4 player invite-only Host/Client co-op.
