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

## Pass 3 — photographed materials (1.0.2)

The owner-supplied walnut, linen, and green-screen pawn sheet are now the surfaces and the pieces.

- Walnut is mirror-tiled so it repeats, then stretched across the board frame, buttons, plaques, cards, and the dice tray. Yards multiply that texture by a light player colour so the grain stays visible.
- Linen is the full-screen cloth, with the vignette and fold overlay on top.
- The four pawns were cut from the green sheet by distance from the screen colour `(8, 241, 18)`, with the fringe despilled and eroded. They are used on the board, the home plaque, the setup rows, the win plaque, and the tabletop along the bottom of home.
- Fredoka is the bold weight (700). Cream-on-wood strings are drawn with a dark offset and a light edge so names, the LUDO title, and the game header stay readable on the grain.
- Home leaves room under the buttons for a die and the four pawns. The win screen splits the height between the winner plaque, the place cards, and the two buttons, with chips across the screen.

First look at the new screenshots: the green pawn had been keyed out with the backdrop, player names were ink on walnut and disappeared, and the blue and green yards were too dark. Those three are fixed. A second look at home, setup, settings, mid-match, and win found the names readable, the die pips dark, the track still the 15×15 grid, and no script errors. Tests were run again: 604 checks, `ALL CHECKS PASSED`.

## Pass 4 — grain, type, and yards (1.0.3)

Compared the 1.0.2 screenshots with the approved board and setup mockups.

- The walnut photo is sampled at 1 texel per viewport pixel and mirror-tiled, so the grain stays horizontal and straight. The old 0–1 stretch of a mirrored tile was what made the grain zigzag.
- Yards are that wood under a 66% colour glaze, with carved holes. They read as red, green, yellow, and blue.
- UI text uses a static Fredoka Bold (weight 700) file. The Light master plus a variation tag was still drawing the thin weight. Cream strings have a dark-brown outline.
- Board pawns are about 1.3× larger, with a contact shadow.
- Setup highlights are capsules sized to each word, with dark text on the cream pill. Avatar rings are a thin walnut stroke on cream.
- Win place rows are short, with the line vertically centred. The winner plaque holds the avatar, a crown, the pawn, and “Mia wins!”.

A second look at home, setup, settings, mid-match, and win: grain is straight, names and START are heavy, yards are coloured, and the Computer pill shows the whole word. 604 checks, `ALL CHECKS PASSED`.

## Pass 9 — stars match the engine (1.0.8)

The ring is the painted track. Leaving base lands on the coloured start star. The eight safe squares are the eight painted stars. After the 51 track squares (the start counted as the first), the token is on the cream square directly in front of its lane, then the five lane squares, then the centre. The phone shot shows a red token that has just left base sitting on the red star.

## Pass 8 — painted board (1.0.7)

The match board, pawns, shadow, die, and die tray are the regenerated 3D art. The frame is the dark walnut in `board-empty.png`. A pawn's base sits on the cell centre, 0.06 of a cell above it on the track and the home lane, and 0.18 of a cell below it in a yard socket. The body is 0.56 of a cell. The shadow is centred on that same point and scaled with the pawn, and the lower part of a star still shows. Two or three pawns on one square shrink to 0.80 and spread sideways. Four or more draw as two pawns plus a count badge. Pawns are drawn from the top of the screen downward.

The painted yard holes are not on the engine's fractional yard anchors, so yard pawns use the socket pixels in `layout.json`. The painted stars are one square ahead of the engine's start and safe indices: leaving base lands on the cream square beside the coloured star, and the star is the next square. Rules were left as they are.

Phone-size shot `docs/previews/04-game.png` shows a pair on the red start star, a pawn on a cream safe star, and pawns in the yards. Compared with the approved closeup, the star stays visible under the bases, the pair is side by side, and the yard pawns sit in the holes.

## Pass 7 — tighter board (1.0.6)

The match board is a square frame around the 15×15 cross. The track is one cream field with dark grooves. Pawns are chunky coloured pieces. Yard sockets are light wood. Safe stars are large. The die tray is plain walnut with a cream die and red pips.

## Pass 6 — in-game screen (1.0.5)

The match screen follows the approved dark-walnut layout: a wood bar with a round pause button and the title Ludo, square plates above and below the board, and the die tray between the bottom plates. Pawns sit inside the squares. Two of the same colour on one square draw as one pawn with a count. The die uses red pips.

## Pass 5 — fit and type on linen (1.0.4)

The Computer pill on the bottom player cards stays inside the card with padding. Setup names sit in their own column, with an ellipsis if a name is long, and a gap before the You / Computer / Off control. Header, Leave base, and the ThinkPuff footer are solid dark brown on the linen, with no outline. The win crown is larger and sits fully on the plaque.

## Still true

The menu, setup, settings, and win screens still use the walnut and linen photographs. The match board, pawns, shadow, die, and tray are the regenerated 3D art. This machine has no speaker and no phone, so the APK was checked with `aapt` (package, SDK, ABI, size), not installed.
