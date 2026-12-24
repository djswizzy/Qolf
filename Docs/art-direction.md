# Qolf art direction

**A miniature mountain resort built around a working physics experiment.** Keep the faceted silhouettes, floating greens and oversized skies. Give the objects close to the camera the finish of a carefully made model. Reserve the strongest light, motion and contrast for the electron and the next decision.

## Materials in v0.5

![Spin Drift with a matched spin filter under the aurora](spin-drift.png)

The turf, rail wood and cloth now use scanned textures. The reflective ball, brass pole fittings and rail caps share a sunset panorama. The top-left prediction opens on click, and the aiming controls disappear on launch.

## Next pass to try on Bright Fringe

![Bright Fringe with a two-way exit and a ringed planet](bright-fringe.png)

Use the first 30 metres as the test scene. It puts the ball, gate, bumper, rail and skyline in one frame. Keep the collision geometry and camera fixed so we can compare equivalent shots.

1. **Check the reflections at the first bumper.** Compare the sunset environment with a local reflection probe that includes the surrounding rails and islands. Check the highlight as the camera turns, and measure the cost on the Mac.
2. **Let the player read the turn.** Pull the trees back on the inside of the first bend. Group them into uneven clusters. Place one observatory above the far bank, then lower the contrast of the distant islands. The ringed planet should sit in open sky when aiming at the first gate.
3. **Show both outcomes on the turf.** Draw the first few metres of both possible paths from the interferometer. Make the likely branch solid and the alternate dashed. Tie their brightness to the odds while keeping the numeric readout. At contact, briefly light the chosen exit and fade the other one. With motion effects off, switch directly to the chosen exit.
4. **Check the compact controls.** Watch a first-time player use the slider and discover the expanded readings. Test a brief hover hint if the extra readings are hard to find.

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
