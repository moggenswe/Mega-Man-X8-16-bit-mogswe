# ESA Winter bonus: play the boss gauntlet as a Maverick

Status: step 1, the Rooster test, is built and waits for the runner to play it
(see "Playing the Rooster test"). Steps 2-4 are not started.
Facts marked (code) come from reading the source, not from playing.

## The idea
After the any% run is finished, the runner fights all 8 Mavericks one at a
time, playing as a Maverick chosen by the audience.

- Goal: if the donation goal is reached before the run ends, it happens.
  $250 is a placeholder; the amount is settled with ESA.
- Every donation is also a vote. Goal and vote open before the run starts and
  close when the run timer stops. ESA must confirm a goal + vote is possible.
- Time: 5 minutes is on the table with ESA; the runner estimates about 10 to spare.

## Choices for the audience
Most viewers will not know this game, so sell what each character does:

| Vote | Pitch |
|---|---|
| Fire Rooster | A rooster that sets everything on fire |
| Missile Panda | A panda with rockets and grenades |
| Laser Sunflower | A teleporting sunflower with lasers |

Yeti is the reserve: its attacks depend least on the player's position (code).

Host script: "Should our runner become a fire-breathing rooster, a panda with
rockets, or a teleporting laser sunflower? Hit $250 before the run ends and
they'll fight all eight bosses as the winner. Every donation is a vote!"

## Rules
- Separate bonus build. Never touch the build or branch used for the run.
- No live internet dependency. The winner is picked by menu or hotkey.
- Retries, plus a skip key.
- Skip boss intros, dialogue and long death scenes.
- Not wanted: one-hit-kill challenge, 8 bosses at once (already in the normal
  route), a new secret boss.

## Approaches considered
1. **X underneath, Maverick on top (chosen).** Keep X's movement, collision and
   health; hide X's sprite, show the Maverick, put its attacks on buttons.
   Movement stays familiar. Some animations will look improvised.
2. Steer the real boss scene. Looks right when attacking, but bosses are built
   for AI and have no movement controls.
3. X with only a Maverick skin. Cheapest, but does not deliver the promise.

## What the code says
Paths are under `src/Actors/` unless noted.

- **No walk animations** for Rooster, Panda or Sunflower (checked by loading the
  scenes in Godot). Rooster has `idle`, `jump`, `jump_backwards`, `land`. Use a
  hop or a sliding `idle` for walking.
- Attacks extend `AttackAbility`, run in numbered stages, and turn towards
  `GameManager.get_player_position()`. As a player they must follow the facing
  direction instead.
- `DamageOnTouch` has an exported `damage_group`, default `"Player"`. Player
  versions must hit enemies. Check each projectile and `MeleeEnemyAttack.gd` too.
- All three have 160 HP. Rooster: `Bosses/BurnRooster/Rooster.tscn`.
- Rooster's attacks: `FireCombo` (kicks + projectile), `FireKnee` (rising knee,
  600 px/s), `FireRicochet` (bouncing flying kick), `FireWalls` (desperation).
- Sunflower's `OpticTeleport` turns off damage while it is gone, so it works as a
  dodge. `OpticGun` sweeps the arena; `OpticShield` shoots a bouncing orb.
- Panda's desperation (`BambooSlash`) makes 4 waves of 3 slashes, each placed
  where the player stands when it appears.
- `Bosses/BossDeath` starts an end-of-stage cutscene, sends LiveSplit commands
  and can save weapons. The gauntlet needs its own short version.

## Desperation attacks
- **Used by the player:** once per boss, fixed damage of about 25% of boss
  health, the same for all three choices.
- **Used by bosses:** no desperation attack may kill from full health. Give the
  player a hitbox smaller than the sprite and extra health. If Panda's slashes
  are still unfair: longer warning, fewer waves, or off.

## Build order
1. **Rooster against one boss.** Movement, two attacks (suggest `FireKnee` and
   the `FireCombo` low kick with projectile) and the special. The opponent can
   be Panda, who is first in the route.
   Done when: Rooster can move, jump, hit, be hit, win, lose and retry.
   Then the runner plays it and decides if it is fun.
2. All 8 bosses in a row. Measure the time; about 37 s per boss fits 5 minutes.
   If too long: more player damage, or 4 bosses.
3. Panda and Sunflower.
4. Vote image or short clip, and the pitch to ESA. Do not submit before step 1
   has been played.

## Playing the Rooster test
Open `src/Gauntlet/RoosterArena.tscn` in Godot 3.5.3 and press F6.

To make a build: Project > Export, preset "Rooster test (Windows)". It opens straight
into the fight and has its own save folder, apart from the normal game. The preset
"Windows Desktop" still makes the normal game.

| Controller | Default key | Does |
|---|---|---|
| A | S | Jump |
| X | D | Low kick and a fire projectile: 6 + 6 damage |
| L2 | F | Knee: 12 damage, passes unharmed through the boss |
| R2 | A | Dash |
| Select | Z | Fire walls: 25% of boss health, once per boss |
| Start | Enter | Pause; after the fight: retry |

The controller buttons are set in `src/Gauntlet/PadButtons.gd`, only apply during the
fight, and replace any controller bindings from the options menu there.

Moving, jumping, dashing and wall jumping are X's. Rooster has 32 health (Panda 160).
Bosses' desperation attacks do half damage: without that, Panda's slashes killed a
player who stood still at full health. With it, 8 health is left.

All numbers can be changed in the Inspector: damage and speed in
`RoosterPlayer.tscn` and `RoosterFireShot.tscn`, desperation protection in
`RoosterArena.tscn`. Saving works as in the normal
game: at the first start, and by the options and controls menus. With F6 that is the normal
game's save folder, so change controls in the normal game, not in the arena.

Tests: `src/Gauntlet/tests/run.sh /path/to/Godot_v3.5.3`
(the normal engine, not the headless one). A simple button-pressing
bot beats Panda in about 15 s, so the numbers may be too kind.

## Working setup
- Godot **3.5.3** (GDScript, 60 Hz physics). In the cloud: download it from the
  `godotengine/godot` GitHub releases, x11 with `xvfb-run` for tests and
  screenshots, headless for exporting.
- Work in the `esa-maverick` branch only. Never push to `main`.
- Exporting a Windows .exe from the cloud works, but it has not been run on Windows.

## Open questions
- Final goal amount and minutes (ESA).
- Exact damage, health and hitbox size (decided by playing).
- Arena: one fixed arena for all bosses, or each boss's own room?
  Suggestion: one arena, to avoid loading times.
