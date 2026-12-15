# Project Bladebound — Visual Style & Art Direction Guide

> **Official Direction:** **Option B + A Hybrid — 2D Stylized Semi-Realistic Dark Fantasy**  
> **Approved Decision:** `DEC-020` (revising `DEC-001`'s long-term pixel-art target)  
> **Scope Rule:** Apply visual upgrades incrementally across future stages. **Never** modify existing combat mechanics, collision/hitbox shapes, navigation paths, or combat timings during visual passes.

---

## 1. Core Aesthetic Pillars

1. **Semi-Realistic Stylized Characters (Option B):**
   - Clean, deliberate dark ink outlines framing recognizable anime-fantasy hero/enemy proportions, cloaks, armor plates, and poses.
   - Crisp **2-tone cel-shaded shadows** (lit base + cool ambient shadow band + optional sharp rim highlight) for instant combat readability in top-down motion.
2. **Atmospheric Hand-Painted Environments (Option A):**
   - Low-saturation, painterly stone ruins, moss-grown flagstones, dark timber, and subtle environmental mist/lighting that ground characters and keep high-contrast combat FX unmistakable.
3. **Distinct Weapon Silhouettes:**
   - Every weapon archetype reads immediately in idle stances and mid-swing arcs:
     - **Balanced Sword (*Iron Longsword*):** Sleek forged steel silhouette with crisp cool-silver/frost trails.
     - **Greatsword (*Stonebreaker Claymore*):** Broad notched steel silhouette, tarnished bronze crossguard, wide amber-gold cleave arcs.
4. **Dramatic Semantic Combat VFX:**
   - High-clarity **Cyan**, **Gold/Amber**, **Crimson**, and **Violet** slash ribbons, sparks, parries, and status indicators that remain readable even in busy fights.
5. **Minimalist Premium Dark Obsidian HUD:**
   - Clean obsidian glass/slate panels (`90%` opacity) framed with sharp `1px` brushed-steel and tarnished-gold trims, reserving corner space cleanly so the central battlefield stays unobstructed.

---

## 2. Canonical Color & Semantic Palette Tokens

Use these consistent palette tokens across scenes, shaders, particles, and HUD widgets:

| Role | Usage | Hex | Godot `Color` |
| :--- | :--- | :--- | :--- |
| **Abyss Backdrop** | Outer void / deep frame dark | `#14161F` | `Color(0.078, 0.086, 0.122, 1.0)` |
| **Weathered Slate** | Playable floor stone / shadowed ruins | `#2A2F3C` | `Color(0.165, 0.184, 0.235, 1.0)` |
| **Mossy Courtyards** | Lit floor accents & raised stone trim | `#4F586E` | `Color(0.310, 0.345, 0.430, 1.0)` |
| **Obsidian HUD Panel** | HUD/UI panel background (`88–90%` alpha) | `#12141FE0` | `Color(0.070, 0.080, 0.120, 0.88)` |
| **Brushed Steel Trim** | Inactive frames, steel blades, Balanced Sword accent | `#73EAEF` / `#D6DBE6` | `Color(0.450, 0.920, 1.000, 1.0)` / `Color(0.84, 0.86, 0.90, 1.0)` |
| **Tarnished Gold** | Parry clash, Flow Parry, Greatsword accent, UI highlights | `#FADC59` | `Color(0.980, 0.863, 0.349, 1.0)` |
| **Molten Amber** | Break meter buildup, `BROKEN` shatter, Greatsword arcs | `#FAB838` | `Color(0.980, 0.720, 0.220, 1.0)` |
| **Arcane Cyan** | Spirit Energy, Dash / Dodge-Counter, Frost-steel slash trails | `#6BF0FF` | `Color(0.420, 0.940, 1.000, 1.0)` |
| **Vital Crimson** | Enemy HP, HP critical alerts, hostile attack danger glint | `#EB474D` | `Color(0.920, 0.280, 0.300, 1.0)` |
| **Umbral Violet** | *Shadow Dash* (`Q`), `Marked` diamond, *Shadow Echo* phantom | `#C270FF` | `Color(0.760, 0.440, 1.000, 1.0)` |

---

## 3. Godot 4 Architecture & Non-Disruption Rules

### 3.1 Strict `Visuals` Isolation (Zero Combat Risk)
Every gameplay entity (`Player`, `ForestStalker`, `TrainingDummy`, `TestArena`, future enemies/bosses) keeps all artwork strictly inside its `Visuals` (`Node2D`) hierarchy:
- **Never** resize, rotate, or re-layer `CollisionShape2D`, `Hitbox`, `Hurtbox`, or `NavigationAgent2D` nodes to fit sprite changes.
- **Never** alter `AnimationPlayer` `disabled` collision keyframe times or hitstop/cooldown timings during a visual pass—only upgrade visual tracks/shaders inside `Visuals`.
- All new VFX and HUD styling listen strictly to `EventBus` and `WeaponData` resources.

### 3.2 Solo-Developer Godot 4 Performance Standards
- **Frame Target:** Keep prototype and full biomes running smoothly at **60–120 FPS** on mid-range PCs without shader bottlenecks.
- **2D Lighting Budget:** Use one subtle `CanvasModulate` per biome/arena for dark-fantasy mood paired with **at most 8 active `PointLight2D` sources** on screen (prefer unshadowed soft radial `GradientTexture2D` lights for torches, abilities, and Break flashes; reserve shadow-casting lights for dramatic biome pillars/braziers only).
- **Textures & Memory:** Export high-res hand-painted/inked textures with clean power-of-two/atlas sizes, share reusable `StyleBox` / `Theme` resources across HUD panels (`res://assets/themes/` in Visual Phase V1+), and keep `CPUParticles2D` bursts short-lived and self-freeing (`finished.connect(queue_free)`).

### 3.3 Deferred HD Display Pipeline Migration (Planned for Visual Phase V1.1)
- During `Stage 7A`, `project.godot` keeps `DEC-009` (`640×360` viewport, `Nearest` filtering) completely untouched so existing scenes render consistently.
- Once **Visual Phase V1** begins on its dedicated `visual-phase-v1-dark-fantasy` branch (after Stage 7A PR #4 merges), **Step V1.1** will test and verify the display migration first before replacing any art:
  - Set Base Viewport to `1280 × 720` (`canvas_items` stretch, `keep` aspect) and Default Texture Filter to `Linear` (or `Linear Mipmap`).
  - Set `PlayerCamera.zoom = Vector2(2.0, 2.0)` so world distances, camera framing, movement speeds, and reach percentages remain **1:1 identical** to the `640×360` prototype!

---

## 4. Approved Incremental Rollout Plan (`Visual Phase V1` & Beyond)

Visual upgrades apply strictly step-by-step on dedicated branches after gameplay milestones stabilize—never replacing everything all at once:

1. **Stage 7A (Current):** Style guide locked (`Proposal 2 + Proposal 3 transient combat light flashes`). Zero unrequested visual rewrites.
2. **Visual Phase V1 — Core Dark-Fantasy Upgrade (`visual-phase-v1-dark-fantasy` branch, After Stage 7A Merge):**
   - **Step V1.1 — HD Display & Camera Parity Check:** Switch viewport to `1280×720` (`canvas_items`, `Linear`) + `PlayerCamera.zoom = Vector2(2, 2)` and verify 100% gameplay, framing, and regression parity before any art changes.
   - **Step V1.2 — Hand-Painted Mossy Ruins (`TestArena/Visuals`):** Painted dark stone courtyard floor & inlaid center rune circle, cracked stone pillars with soft grounded shadows, `CanvasModulate` twilight mood, warm flickering corner iron braziers (`PointLight2D`), and drifting dust motes (zero collider or `NavigationRegion2D` changes).
   - **Step V1.3 — Inked Semi-Realistic Character & Weapon Sprites (`Visuals/`):** Crisp ink-outlined 2-tone cel sprites for Player, *Iron Longsword*, *Stonebreaker Claymore* (wired cleanly via `WeaponData`), *Forest Stalker* (with glowing golden eyes and glowing violet `Marked` diamond), and rope-bound *Training Dummy* (zero hitbox/hurtbox/timing changes).
   - **Step V1.4 — Obsidian/Steel/Gold HUD, Slash Shaders & Transient Combat Light Flashes:** Shared dark obsidian HUD `Theme` + crisp ability/weapon icons, calligraphic glowing slash trails, **golden Perfect Parry flashes**, **amber `BROKEN` shatter bursts**, and **violet Shadow Dash / Shadow Echo effects**.
3. **Visual Phase V2+ — Future Stages & Biomes (Stage 7B / Stage 8 / M2–M3):**
   - Apply the same Option B + A Hybrid standards cleanly to Stage 7B abilities/enemies (*Moss Sentinel*, *Ruin Wisp*), Stage 8 Boss & Forgiving Shrines, and Milestone 2–3 biomes.
