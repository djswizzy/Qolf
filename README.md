# Qolf

[**Download Qolf for macOS or Windows**](https://github.com/djswizzy/Qolf/releases/latest) · No Godot installation required.

Extract the ZIP first. On Mac, open Qolf.app. On Windows, keep the extracted folder together and open Qolf.exe. The macOS app is ad hoc signed and the Windows build is unsigned.

![Qolf title screen](Docs/title.png)

**Valley Tour · v0.5** brings four playable holes to the mountain valley. Choose any hole from Play, or use Next hole after sinking a putt. Each has a separate personal best. The original First Light score carries over.

![Hole selection](Docs/holes.png)

| Hole | Par | Route | What to try |
| --- | ---: | ---: | --- |
| [First Light](Docs/first-light.png) | 9 | 152 m | Bank around the dogleg, escape a well or tune the twin gate. |
| [Spin Drift](Docs/spin-drift.png) | 8 | 161 m | Click Spin once at the tee to line up the first filter. |
| [Bright Fringe](Docs/bright-fringe.png) | 9 | 164 m | Aim straight and change power from 11.5 to 12.1 m/s. Watch both exit odds change. |
| [Afterglow](Docs/afterglow.png) | 10 | 188 m | A flat 14 m/s opening shot through the gold gate crests the first hill. |

Distances follow the fairway bends in plan view. See the [graphics proposal](Docs/art-direction.md) for the next visual pass.

## Play

Open `project.godot` with Godot 4.7.2 and press F5. The standalone macOS build runs without Godot. Options and personal best are stored in `user://qolf.cfg` on the local machine.

All four holes support mouse-only play. Drag upward on the fairway to set power and sideways to aim, then release to shoot. For a shot you can adjust before committing, right-drag to aim, set the power slider and click **Putt** or **Launch**.

| Action | Mouse | Optional keyboard |
| --- | --- | --- |
| Aim | Right-drag | A/D or left/right |
| Power | Drag the slider | W/S or up/down |
| Shoot with the current settings | Click Putt or Launch | Space |
| Loft | Click − or +, or scroll during a shot drag | Q/E |
| Reset loft | Click the angle | 0 |
| Cancel a shot drag | Right-click | Esc |
| Face the next stretch | Click the crosshair | R |
| Zoom | Scroll when not dragging | |
| Change spin on Spin Drift | Click Spin | F |
| Overhead view and map | Click the diamond | Tab |
| Expand predictions and resonance graph | Click the reading below the score | |
| Pause, resume or return | Click pause, Resume or Back | Esc |
| Navigate menus | Click | Up/Down and Enter |

Loft changes in 5° steps up to 60°. Hold Shift for finer keyboard adjustments. The shot controls disappear while the ball moves.

![Compact controls at the tee](Docs/first-light.png)

Gold dots mark flight and white dots show the roll. On First Light the dots assume transmission through each barrier. The other holes have their own preview rules below. The first gold ring marks touchdown. A white ring marks the predicted finish, a gold ring over the cup indicates a scoring line, and red warns of an out-of-bounds landing. A miss costs the stroke and returns you to your previous lie. Loft resets after each shot.

**Try this on First Light.** Set 45° of loft and full power. Aim about 22° to the right so the gold arc cuts across the dogleg. The course map shows where you should land. Or play straight at 7 m/s to see a well pull the ball off line and hold it.

![A full-power drive across the bend](Docs/loft.png)

The camera follows the ball through flight and eases around ricochets. Switch off motion effects to suppress the launch burst, extra pullback and automatic turns during rolls. The menu shows the best score for each hole.

## Materials and motion

![Wind-driven linen flag at the end of First Light](Docs/flag.png)

The [flag](game/pin_flag.gd) uses 209 mesh points and updates at 60 Hz within 50 m of the camera. The hoist stays pinned while wind, gravity and cloth constraints shape the free edge. Disabling Motion effects freezes the fabric and skips the close-up. Wind is cosmetic and leaves the shot solver unchanged.

Grass, linen and wood use color, normal and roughness maps. The ball and metalwork reflect a fixed HDR panorama. Moving course objects do not appear in those reflections.

## Flight and rolling

Full power now reaches 19 m/s. The initial velocity splits into horizontal and vertical components using the selected angle. Parabolic flight under 9.81 m/s² gravity is intersected with the terrain one slope at a time. Low shots can hit barriers, bumpers or rails. A high shot can leave the fairway in midair if it lands back on the course. Decorative flags, trees and arches do not block flight. Turf contact retains 75% of horizontal speed and 30% of vertical speed relative to the slope. Small rebounds turn into a roll.

During a roll, resistance removes 3.6 m²/s² of energy per unit mass per horizontal metre. Climbing costs an additional 9.81 m²/s² per vertical metre and descents return that energy. Slopes change speed along the shot direction, with no sideways drift or rollback. The cup captures a rolling ball at 3.8 course m/s or less.

Rails retain 82% of speed and bumpers retain 91%. Crossing the centre of the boost strip toward the bridge raises the speed to at least 13 m/s. The trajectory preview uses the same solver as the live ball.

## Attractive wells

Purple discs act on rolling shots. The game approximates a radial potential `U(r) = −D (1 − r²/R²)` inside radius R using 24 concentric steps. A ball entering the well gains radial kinetic energy. As it leaves, it pays that energy back. Tangential velocity is preserved at each step. If the outward radial energy falls short, the ball reflects back inside. Friction can leave it trapped until the next stroke. A lofted ball bypasses this surface effect. This is a classical approximation to motion in an attractive potential.

## Quantum barriers on First Light

The game maps each course m/s to 60,000 m/s for the quantum calculation. The power meter uses total kinetic energy. At a barrier, the component normal to its face supplies the scattering energy, so an oblique shot changes the odds.

| Barrier | Height | Physical width |
| --- | ---: | ---: |
| Violet | 1.05 eV | 0.21 nm |
| Coral pair | 0.90 eV each | 0.25 nm each, 0.52 nm gap |
| Cyan | 1.20 eV | 0.22 nm |
| Pink | 0.78 eV | 0.28 nm |

[The simulation](game/physics.gd) uses the exact one-dimensional transmission coefficient for a finite rectangular barrier with matching exterior potentials, including above-barrier reflection and the continuous limit at threshold. For energy E and height V in joules, electron mass m and width a in metres, define

```text
E = m v_perpendicular² / 2
b = 2 m a² / ℏ²
x = √(b |V − E|)
T = 1 / (1 + V² b f(x)² / (4 E))

E < V      f(x) = sinh(x) / x
E = V      f(x) = 1
E > V      f(x) = sin(x) / x
```

Each crossing samples T once. Transmission preserves velocity and reflection reverses the normal component. The wall graphics mark the interaction planes. Physical widths are independent of the rendered walls. A ball whose underside clears the top of the gate skips the sample. Separate encounters are independent. The simulation omits time-dependent wave-packet evolution.

### Resonant tunneling

The coral twin gate is a single coherent scattering event. It sums internal reflections across the gap using the symmetric double-barrier transmission formula. If T is the single-wall probability and φ includes the propagation phase across the gap and transmission phase at the wall, the pair has probability `T² / (T² + 4 (1 − T) cos² φ)`. Watch the white marker on the graph as you change power. A peak near **0.391 eV** gives almost perfect transmission below the 0.90 eV barrier. See [University of Pisa notes on resonant transmission](https://cmp.df.unipi.it/roddaro/SSPnotes/ch03-bands.html) and [University of Manchester notes on multiple reflections](https://personalpages.manchester.ac.uk/staff/Sean.Freeman/resonant_tunnelling.pdf).

![Twin gate with the current impact energy marked on the transmission graph](Docs/twin.png)

See [Fowler’s treatment of the square barrier](https://phys.libretexts.org/Bookshelves/Quantum_Mechanics/Quantum_Mechanics_%28Fowler%29/03%3A_Mostly_1-D_Quantum_Mechanics/3.01%3A_1-D_Schrodinger_Equation_-_Example_Systems) and [Texas Tech’s quantum mechanics lecture](https://www.phys.ttu.edu/~igvol/QMI_2021/Lectures/qm_in_1d_part2.pdf).

## The new experiments

The ball follows a classical trajectory between gates. Each special gate reduces the experiment to a single interaction. Lofting over the top still bypasses it.

### Spin Drift

Choose one of four spin directions before a shot. For an angle θ between preparation and filter, the ideal spin-½ pass probability is `cos²(θ/2)`. Matching arrows always pass, perpendicular arrows give 50% and opposite arrows always reflect. A measurement prepares the outgoing state along the filter axis or its opposite for later encounters during that stroke. The dots show a pass at 50% and a bounce for an impossible pass. The next stroke starts with the player's selected spin. The reflected path is a game convention. See [spin preparation and measurement](https://nbow.io/en/products/ai-powered-research/treatise-of-physics/chapter/09-quantum-mechanics/04-exp-stern-gerlach.html).

### Bright Fringe

A balanced two-path interferometer sends the ball to one of two exits. With the momentum normal to the gate and a path difference ΔL, the game uses `φ = p_normal ΔL / ℏ`, `P(left) = cos²(φ/2)` and `P(right) = 1 − P(left)`. The exit steering angles are a course design choice. The dots predict the more probable exit, with ties going left. A pink map line shows the alternative at the first split when the odds are appreciable. Subsequent splits on either preview follow their likelier outcomes. Each actual encounter samples its own exit. See [two-output interferometer probabilities](https://iopscience.iop.org/article/10.1088/0143-0807/37/2/024001).

![Bright Fringe tee](Docs/bright-fringe.png)

### Afterglow

Gold gates give the ball one fixed energy packet per gate per stroke. Blue gates remove a fixed packet only when the electron has enough normal kinetic energy to supply it. Below that threshold the ball passes unchanged. The tangential and vertical components stay intact. A slightly harder hit can therefore leave the gate moving more slowly, especially useful on the final approach. The thresholds are fictional and the exchanges are deterministic. The inspiration is the [Franck–Hertz experiment](https://courses.washington.edu/phys432/franck-hertz/franck-hertz.php), which probes discrete atomic excitation energies through electron collisions.

## Build and verify

Run these commands in the project directory with Godot on your path. The last two tests require a graphics display and leave player saves untouched.

```sh
godot --headless --import
godot --headless --script Tests/physics_test.gd
godot --script Tests/playthrough.gd
godot --script Tests/tour.gd
```

The physics suite checks reference coefficients, resonance, the zero-gap limit, capture and escape, ballistic height, bounce, bounds recovery and cup capture. It also compares frame rates across 6,500 varied shots and samples 12,000 first-gate encounters plus 2,000 interferometer exits. The mouse-only tour checks all 15 new gates on three seeded par routes and verifies selection, spin controls, scorekeeping and progression. The playthrough uses menu buttons and drag input to complete a nine-shot route, check camera framing, verify scoring and replay, and check the moving cloth and its fixed edge. The route avoids all gates by banking off the bridge rail after the boost.

To record the same route in real time, run the following with a graphics display.

```sh
mkdir -p build
touch build/.gdignore
godot --script Tests/review.gd --write-movie build/review.avi --fixed-fps 30
# Closing putt and cloth close-up
godot --script Tests/review.gd --write-movie build/finish.avi --fixed-fps 30 -- --finish
# Short well, loft and resonance demonstration
godot --script Tests/review.gd --write-movie build/flight.avi --fixed-fps 30 -- --flight
```

For a local universal Mac app, install the matching macOS export template. The preset uses ad hoc signing and does not notarize the app.

```sh
mkdir -p build
touch build/.gdignore
godot --headless --export-release macOS build/Qolf.app
codesign --verify --deep --strict build/Qolf.app
```

The manual **Windows standalone** workflow builds and tests a Windows x64 ZIP. To export locally with the matching Windows templates, run `godot --headless --export-release "Windows Desktop" build/Qolf.exe` after importing. Distribute the whole output folder, including Qolf.pck and any DLLs, alongside the license files from assets and assets/audio.

## Project layout and credits

- [Track data](game/track.gd) defines the course spans, elevations, bumpers, gate parameters and flag. The mesh, physics and map share these definitions.
- [Main scene](Qolf.tscn) loads [game state and input](game/main.gd), [procedural geometry and cameras](game/course.gd), [menus and HUD](game/interface.gd) and [shaders](shaders).
- [Poly Haven CC0 assets](https://polyhaven.com/license) include [Grass Ground](https://polyhaven.com/a/grass_ground) by Charlotte Baglioni, [Rough Linen](https://polyhaven.com/a/rough_linen) by colormass and Rico Cilliers, [Wood Table 001](https://polyhaven.com/a/wood_table_001) by Dimitrios Savva and Rico Cilliers, and [Kloppenheim 06](https://polyhaven.com/a/kloppenheim_06) by Greg Zaal.
- [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) is distributed under the [SIL Open Font License](assets/Outfit-OFL.txt).
- Kenney's [Digital Audio](assets/audio/digital-audio.txt) and [Impact Sounds](assets/audio/impact-sounds.txt) effects are CC0. The four original Ogg files came from [this archive mirror](https://github.com/mge372585-png/kenney-audio-packs).
- [Godot Engine](https://godotengine.org/license/) is distributed under the MIT license. Engine and bundled third-party notices are available in the [Godot copyright file](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt).
