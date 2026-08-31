# 1HP Challenge Mod

This branch (`1hp-challenge`) is a standalone challenge build, **not** intended to
merge into `main` or `experimental`. It is branched from `experimental`, so it
carries all of that branch's fixes plus the changes below.

X is permanently locked to a single hit point. Anything that touches you kills
you. Every gate is guarded by `GameManager.ONE_HP_MODE` (always `true` on this
branch) so the whole mod is greppable and the diff back to `experimental` stays
readable.

## Rules

1. **X always has exactly 1 HP.** `Player.tscn`'s `max_health` is `1.0` instead
   of `16.0`.
2. **X can never regain health, by any means.**
3. **Heart containers are still collectable** — they save, they count toward
   100%, and they still unlock `COLLECTALLHEARTS` — but they grant nothing.
4. **Subtanks are still collectable** — they save and still unlock
   `COLLECTALLSUBTANKS` — but they are never activated, so they cannot fill or
   be used, and their UI is hidden.

**Ride Armor and the Ride Chaser keep their normal health.** Only X is affected.

## Changes

### Health can never be regained
Four separate paths could restore HP; all four are closed.

- **`src/Actors/Player.gd` — `recover_health()`** returns immediately. This is
  the choke point that health drops, subtanks and heart grants all funnel
  through.
- **`src/Actors/Modules/LifeSteal.gd` — `heal()`** returns immediately. This is
  the one path that writes `current_health` directly instead of calling
  `recover_health()`, so it needs its own gate — it covers the lifesteal armor
  and the X-Drive `heal_all_at_once` burst.
- **`src/Objects/PickUp.gd` — `do_heal()` and `add_health_to_subtank()`** zero
  `amount_to_heal` and return, so a health drop plays out its normal
  unpause/despawn sequence without healing and without routing overflow into a
  subtank. `AmmoPickup` and `ExtraLife` override `process_effect()` and never
  reach these two methods, so **ammo and 1-ups are unaffected**.
- **`Damage.gd` — last-chance death protection** needed no change: it requires
  `current_health > 3`, so at 1 HP it is already unreachable. The full-subtank
  death protection that feeds it is unreachable for the same reason.

### Heart containers: collectable, inert
- **`src/Objects/LifeUp.gd`** (in-level pickup) no longer runs
  `max_health += 1` / `recover_health(1)`. The savedata write, the achievement
  check and the whole tick/jingle/unpause sequence are untouched, so collecting
  a heart looks and sounds exactly as it always did.
- **`src/Actors/Player.gd` — `equip_heart()`** returns immediately. This is the
  savedata path (`GameManager.add_collectibles_to_player`), without which an
  existing save carrying hearts would grant max HP on every stage load.

### Subtanks: collectable, disabled
- **`src/Scripts/GameManager.gd` — `_ready()`** forces `equip_hearts` and
  `equip_subtanks` to `false`. The existing `has_equip_exception()` logic then
  skips both on load, which is the same mechanism the stage-select toggles
  already used.
- **`src/Objects/Pickups/SubTank.gd`** still collects, saves and fires its
  achievement, but skips `equip_subtank()`. An inactive tank is skipped by
  `SubtankManager.add_health()`, so it can neither fill nor be used.
- **`src/Options/Pause.gd`** needed no change — `set_usable_subtanks()` already
  hides every slot when `equip_subtanks` is false.
- **`src/StageSelect/armor_setup/heart_enabler.gd`** and
  **`subtank_enabler.gd`** are hidden and their toggles refuse to flip the
  flags back on. Without this the player could re-enable both from the stage
  select screen. Hiding matches how these buttons already behave when nothing
  is owned, so stage-select navigation is unchanged.

### HUD: the health bar is one segment high
Both bars are pre-sized in their scenes for a fully-upgraded 32 HP:
`hp_fill.png` is 6x63 and `bar_fill.png` is 64x5, each at `max_value = 32`,
i.e. **2px per HP**, with the NinePatch frame growing around them as hearts are
collected.

The important detail is that `TextureProgress` draws `texture_progress` at its
**native size** — `draw_texture_rect_region()` with the destination rect equal
to the source region — rather than stretching it to the control's rect. So the
gauges must be left exactly as their scenes define them:

- Resizing the gauge control does nothing to the drawn bar.
- Lowering `max_value` to the actual max makes the fill ratio 1.0, which draws
  the **full 63px bar** on top of the correctly shrunk frame.

Only the frame is resized, and the existing 2px-per-HP scale then lines the
fill up inside it:

- **`src/Levels/HUD.gd`** sizes the frame to `21 + max_health * 2` with its
  bottom edge pinned at y = 108. At 1 HP that is a 23px frame at y = 85, whose
  interior is y 89–91; the gauge draws `63 * (1/32)` = 1.97px at y 89.03–91.
  Also added a `player_bar_sized` guard so the first sizing after a stage load
  doesn't fire the "you gained a heart" blink.
- **`src/Options/lifebar.gd`** (pause menu) got the equivalent horizontal fix:
  a `7 + max_health * 2` frame, 9px wide at 1 HP. Its original resize only
  handled *growth* (`s > 0`), so a below-default max health was never handled
  at all.

### Permanent low-health state suppressed
- **`Actor.gd` — `is_low_health()`** returns `false` when `max_health <= 1`.
  The formula is `current_health - 1 < max_health / 4`, which at 1/1 evaluates
  to `0 < 0.25` — permanently true. Left alone it would pin X in the red alert
  shader and the hunched "weak" idle pose for the entire run. At 1 HP you are
  always at full health. Rides (`max_health` 32) are untouched by this branch.

### Version
`GameManager.version` gains a `- 1HP CHALLENGE` suffix so the title screen and
main menu identify the build, and runs are distinguishable from normal ones.

## Known consequences

- Any scripted forced-damage moment is an unavoidable death. That is inherent
  to a 1 HP run, not a bug.
- Health drops still spawn from enemies. They are collectable and inert, and
  despawn normally.
