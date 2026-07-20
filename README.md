# 🌸 Petal Blaster

A flappy-bird-style shoot-'em-up made in [PICO-8](https://www.lexaloffle.com/pico-8.php) by Sanvitha Vallem.

Pilot your ship through scrolling flower-covered walls, blast the cracked ones open, and fend off wave-riding enemies that shoot back — all while gravity constantly pulls you down.

![Title screen](screenshots/title.png)

## How to Play

| Action | Keys |
|--------|------|
| Thrust (fly up) | `Z`, `↑`, or `←` |
| Shoot | `X` or `→` |
| Start / Restart | `X` or `Z` |

- You start with **3 lives**. Colliding with a wall or enemy costs a life (with a brief invincibility window and screen shake).
- **Cracked walls** can be destroyed with 2 hits (+25 points). Solid walls are indestructible — fly through the gap!
- **Enemies** bob in sine waves and fire aimed bullets at you (+10 points per kill).
- Score trickles up over time, and difficulty ramps the longer you survive: faster walls, tighter gaps, more aggressive enemies.
- Everything explodes into petals. 🌸

## Running the Game

**With PICO-8:**
1. Copy `petal_blaster.p8` into your PICO-8 carts folder
   (`~/Library/Application Support/pico-8/carts` on macOS, `%appdata%\pico-8\carts` on Windows).
2. Launch PICO-8, then run:
   ```
   load petal_blaster
   run
   ```

**Export to web (optional):** inside PICO-8, `export petal_blaster.html` produces a playable HTML build you can host with GitHub Pages.

## Code Overview

Everything lives in one cart (`petal_blaster.p8`), organized into:

- `_init` / `reset_game` — game state (`title` → `play` → `over`)
- `update_ship` — gravity, thrust, shoot cooldown, invincibility frames
- `spawn_wall` / `update_walls` — Flappy-style top/bottom wall pairs with random gaps, flowers, and a 35% chance of being cracked (destructible)
- `spawn_enemy` / `update_enemies` — sine-wave movers that fire aimed bullets
- `spawn_petal` / `update_petals` — particle system used for every effect
- `check_collisions` — AABB collision for bullets, walls, enemies, and the ship
- `update_spawns` — difficulty-scaled spawn timer

## Credits

Game design & code: **Sanvitha Vallem**
Made with PICO-8.
