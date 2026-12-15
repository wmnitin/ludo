# Self-review

Two passes over the rules engine, bots, UI, and Android export. Tests after the second pass: 604 checks, 32 bot-vs-bot matches, `ALL CHECKS PASSED`. Debug APK rebuilt after the last code change.

## Found and fixed

- The 15×15 track was stored as (row, column) and drawn as (x, y), so the path was transposed against the yards. Coordinates are now (column, row). Home columns sit on the matching colour's arm. Geometry tests still cover adjacency, the 52-square track, safe squares, and full coverage of the grid.
- `LudoRng.randf_range` called the engine's global `randf()`, so bot noise was not part of the saved generator and two restored matches diverged. It now uses the generator state. A save round-trip test plays both copies forward and compares them.
- Member arrays and generators on `MatchState` are created in `_init`. Godot shares array defaults across instances.
- `WoodButton.icon` collided with `Button.icon` in Godot 4.7, and `Main._set` collided with `Object._set`. Both were renamed.
- The scene root was a plain `Node`, so the linen texture stayed a small tile in the corner. The root is a `Control` and each screen sizes the cloth to the viewport.
- A human who did not tap within about two minutes lost the turn. The match now waits until they tap, or until the screen is closed.
- Pawns were centered on the texture midpoint, so they floated above the holes. The foot is the anchor, including during hops and captures.
- The "Out on a 6" chip sat under the player cards. It is in the header.

## Checked again after those fixes

- Leave-base (6 only, and 1 or 6), exact centre entry, safe starts and stars, captures, extra rolls, three sixes off by default, and both match lengths.
- Bots only return a legal index. Hard bots take an obvious capture. Full matches finish for 2, 3, and 4 players under both leave-base settings.
- Layout math keeps a square board and the dice on screen at 1080×1920, 1080×2340, and a shorter 1080×1500, with insets.
- Computer seats always draw a "Computer" label. There is no ad SDK and no networking. `RemoteController` is only the future hook.
- APK `com.thinkpuff.ludo`, version 1.0.0 (code 1), min SDK 24, target SDK 36, arm64-v8a only, `VIBRATE` only, 28 MB, debug-signed. `gl_compatibility` is the project renderer.

## Left as-is

- Art is original and procedural (linen, walnut grain, pawns, avatars, tones). It follows the Cozy Wooden palette and the approved screen layout. It is not a crop of the mockup images.
- This machine has no audio device and no phone, so the APK was checked with `aapt`, not installed. Sound falls back to Godot's dummy driver here.
