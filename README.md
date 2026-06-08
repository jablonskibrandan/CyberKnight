# Arcane Reaver — Godot Phase 3 Complete Template

This is a Godot 4 project set up for the sword-wizard / Gunstar Heroes-inspired action roguelite prototype.

Implemented through Phase 3 only:

## Phase 1 — Movement
- Run/jump
- Coyote time
- Jump buffering
- Dash
- Wall slide / wall jump
- Camera smoothing, shake, zoom pulse hooks

## Phase 2 — Combat
- Health component
- Mana component
- HUD
- Melee slash
- 8-direction spell shooting
- Basic projectile
- Basic enemy health / hurtbox / death
- Simple enemy patrol/chase/stop-distance behavior

## Phase 3 — Tether Prototype
- `E` grapple to blue anchor points
- Arcade swing around grapple anchors
- Momentum-preserving grapple release
- `Q` enemy pull with cooldown
- Tether line auto-wiring and rendering
- Enemy pull stops enemies at melee distance

## Controls
- A/D: move
- W/S: aim/reel while grappling
- Arrow keys: aim
- Space: jump / wall jump
- Shift: dash
- J or left mouse: sword slash
- K or right mouse: cast spell
- E: grapple / arcade swing to anchor
- Q: enemy pull

## Important scene notes
- Main scene: `res://scenes/rooms/TestArena.tscn`
- Player scene: `res://scenes/player/Player.tscn`
- Tether code: `res://scripts/tether/TetherComponent.gd`
- Future-phase placeholders are organized in `assets/`, `data/`, and `scenes/future_placeholders/`.

## Future phases intentionally NOT implemented
The following are only represented by placeholder assets/data:
- spell fusion system
- two active spell slots
- projectile reflection/absorption
- progression tree implementation
- relic system
- bosses
- advanced enemy patterns


## Patch Notes - Archer + Projectile Tether

- Fixed SkeletonArcher Hurtbox collision setup so player melee hitboxes can damage it.
- Added projectile tethering to `TetherComponent.gd`.
- Combat tether input checks projectile targets first, then falls back to enemy pull.
- `ArcProjectile.gd` now supports `reflect_toward(target_position)` and `absorb()`.
- Enemy projectiles are added to the `tetherable_projectiles` group automatically.
- Reflected projectiles retarget enemy hurtboxes and reward mana.

Controls note:
- `E` = grapple anchor
- `Q` / `enemy_pull` action = projectile tether first, enemy pull second


## Latest patched systems
- Grapple now uses an arcade swing after pulling toward an anchor.
- Combat tether no longer reflects projectiles; it pulls enemies only.
- Ground enemies can perform a close-range swing/damage attack.
- Player can receive damage through PlayerController.take_damage().
- Bombs now show a visible explosion radius briefly before despawning.
