# Rogwarts

A Roblox wizard-army runner prototype built with Luau, Roblox Studio, Rojo, and Git.

## Project goals

- A fixed-forward player position: the runway, gates, enemies, barricades, and pickups scroll toward the player.
- Left/right-only steering; forward, backward, and jump inputs are disabled.
- Wizard followers that form an expanding army.
- Recruitment and multiplier gates.
- Persistent coin, Wand Power, and Starting Army upgrades (Roblox DataStore).
- Goblin waves, straight-ahead wizard volleys, level portals, and coin rewards.
- Responsive HUD styling and on-screen left/right steering controls for touch devices.
- Server-authoritative combat, rewards, and upgrade purchases.

The game currently builds its runway, gates, wizard followers, goblins, and portal from original placeholder geometry and generic wizard-fantasy terminology. Add only assets you have permission to use before publishing.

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

For persistent upgrade testing in Studio, publish the experience and enable **Game Settings → Security → Enable Studio Access to API Services**. Without that setting, DataStore reads and writes may fail; the run can still be tested, but persistence cannot be verified.
