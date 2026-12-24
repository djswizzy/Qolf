# Qolf art direction

**A miniature mountain resort built around a working physics experiment.** Keep the faceted silhouettes, floating greens and oversized skies. Give the objects close to the camera the finish of a carefully made model. Reserve the strongest light, motion and contrast for the electron and the next decision.

## What the build looks like today

![Spin Drift with a matched spin filter under the aurora](spin-drift.png)

The new turf has fine grain, darker edges and a soft contact shadow beneath the electron. Each hole has a different light palette, horizon and gate symbol. The spin arrows stay legible against the ice-blue fairway. The repeated trees and hard white rails still draw the eye, particularly during a fast camera turn.

## First pass to try on Bright Fringe

![Bright Fringe with a two-way exit and a ringed planet](bright-fringe.png)

Use the first 30 metres as the test scene. It puts the ball, gate, bumper, rail and skyline in one frame. Keep the collision geometry and camera fixed so we can compare equivalent shots.

1. **Make the course feel built by hand.** Round the visible rail edges and bumper caps. Give the rail a satin finish, the impact band a soft rubber finish and the gate posts brushed metal collars. Darken contact points under bumpers and rails. A highlight should travel along the bevel as the camera turns.
2. **Let the player read the turn.** Pull the trees back on the inside of the first bend. Group them into uneven clusters. Place one observatory above the far bank, then lower the contrast of the distant islands. The ringed planet should sit in open sky when aiming at the first gate.
3. **Show both outcomes on the turf.** Draw the first few metres of both possible paths from the interferometer. Make the likely branch solid and the alternate dashed. Tie their brightness to the odds while keeping the numeric readout. At contact, briefly light the chosen exit and fade the other one. With motion effects off, switch directly to the chosen exit.
4. **Simplify the HUD in motion.** Keep the stroke count and map. Collapse the controls into a slim speed and height readout on launch. Restore the full aiming panel once the ball settles. Put just one gate prediction in focus and keep later encounters available on the map.

## Give each hole a distinct silhouette

| Hole | Landmark to develop | Shot to check |
| --- | --- | --- |
| First Light | A single working windmill above a timber bridge | Full-power drive over the dogleg |
| Spin Drift | Translucent ice shelves framing the aurora | A filter rejection followed by a bank |
| Bright Fringe | A twin-dish observatory under the ringed planet | A split with nearly even odds |
| Afterglow | Copper terraces and charging coils around the eclipse | A fast approach losing one energy packet |

![Afterglow's last blue gate and the eclipse](afterglow.png)

## How to decide whether to expand the pass

Compare the same aim, full-power drive, bank and overhead shot before and after. Check at the minimum window size and in fullscreen. Make sure the ball stays visible, gate meanings survive a grayscale view and moving foliage never hides a landing marker. Profile frame times on the target Mac, aiming for 60 fps with a 16.7 ms frame budget. Keep the existing compatibility renderer for the first comparison. Consider a separate high-quality lighting mode only after measuring the cost.
