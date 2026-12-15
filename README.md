# Ludo

Offline Ludo for Android. Godot 4.7, GDScript. ThinkPuff Games.

The look is **Cozy Wooden**: a walnut board on a linen cloth, cream track, and warm red, green, yellow, and blue pawns. Package `com.thinkpuff.ludo`. The renderer is `gl_compatibility`, min SDK 24, target SDK 36, arm64-v8a.

## Play

- **Play vs Computer** — you pick a colour, the other seats are rule-based computer players.
- **Pass & Play** — two to four people on one phone. The setup screen can mix human and computer seats.
- A player wins when all four of their tokens are home. By default the match continues for 2nd and 3rd. Settings can end the match at the first winner.

Computer seats show a name and an illustrated avatar, and always a **Computer** label. They are not presented as real people.

There are no ads and no purchases.

## Rules

All house rules live in `scripts/core/rules_config.gd`.

| Rule | Default |
| --- | --- |
| Leave base | Only a 6. Settings and the new-game screen can allow a 1 or a 6. |
| Extra roll | On a 6, after a capture, and when a token reaches the centre. |
| Three sixes in a row | Does not cancel the turn. Settings can turn that on. |
| Safe squares | Each colour's start square and the four star squares. No captures there. |
| Home | Five coloured squares, then the centre. The roll must be exact. |
| Capture | An opponent token on a normal square is sent back to base. |

## Run

Install [Godot 4.7](https://godotengine.org/download/archive/4.7-stable/) (standard, not .NET).

```bash
godot --path .
```

The window opens at 450×800 and scales a 1080×1920 portrait layout. On a phone the board and dice stay on screen for 16:9 and taller 19.5:9 displays, inside the safe area.

An in-progress match is stored in `user://ludo_match.json`. Continue on the home screen opens it. Settings are in `user://ludo_settings.json`.

## Tests

The first run in a fresh checkout registers class names:

```bash
godot --headless --path . --import
godot --headless --path . --script res://tools/test_rules.gd
```

The script checks the 15×15 board, both leave-base settings, captures, safe squares, exact entry to the centre, extra rolls, the optional three-sixes rule, both match lengths, save/restore, the human/bot/remote controller interface, and bot choices. It then plays 32 bot-vs-bot matches (2, 3, and 4 players, easy through hard, both leave-base settings, both match lengths) and checks that each one finishes with no illegal move. A good run ends with:

```
ALL CHECKS PASSED
```

Screenshots of the flow (home, setup, settings, mid-match, win):

```bash
godot --path . -- --shots
```

They are written to `docs/previews/`.

## Android

`export_presets.cfg` has an **Android** preset:

- Package `com.thinkpuff.ludo`, app name `Ludo`, version 1.0.0
- arm64-v8a only
- `gl_compatibility`
- `VIBRATE` for light ticks on a roll and a capture

The debug export uses Godot 4.7's official Android template, which is already built with min SDK 24, target SDK 36, and compile SDK 36. The preset leaves the Gradle SDK overrides blank: Godot rejects those overrides unless a Gradle project is installed, and the template already matches.

Install Godot 4.7 export templates and the Android SDK (platform 36, build-tools 36.1.0), then:

```bash
godot --headless --path . --export-debug "Android" build-apk/ludo-1.0.0-debug.apk
```

Release signing uses the keystore fields in the preset. Leave them empty for a debug build; Godot uses its debug keystore.

## Layout

```
scripts/core/        rules, board geometry, bots, player controllers
scripts/theme/       Cozy Wooden palette and generated textures
scripts/ui/          menu, setup, match, win
scripts/audio/       synthesized effects and a short loop
scripts/save/        match and settings files
tools/test_rules.gd
export_presets.cfg
```

A future online seat implements `RemoteController.receive_remote_move()`. Nothing in this build opens a socket.
