# Speedometer

Your speed, a speed bar and your air time as part of the game's own HUD, in its fonts and colours.
ESC -> OPTIONS -> SPEEDOMETER: unit (km/h, mph, m/s), look, size, corner, height, a dark background, the bar and
the air time.

A script mod (`main.lua`) using `resteep.gameui` (ReSteep's docs/modding/api.md, "The game's own UI"); its HUD
elements are atoms (`resteep.json` `content.atoms`). Where the game's UI cannot be used, the overlay draws the speed.

**Multiplayer:** yes, only you need it.
