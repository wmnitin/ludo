# Self-review

## Pass 1 — engine (1.0.0)

Rules, bots, save/resume, and the Android export were checked against the house rules. Fixes from that pass (transposed board coordinates, bot RNG using the global `randf()`, shared arrays, name clashes with `Button.icon` and `Object._set`) stayed in place. 604 checks, including 32 full bot-vs-bot matches.

## Pass 2 — visual fidelity (1.0.1)

Compared `docs/previews` with the approved Cozy Wooden mockups and reworked the presentation:

- Linen is a soft full-screen cloth with a vignette, not a high-contrast tile.
- The board has a thick bevelled walnut frame, drop shadow, cream inlay squares, stained-wood yards with carved holes, and a carved centre. Stars are engraved. Pawns are glossy turned-wood sprites.
- The die is an ivory cube with standard dark pips, a tumble, and a glow in the current player's colour.
- Home buttons are tall and the stack is centred. The LUDO plaque carries the four pawns. Type is Fredoka (OFL).
- Setup rows use a visible You / Computer / Off segment, a highlighted Easy / Medium / Hard bar, and Leave base as "6 only" or "1 or 6". The stray "Mixed game" line is gone.
- Win is a wood plaque with the winner's avatar and pawn, place cards labelled Computer where needed, and falling chips. The stuck corner dot is gone.
- Settings includes sound, music, vibration, pawn speed, and the leave-base rule. Pause is Resume, Restart, and Home.
- Splash and adaptive icon are wooden.

A second read of the turn loop, seat row input, and theme loading found one parse error (`local_x` untyped) and a zero font size on the first plaque draw. Both are fixed. Tests were run again after that: 604 checks, `ALL CHECKS PASSED`.

## Still true

Art is original and procedural. It follows the mockups' palette, materials, and layout. It is not a photograph of those images. This machine has no speaker and no phone, so the APK was checked with `aapt` (package, SDK, ABI, size), not installed.
