<p align="center">
  <img src="assets/art/logo.svg" alt="You Can't Download Christmas: Keeley & Sniper, The North Pole Rescue" width="520">
</p>

# You Can't Download Christmas

**Play:** https://jbarlek3-web.github.io/You-Cant-Download-Christmas/

**Keeley & Sniper: The North Pole Rescue.** A Christmas platformer for Godot 4.8 that plays like Shadow Shepherds.

Santa replaced his elves with robots, and now the robots make jeans instead of trains and the toy machine only makes ham. He calls Keeley and Sniper in Pennsylvania. The two dogs have to get the elves back and stop the Mega Downloader before it downloads Christmas.

## Play

1. Install [Godot 4.8](https://godotengine.org/download) (the standard build; C# is not needed).
2. Open Godot, choose **Import**, and select this folder's `project.godot`.
3. Press **F5** to run.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | Arrows or A/D | D-pad or left stick |
| Jump (hold for higher) | Space, W or Up | A |
| Bark | X, J or Shift | X or B |
| Pause | P or Esc | Start |
| Music on/off | M | Pause menu button too; music is off by default in levels |
| Sound effects on/off | F | Pause menu button too; on by default |

On touch screens, on-screen buttons appear during play. The game saves when each level starts. Use **Continue** on the title screen to pick up where you left off.

## Play on a phone (PWA)

The game is built mobile-first and exports as a Progressive Web App:

- Landscape, full screen, with large touch buttons: ◀ ▶ on the left, jump and bark on the right, pause at top right. Holding a direction while tapping jump works.
- Wide phones see more of the level. On narrower screens such as iPads, the menus scale to fit. Holding the phone upright shows "Turn your phone sideways" and pauses the game.
- After the first visit it works offline. Use **Add to Home Screen** (Share menu on iPhone, browser menu on Android) to install it like an app.

**Publishing:** `.github/workflows/pages.yml` builds the web export on every push to `main` and publishes it to GitHub Pages. To turn it on, open the repository's **Settings → Pages** and set **Source** to **GitHub Actions**. Pages for a private repository needs a paid GitHub plan; otherwise make the repository public or host the `build/web` folder anywhere that serves static files over HTTPS.

**Building it yourself:** with Godot 4.8 on your PATH as `godot` and the 4.8 export templates installed, run `./tools/build_web.sh`. The build lands in `build/web`. Serve that folder over HTTP (for example `python3 -m http.server` inside it) and open `index.html`. The script also patches the service worker, because Godot's generated one breaks on the apostrophe in the game's name.

## How it plays

These mechanics come from Shadow Shepherds:

- **Pick a dog.** Keeley jumps higher and has 3 hearts. Sniper runs faster, barks farther and has 4 hearts.
- **Switch dogs** after any level: on the level-clear screen, tap **K** for Keeley or **S** for Sniper (or press the K or S key) before you continue.
- **Run and jump.** Coyote time and jump buffering make jumps forgiving. Hold jump to go higher.
- **Stomp** most enemies to knock them out. Bounce off them to reach higher places.
- **Bark** to stun enemies in front of you, damage them, and knock projectiles out of the air.
- **Collect presents.** Every 50 presents gives an extra life.
- **Rescue elves.** Each level hides lost elves. Touch one to hire it back.
- **Power-ups:**
  - Golden bell: invincibility.
  - Candy cane: double jump.
  - Shooting star: speed.
  - Ornament: one heart back.
- **Checkpoints:** touch a candy-cane pole to set your respawn point.
- **Bosses** attack in patterns and then leave an opening. Stomp or bark at them while they are dazed, overheated, tired or stuck.

## Zones

| Zone | Music | Boss |
| --- | --- | --- |
| 1. Snowy Pennsylvania | Santa Calls Joedad in Pennsylvania | The Snow Plow 3000 |
| 2. The Toy Factory | You Can't Download Christmas (chorus) | The Jammed Toy Machine |
| 3. The Teddy Bear Tax Office | Teddy Bears Filing Taxes | The Teddy Bear Auditor |
| 4. The Elf Village | Elves Demand Double Pay | The Giant Nutcracker |
| 5. The Download Core | Final Chorus: Long Live Christmas Day | The Mega Downloader |

There are 20 levels: three per zone plus a boss. Story cards play between zones, using stills from the song videos and captions from the coloring book. "HEY HEY Keeley and Sniper Led the Way" plays on character select and over the ending.

## Project layout

```
project.godot           Godot project (960x540, scales to any window)
scenes/main.tscn        Entry scene
scripts/
  data.gd               Characters, zones, level segments, levels, bosses, story text
  game.gd               Autoload: input map, save file, music, synthesized sound effects
  main.gd               Title, select, story, zone intros, summaries, pause, touch controls
  level.gd              Builds a level from segments; collisions, items, enemies, HUD
  player.gd             Keeley / Sniper controller
  enemy.gd              Robots, toys, snowballs, jeans, hams, drones, cannons, icicles
  boss.gd               The five bosses
  art.gd                Procedural drawing for things not on the sprite sheet
  background.gd         Themed parallax backgrounds
  tiles_view.gd         Themed tiles
assets/
  sprites/              Keeley & Sniper animation frames rendered from the 3D models;
                        Santa, elves, robots and toys cut from the Christmas sprite sheet
  art/                  Stills from the song videos (plus blurred versions for backgrounds)
  music/                Songs taken from the uploaded videos
```

### Keeley and Sniper

The dogs come from animated 3D models (`Keeley-Animated.glb` and `Sniper-Animated.glb`, 44 clips each). The repository is public, so the models are not committed: to re-render, copy them into `source_art/keeley/` and `source_art/sniper/` (that folder is git-ignored). The game is 2D, so `tools/render_dogs/render.gd` films each model from the side and saves sprite frames: a tail-wag idle, an 8-frame run, three jump poses, a 6-frame bark, plus play-bow, lie-down and sit poses for the menus. Both dogs are filmed at the same scale, so Sniper (1.0 m) stays taller than Keeley (0.8 m). To re-render after changing a model, choose different clips, or change the camera angle, edit `SHOTS` in that script and run it with a display:

```
godot --path . -s tools/render_dogs/render.gd -- /tmp/dog_frames
```

Then crop and align the frames into `assets/sprites/` the same way (one shared canvas per dog, feet on the bottom edge). `source_art/` is left out of the exported game.

### Adding or changing levels

Each level in `scripts/data.gd` is a list of named segments placed side by side. A segment is a small grid of characters:

| Character | Meaning |
| --- | --- |
| `=` | ground |
| `#` | solid |
| `~` | ice |
| `p` | one-way shelf |
| `>` `<` | conveyor belt |
| `^` | spikes |
| `P` | moving platform |
| `o` | present |
| `E` | elf |
| `K` | checkpoint |
| `H` | goal |
| `e` | ground enemy from the zone's list |
| `a` | air enemy from the zone's list |
| `c` | ham cannon |
| `i` | icicle |

To change a level, rearrange its segments or write new ones.

### Checks

```
godot --headless --path . -- --selftest             # loads, plays and finishes all 20 levels
godot --headless --path . -- --bot=0:keeley:60      # a bot runs level 0 as Keeley
godot --path . -- --shot=level:7:3:/tmp/boss.png    # screenshot after 3 seconds
```

## Copyright and license

Copyright © 2026 jbarlek3-web. All rights reserved.

The code, characters, art, music and story are proprietary. The repository is public so the game can be hosted, but that grants no right to copy, change or redistribute any of it. See [LICENSE](LICENSE). The Godot Engine is used under its MIT license; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
