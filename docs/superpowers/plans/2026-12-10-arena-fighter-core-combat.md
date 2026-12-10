# Arena Fighter — Plan 1: Core Combat Prototype

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Godot 4 Android APK, built on GitHub, where one player controls a 2-fighter team (placeholder capsule bodies) against a training dummy team on one phone, with classes, 4 weapons, combos, effects, switch combos, energy, resting heal and KO rules all working.

**Architecture:** All game rules live in plain GDScript classes under `scripts/combat/` with no scene dependencies, so they are unit-tested headless with GUT. Classes and weapons are data (`Resource` files under `data/`). A thin `Fighter` scene and touch-control scene wire input and visuals to those rules. VRoid models, Wi-Fi multiplayer and menus come in later plans.

**Tech Stack:** Godot 4.3 (GDScript), GUT 9.x (unit tests), GitHub Actions with the `barichello/godot-ci:4.3` image for headless tests and Android debug export.

**Spec:** Arena Fighter — Game Design v1 (Claude Doc, https://claude.ai/artifact/1DSoMeTDbxQdW9eyqDvHkd)

## Roadmap (later plans, not in this one)

| Plan | Delivers |
|---|---|
| 2 — Characters | VRoid base body as VRM, ready-made outfits, Mixamo animation sets per weapon replacing capsules |
| 3 — Wi-Fi multiplayer | Host/join over Wi-Fi or hotspot with Godot ENet, 1v1 real opponent replacing the dummy |
| 4 — Fighter builder and menus | Build 2 fighters (class + weapon + outfit), match flow, rematch, 2 arenas |

## Global Constraints

- Android APK, built automatically on GitHub on every push.
- Offline only; no internet services, accounts, shops or payments.
- Match: 1 player vs 1 player, each with 2 fighters; switch any time; a knocked-out fighter is out and you continue with the other; you lose when both are down.
- One fight per match, no time limit.
- Any class may use any weapon. Weapon owns moves and effects; class owns stats and one ability.
- Clothes never change stats.
- Combos are easy: simple button orders, forgiving timing.
- Must run smoothly on mid-range phones (target 60 fps in the test arena).
- Starting numbers below are tuning values, kept in data files, not hard-coded in logic.

## Review Focus

1. **Switching to a knocked-out teammate** — the switch button does nothing and shows no swap; test in Task 6.
2. **Both fighters of both teams going down on the same frame** — the match ends as a draw, not a crash or a random winner; test in Task 6.
3. **Switch pressed in the middle of a combo** — the combo buffer clears and the incoming fighter starts fresh, so no half-combo fires from the wrong weapon; test in Task 4.
4. **An effect expiring at the exact moment a switch-in hit lands** — the bonus applies only if the effect is still active on that frame (duration > 0); test in Task 5.
5. **Energy or health pushed past its limits** (healing a full fighter, gaining energy at max, damage larger than remaining health) — values clamp to 0..max, never negative or over max; tests in Task 3.

---

## File Structure

```
project.godot
export_presets.cfg                      Android debug preset
.github/workflows/build.yml             tests + APK build
addons/gut/                             GUT test framework
scripts/data/class_def.gd               ClassDef resource
scripts/data/weapon_def.gd              WeaponDef resource
data/classes/{tank,long_range,assassin,fighter}.tres
data/weapons/{sword,great_sword,bow,magic_staff}.tres
scripts/combat/stat_bar.gd              StatBar: clamped health/energy value
scripts/combat/combo_reader.gd          ComboReader: button sequence -> combo name
scripts/combat/effects.gd               Effects: active effects on a fighter + switch bonus table
scripts/combat/team.gd                  Team: 2 fighters, switching, resting heal, KO
scripts/combat/match_rules.gd           MatchRules: winner / draw
scenes/fighter/fighter.tscn + fighter.gd       placeholder capsule fighter
scenes/ui/touch_controls.tscn + touch_controls.gd
scenes/arena/test_arena.tscn + test_arena.gd   player team vs dummy team
tests/unit/test_*.gd
```

---

### Task 1: Project skeleton, tests and APK build on GitHub

**Files:**
- Create: `project.godot` (name "Arena Fighter", renderer "mobile", main scene `res://scenes/arena/test_arena.tscn` — an empty Node3D scene for now)
- Create: `addons/gut/` (GUT 9.x, vendored), `.gutconfig.json` (`dirs: ["res://tests/unit"]`, `should_exit: true`)
- Create: `export_presets.cfg` (preset name `Android`, debug, package `com.arenafighter.game`, arm64-v8a)
- Create: `.github/workflows/build.yml`
- Test: `tests/unit/test_smoke.gd`

**Interfaces:**
- Produces: the commands every later task uses —
  tests: `godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json`
  APK: `godot --headless --export-debug "Android" build/arena-fighter.apk`

- [ ] **Step 1:** Write `test_smoke.gd` with `test_true_is_true()` asserting `assert_true(true)`.
- [ ] **Step 2:** Run the test command. Expected: `1 passed`.
- [ ] **Step 3:** Write `build.yml`: on push, in container `barichello/godot-ci:4.3`, run the test command (fail the job on any failure), then the APK command, upload `build/arena-fighter.apk` as artifact `arena-fighter-apk`. Use the image's default debug keystore.
- [ ] **Step 4:** Push. Expected: workflow green, artifact `arena-fighter-apk` downloadable; installing it on a phone opens an empty screen without crashing.
- [ ] **Step 5:** Commit `chore: Godot project, GUT tests and Android build on GitHub`.

### Task 2: Class and weapon data

**Files:**
- Create: `scripts/data/class_def.gd`, `scripts/data/weapon_def.gd`, the 8 `.tres` files
- Test: `tests/unit/test_data.gd`

**Interfaces:**
- Produces:
  - `class_name ClassDef extends Resource` — `id: StringName`, `max_health: float`, `move_speed: float`, `damage_mult: float`, `ability: StringName`
  - `class_name WeaponDef extends Resource` — `id: StringName`, `effect: StringName`, `effect_duration: float`, `attack_damage: float`, `heavy_damage: float`, `special_damage: float`, `range: float`, `combos: Dictionary` (combo name → `Array[StringName]` of inputs)
  - Input names used everywhere: `&"attack"`, `&"heavy"`, `&"heavy_hold"`, `&"special"`, `&"dodge"`, `&"switch"`, `&"fwd"`, `&"back"`

Starting values (tuning, from spec ordering):

| Class | max_health | move_speed | damage_mult | ability |
|---|---|---|---|---|
| tank | 1400 | 3.5 | 1.0 | strong_block |
| long_range | 700 | 7.0 | 1.0 | backflip_escape |
| assassin | 750 | 8.0 | 1.2 | quick_dash |
| fighter | 1000 | 5.5 | 1.0 | combo_heal |

| Weapon | effect | effect_duration (s) | range |
|---|---|---|---|
| sword | cut | 3.0 | 2.0 |
| great_sword | stun | 1.0 | 2.5 |
| bow | slow | 3.0 | 15.0 |
| magic_staff | burn | 3.0 | 12.0 |

Combos, exactly as the spec:
- sword: quick_chain `[attack,attack,attack,attack]`, launcher `[attack,attack,heavy]`, dash_strike `[fwd,fwd,heavy]` (air_chase = `[attack,attack]` only valid right after launcher)
- great_sword: heavy_chain `[attack,attack,attack]`, crusher `[attack,heavy]`, whirlwind `[attack,attack,heavy_hold]`, counter_slam `[dodge,heavy]`
- bow: triple_shot `[attack,attack,attack]`, jump_back_shot `[back,dodge,attack]`, pin_down `[attack,attack,heavy]`, spread_shot `[fwd,heavy]`
- magic_staff: fire_chain `[attack,attack,attack]`, fire_wall `[back,heavy]`, blink_blast `[dodge,attack]`, meteor `[attack,attack,heavy_hold]`

- [ ] **Step 1:** Write tests: `test_tank_has_most_health` (tank.max_health > every other class), `test_great_sword_stun_is_one_second` (== 1.0), `test_every_weapon_has_four_combos` (sword counts quick_chain, launcher, dash_strike, air_chase).
- [ ] **Step 2:** Run tests. Expected: FAIL, resources missing.
- [ ] **Step 3:** Implement the two Resource scripts and the 8 `.tres` files with the values above.
- [ ] **Step 4:** Run tests. Expected: PASS.
- [ ] **Step 5:** Commit `feat: class and weapon data`.

### Task 3: StatBar (health and energy)

**Files:** Create `scripts/combat/stat_bar.gd`; Test `tests/unit/test_stat_bar.gd`

**Interfaces:**
- Produces: `class_name StatBar extends RefCounted` — `_init(max_value: float, start: float)`, `value: float`, `max_value: float`, `add(amount: float) -> void`, `remove(amount: float) -> void`, `is_empty() -> bool`, `is_full() -> bool`, `signal emptied`
- Energy rules (constants in `stat_bar.gd` consumers, used by Task 6): `ENERGY_MAX = 100`, `ENERGY_ON_HIT_DEALT = 8`, `ENERGY_ON_HIT_TAKEN = 5`, Special costs 100.

- [ ] **Step 1:** Tests: `test_remove_more_than_value_clamps_to_zero`, `test_add_past_max_clamps_to_max`, `test_emptied_signal_fires_once` (remove twice past zero → signal count 1).
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5:** Commit `feat: clamped stat bar for health and energy`.

### Task 4: ComboReader

**Files:** Create `scripts/combat/combo_reader.gd`; Test `tests/unit/test_combo_reader.gd`

**Interfaces:**
- Consumes: `WeaponDef.combos`, input names from Task 2.
- Produces: `class_name ComboReader extends RefCounted` — `_init(weapon: WeaponDef)`, `push(input: StringName, time: float) -> StringName` (returns the combo name completed by this input, or `&""`), `clear() -> void`. `INPUT_WINDOW := 0.6` seconds between inputs (forgiving). Longest matching combo wins; `air_chase` only matches if the previous completed combo was `launcher` within the window.

- [ ] **Step 1:** Tests: `test_sword_launcher` (attack@0, attack@0.3, heavy@0.6 → `launcher`), `test_slow_inputs_reset` (attack@0, attack@1.0, heavy@1.2 → not launcher), `test_clear_drops_half_combo` (attack, attack, `clear()`, heavy → `&""`) — Review Focus 3, `test_air_chase_only_after_launcher`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement: keep a buffer of (input, time); drop it when the gap exceeds `INPUT_WINDOW`; after each push, check combos whose input list is a suffix of the buffer.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5:** Commit `feat: forgiving combo input reader`.

### Task 5: Effects and switch-combo bonuses

**Files:** Create `scripts/combat/effects.gd`; Test `tests/unit/test_effects.gd`

**Interfaces:**
- Produces: `class_name Effects extends RefCounted` — `apply(effect: StringName, duration: float) -> void`, `tick(delta: float) -> void`, `has(effect: StringName) -> bool` (true only while remaining > 0), `static switch_bonus(effect_on_target: StringName, incoming_weapon: StringName) -> StringName`
- Bonus table (spec): `slow`+`great_sword` → `&"slowed_crush"` (×1.5 damage), `stun`+`magic_staff` → `&"double_burn"` (burn damage ×2), `burn`+`sword` → `&"explosion"` (+150 damage), `cut`+`bow` → `&"critical_shot"` (×2 damage). Any other pair → `&""`.
- Effect behavior consumed by Task 7: cut 20 dmg/s, burn 30 dmg/s, slow = move_speed ×0.5, stun = no actions.

- [ ] **Step 1:** Tests: `test_bonus_table_matches_spec` (all 4 pairs + one non-pair), `test_effect_expires_after_duration`, `test_bonus_needs_effect_still_active` (apply slow 1.0, tick 1.0, `has(&"slow")` false) — Review Focus 4.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5:** Commit `feat: weapon effects and switch combo bonuses`.

### Task 6: Team and match rules

**Files:** Create `scripts/combat/team.gd`, `scripts/combat/match_rules.gd`; Test `tests/unit/test_team.gd`, `tests/unit/test_match_rules.gd`

**Interfaces:**
- Consumes: `StatBar`, `ClassDef`, `WeaponDef`.
- Produces:
  - `class_name TeamMember extends RefCounted` — `class_def: ClassDef`, `weapon: WeaponDef`, `health: StatBar`, `is_out() -> bool`
  - `class_name Team extends RefCounted` — `_init(a: TeamMember, b: TeamMember)`, `active: TeamMember`, `energy: StatBar` (shared per player, max 100), `try_switch() -> bool`, `tick(delta: float) -> void`, `on_member_out(member: TeamMember) -> void`, `is_defeated() -> bool`. `SWITCH_COOLDOWN := 1.0` s. `REST_HEAL_PER_SEC := 0.02 * max_health`, capped so resting never raises health above 25% more than when it left (cap stored on switch-out).
  - `class_name MatchRules extends RefCounted` — `static result(a: Team, b: Team) -> StringName` returning `&"ongoing"`, `&"a_wins"`, `&"b_wins"`, `&"draw"`.

- [ ] **Step 1:** Tests: `test_switch_swaps_active`, `test_switch_on_cooldown_fails`, `test_cannot_switch_to_knocked_out_teammate` (Review Focus 1), `test_active_out_brings_in_other`, `test_resting_member_heals_and_cap_holds`, `test_defeated_only_when_both_out`, `test_double_ko_same_frame_is_draw` (Review Focus 2).
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. Draw rule is a builder call (spec is silent): both teams defeated in the same tick → `draw`.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5:** Commit `feat: two-fighter teams, switching, resting heal and match result`.

### Task 7: Playable test arena on the phone

**Files:**
- Create: `scenes/fighter/fighter.tscn` + `fighter.gd` (CharacterBody3D, capsule mesh tinted by weapon, hitbox `Area3D`)
- Create: `scenes/ui/touch_controls.tscn` + `touch_controls.gd` (left virtual joystick; right buttons Attack, Heavy, Special, Dodge, Switch, laid out as in the spec; health and energy bars for both teams)
- Create: `scenes/arena/test_arena.tscn` + `test_arena.gd` (flat floor 30×30 m, fixed side camera)
- Test: `tests/unit/test_fighter_actions.gd`

**Interfaces:**
- Consumes: everything above.
- Produces: `Fighter.perform(action: StringName) -> void`, `Fighter.take_hit(damage: float, effect: StringName, duration: float, attacker_weapon: StringName, is_switch_in: bool) -> void`, `signal hit_landed(damage: float)`; `TouchControls` emits `signal input_pressed(input: StringName)` and `signal move(vector: Vector2)`.
- Test arena setup: player team = fighter/sword + long_range/bow; dummy team = tank/great_sword + assassin/magic_staff standing still. A "Reset" button restarts. Special allowed only when energy is full.

- [ ] **Step 1:** Tests: `test_special_needs_full_energy`, `test_stunned_fighter_ignores_actions`, `test_switch_in_hit_on_slowed_target_applies_bonus` (bow hit → switch → great_sword hit deals ×1.5).
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement the three scenes; damage = weapon damage × class `damage_mult` × bonus.
- [ ] **Step 4:** Run tests. Expected: PASS. Push; download the APK from GitHub and install it on a phone.
- [ ] **Step 5:** Manual check on the phone: joystick moves; each button works; Sword launcher combo lifts the dummy; Bow hit then Switch shows the bonus; knocking out a dummy fighter brings in its partner; knocking out both shows "You win"; game holds about 60 fps.
- [ ] **Step 6:** Commit `feat: playable test arena with touch controls`.
