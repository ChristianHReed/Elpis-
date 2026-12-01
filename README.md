# Elpis: The Pit

An original third-person dungeon dive: a city on the rim of a bottomless pit, and layers of
living worlds below it. This repo holds the game, built in Godot 4.5.

## Play the prototype

**https://christianhreed.github.io/Elpis-/**

Open it in Safari on iPad or iPhone (landscape). The first load downloads about 10 MB, so use Wi-Fi.
Every push to `main` rebuilds and republishes it (see `.github/workflows/deploy-web.yml`).

## Forest prototype (first playable)

A slice of the Hanging Forest's connected canopy: floating land chunks over the void, held up by
living trunks, limbs and vines. It is there to test:

1. Climbing and gliding between chunks is fun on its own.
2. The flying squirrel wolf pack feels smart: you can tell the pale leader directs the others.
3. Going after the leader is a satisfying, readable tactic.
4. Prey warnings let a careful player see the pack coming.

What's in it:

- **Climb anything** with stamina. Walk into a trunk, vine or wall to grab on. Leap climbs fast, Let go drops.
- **Glider cloak.** Jump, then tap Glide in the air. Updrafts (rising light motes) lift you.
- **Wind and shifting ground.** Gusts are announced by the wind marker; they shove you off thin limbs.
  Some chunks tilt under your weight, and the cracked limb on the bridge breaks if you stand on it.
- **Combat.** Hit (3-hit combo), Block (hold), Roll, Bow (hold to draw, release to shoot, aim assist), Target lock.
- **The pack.** Five wolves and a pale leader patrol between chunks, gliding across gaps. The leader barks
  orders (orange ring): a presser in front, flankers on the sides, a cutter between you and the middle,
  driving you toward the edge. Wound it and its orders falter; kill it and the pack breaks up.
- **Senses.** Wolves see, hear and smell you. Your scent travels with the wind, so come from downwind. Sneak to be quieter.
- **Prey.** Birds burst into the air, grazers bolt in one direction and bark crawlers freeze when the pack is near.
- **Goal.** Reach the glowing way down in the wolves' den.

Left out for now: the city, crafting, hunger, factions, dropping your pack on death, co-op, the Rootdark.

### Controls

| Touch | Keyboard |
|---|---|
| Left side: drag to move | WASD |
| Right side: drag to look | Arrow keys, or mouse drag |
| Jump / Glide / Leap / Fold | Space |
| Hit | J |
| Block (hold) | K |
| Roll / Let go | L or Shift |
| Bow (hold, release) | I |
| Target | Tab or Q |
| Sneak | C |
| Pause (FPS, shadows, restart) | Esc |

The FPS counter in the top-left is on by default so you can report how it runs. Real shadows are
off by default for speed on phones; turn them on from the pause menu.

## Working on it

- Godot 4.5.1, Compatibility renderer (WebGL 2), web export with thread support off so it runs on
  plain GitHub Pages and in iOS Safari.
- Everything is built from code in `scripts/` (no imported art yet): `world.gd` lays out the canopy,
  `player.gd` is the diver, `pack.gd` is the pack brain, `wolf.gd` a single wolf, `prey.gd` the prey.
- Smoke test without a screen:
  `godot --headless --fixed-fps 60 --path . -- --autotest` runs a scripted climb, glide, hunt,
  bow and melee pass and prints what happened.
- Web test shortcut: add `?at=camp` (or `meadow`, `den`, `lookout`, `pond`, `step_west`...) to the URL to start there, or `?pos=x,y,z` for any spot (`&yaw=` and `&pitch=` in degrees aim the camera). The game normally starts at the lift on the Pit wall.
