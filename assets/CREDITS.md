# Asset credits

All 3D models in `assets/models` are released under CC0 1.0 (public domain). Attribution is not
required by the licence, but the creators are credited here.

| Folder | Pack | Creator | Licence |
| --- | --- | --- | --- |
| `fish/` (most) | Cute Fish Pack, Animated Fish Pack | Quaternius ([quaternius.com](https://quaternius.com)) | CC0 |
| `fish/tuna`, `fish/mackerel` | Pirate Kit | Quaternius | CC0 |
| `characters/` | Ultimate Animated Character Pack | Quaternius | CC0 |
| `env/` (trees, rocks, grass, flowers, bushes, logs, statues, tent, fence) | Nature Kit | Kenney ([kenney.nl](https://kenney.nl)) | CC0 |
| `env/` (houses, palms, dock, dock_pole, cliffs, rocks, bones, sawmill) | Pirate Kit | Quaternius | CC0 |
| `env/dock_long`, `dock_wide`, `dock_stairs` | Cute Fish Pack | Quaternius | CC0 |
| `props/` | Pirate Kit | Quaternius | CC0 |
| `boats/boat_*`, `buoy`, `boat_house_a` | Watercraft Kit | Kenney | CC0 |
| `boats/cute_boat` | Cute Fish Pack | Quaternius | CC0 |
| `ruins/` | Ultimate Modular Ruins Pack | Quaternius | CC0 |

Files were obtained from the community CC0 mirror
[Papyszoo/CC0-Public-Domain-Models](https://github.com/Papyszoo/CC0-Public-Domain-Models).

## Honest limitations

- The fish models are static meshes. Swimming is a runtime tail-wag; there are no authored fish animations.
- There is no jellyfish, crab, swordfish or pufferfish model in the imported packs. Pufferfish uses the
  cowfish model, snow crab uses the generated procedural mesh, and jellyfish and swordfish are not in the game.
- The character pack has no fishing clips. Casting uses `Shoot_OneHanded`, catching uses `Victory`;
  holding and reeling use `Idle` with a procedural rod pose.
- Coral and crystal formations are generated primitives, not imported models.
- Audio is synthesised in code. No audio files are bundled.

## Audio
Files in `assets/audio` were synthesised for this project with a small Python script (sine tones and filtered
noise). They are original to this project, not recorded sound effects, and are released under CC0 1.0.
The background music and ambient loop are still generated in code at runtime.
