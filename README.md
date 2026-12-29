# Hogwarts

A Roblox wizard-army runner prototype built with Luau, Roblox Studio, Rojo, and Git.

## Project goals

- Automatic forward movement through an obstacle course.
- Player-controlled left/right steering.
- Wizard followers that form an army.
- Recruitment and multiplier gates.
- Automatic spell combat against enemy groups.
- Server-authoritative gameplay so multiplayer can be added without rewriting the core systems.

The initial prototype uses original placeholder geometry and generic wizard-fantasy terminology. Add only assets you have permission to use before publishing.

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
