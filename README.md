# Rogwarts

Walk freely in Starfall Courtyard. Follow the glowing arrows to start a private three-lane run. Steer with A/D, arrow keys, gamepad stick or D-pad, or hold the touch arrows. Spells always travel straight ahead.

- Gate rows span one, two or three lanes. Fire into positive gates and multipliers to grow them. Shooting a negative gate makes it more negative. In a three-gate row the higher signed values occupy more space. The center of the formation selects the gate. At the exact seam the right gate wins.
- Break wooden and stone walls for gold. Every occupied lane matters. Remaining wall health costs units in its path, even if the squad center is in a clear lane. Nearby goblins and guards steer toward the squad. A goblin takes one unit per hit and a guard takes two. Sidestep during their wind-up to dodge.
- The bridge stops for the ogre and the Warden. When their shield drops, keep firing down their lane. Both stand still and cast at the red lane. Move the squad out of the warning area to avoid losses. Defeating the ogre resumes the run. Killing the Warden immediately clears the level and rewards the final gem.
- Sunpass, Briar Hollow and Frostspire rotate. Each level has a repeatable route with different encounters, gate placement and safe lanes. Speed, enemy health, armor density and boss damage increase as you progress. From level three, every third boss attack covers two lanes.
- Keep earned gold even after a defeat or early return. Use the courtyard stations to buy Wand Power (+2 damage), Casting Speed (+7.5% of base rate), and Gold per Kill (+3 for regular enemies). The Star Chest grants 100 gold every ten minutes.
- Up to 36 visible echoes represent up to 250 units. Extra units contribute damage through those echoes. Each visible unit uses a local copy of the player rig, including clothing and accessories. Scripts and equipped tools are stripped before the rig enters the scene.
- Each first crossing of 25%, 50%, 75% and 100% awards one gem per level. Buy extra starting mages with gems. Defeat freezes the runway. Press Try Again to return to the courtyard, then walk across the checkered line when ready.
- A Sunfire rune doubles damage for 108 studs. Line up with the crystal to collect it. The gold chevron marks which lane the squad will enter.

## Gameplay reference

The supplied recording informed these design choices. Times refer to the edited clip, so they are not real-time tuning measurements.

| Clip time | Observation | Rogwarts implementation |
| --- | --- | --- |
| 00:08–00:10 | Three adjacent gates change under fire | Signed values and a highlighted lane |
| 00:18–00:20 | Players move among upgrade boards | Four proximity stations with per-player prices |
| 00:43–00:47 | Breaking cover exposes a multiplier that rises above one | First-hit collision, two-decimal multipliers and optional Sunfire |
| 00:54–00:58 | Large enemies among smaller waves, then a gap between obstacles | Mid-course ogre, guards and a clear path around stone |
| 01:02 | Partial run with a reward and best distance | One Try Again button returns the player to camp |

## Requirements

- Roblox Studio
- [Rokit](https://github.com/rojo-rbx/rokit)
- Rojo 7 (installed through the repository's `rokit.toml`)

## Setup

1. Clone this repository.
2. Open PowerShell in the repository root.
3. Run `rokit install`.
4. Run `rojo serve`.
5. Open a place in Roblox Studio.
6. Select the Rojo plugin and connect to the local server (normally `localhost:34872`).

## Development

- `src/server`: authoritative server systems.
- `src/client`: player input and client presentation.
- `src/shared`: shared configuration and utilities.
- `default.project.json`: Rojo project mapping.

Use Roblox Studio's Play test after connecting Rojo. Commit source changes through Git.

## Verification

Run `lua tests/run.lua`, `lua tests/session.lua`, and `lua tests/client.lua` from the repository root with Lua 5.3 or newer. These exercise the real simulation, server bootstrap with two simulated players, and client presentation with mock services.

For Studio testing, start a server with two clients. Check free movement and visibility in the courtyard, staggered entries, independent combat and gold, reset during a run, exit, and re-entry. Check touch controls and camera framing in device emulation. Test R6 and R15 outfits, including layered clothing. Confirm each clone swings its legs while moving and casts while stationary. Confirm the bridge stops at each giant while shots and steering remain active. Verify that the last hit on the Warden opens the results immediately. After defeat check that the results screen stays in place until Try Again returns you to the courtyard. A successful run should advance only its owner's level.

Unpublished Studio sessions skip cloud storage. For persistence testing use a separate published test experience with Studio API Services enabled. Existing v1 profiles keep their coins and upgrades. Level defaults to 1 for earlier profiles. Failed reads disable saving for that session. Saves run every minute, at departure and at shutdown.
