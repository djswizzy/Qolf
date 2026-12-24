# Qolf

![Qolf title screen](Docs/title.png)

**First Light** is one continuous par-nine hole with a 152 m route above a mountain valley. Bank around the dogleg, ride the yellow boost arrows across Skybridge and thread the downhill switchback to reach the summit green. Four barriers offer shortcuts if you trust the odds.

![Following the ball into the switchback](Docs/chase.png)

## Play

Open `project.godot` with Godot 4.7.2 and press F5. The standalone macOS build runs without Godot. Options and personal best are stored in `user://qolf.cfg` on the local machine.

| Action | Control |
| --- | --- |
| Aim and putt | Start near the ball. Hold left-click, drag up for power and sideways to aim, then release |
| Turn before taking a shot | Right-drag or A/D. Press R to face the next stretch |
| Adjust chase distance | Scroll wheel |
| Cancel while aiming | Right-click or Esc |
| Adjust direction and power | A/D and W/S, or arrow keys. Hold Shift for fine control |
| Putt using the current aim | Space or the Putt button |
| Switch between chase and local overhead views | Tab or the view button |
| Pause, resume or return | Esc |
| Navigate menus | Mouse, or Up/Down and Enter |

![At the tee with the live gate prediction and course map](Docs/first-light.png)

White dots show the path assuming transmission at every encounter. Each label shows the chance of passing that gate and the perpendicular impact energy followed by the barrier height, both in electron volts. Later predictions assume success at earlier barriers. A white ring marks where the ball should stop. A gold ring means the predicted path ends in the cup. The cup captures the ball at 3.8 course m/s or less.

The chase camera follows the ball and eases around ricochets. Disable motion effects to hold the initial viewing direction during each roll. The minimap shows all five stretches with an estimated route distance. The longer layout has its own personal best, separate from the original par-three score.

## The model

The shot model follows the turf as a series of straight rolls. Rolling resistance removes 3.6 m²/s² of energy per unit mass per horizontal metre. Climbing costs an additional 9.81 m²/s² per vertical metre and descents return that energy. The slope affects speed along the shot direction. The model keeps the ball grounded and omits sideways drift and rollback.

Rails retain 82% of speed and bumpers retain 91%. Crossing the centre of the boost strip toward the bridge raises the speed to at least 13 m/s. The trajectory preview uses the same solver as the live ball.

The game maps each course m/s to 60,000 m/s for the quantum calculation. The power meter uses total kinetic energy. At a barrier, the component normal to its face supplies the scattering energy, so an oblique shot changes the odds.

| Barrier | Height | Physical width |
| --- | ---: | ---: |
| Violet | 1.05 eV | 0.21 nm |
| Coral | 0.90 eV | 0.25 nm |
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

Each crossing samples T once. Transmission preserves velocity and reflection reverses the normal component. The wall graphics mark the interaction planes. Physical widths are independent of the rendered walls. This hybrid model treats successive encounters as independent scattering events and omits wave-packet evolution and coherent interference between barriers.

See [Fowler’s treatment of the square barrier](https://phys.libretexts.org/Bookshelves/Quantum_Mechanics/Quantum_Mechanics_%28Fowler%29/03%3A_Mostly_1-D_Quantum_Mechanics/3.01%3A_1-D_Schrodinger_Equation_-_Example_Systems) and [Texas Tech’s quantum mechanics lecture](https://www.phys.ttu.edu/~igvol/QMI_2021/Lectures/qm_in_1d_part2.pdf).

## Build and verify

Run these commands in the project directory with Godot on your path. The last test requires a graphics display and leaves player saves untouched.

```sh
godot --headless --import
godot --headless --script Tests/physics_test.gd
godot --script Tests/playthrough.gd
```

The physics suite checks reference coefficients, the threshold, angle and width effects, rolling, rails, cup capture, frame independence 5,000 varied shots and 12,000 first-gate encounters. The playthrough uses menu buttons and drag input to complete a nine-shot route, check camera framing, verify scoring and replay. The route avoids all gates by banking off the bridge rail after the boost.

To record the same route in real time, run the following with a graphics display.

```sh
mkdir -p build
touch build/.gdignore
godot --script Tests/review.gd --write-movie build/review.avi --fixed-fps 30
```

For a local universal Mac app, install the matching macOS export template. The preset uses ad hoc signing and does not notarize the app.

```sh
mkdir -p build
touch build/.gdignore
godot --headless --export-release macOS build/Qolf.app
codesign --verify --deep --strict build/Qolf.app
```

## Project layout and credits

- [Track data](game/track.gd) defines the course spans, elevations, bumpers, gate parameters and flag. The mesh, physics and map share these definitions.
- [Main scene](Qolf.tscn) loads [game state and input](game/main.gd), [procedural geometry and cameras](game/course.gd), [menus and HUD](game/interface.gd) and [shaders](shaders).
- [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) is distributed under the [SIL Open Font License](assets/Outfit-OFL.txt).
- Kenney's [Digital Audio](assets/audio/digital-audio.txt) and [Impact Sounds](assets/audio/impact-sounds.txt) effects are CC0. The four original Ogg files came from [this archive mirror](https://github.com/mge372585-png/kenney-audio-packs).
- [Godot Engine](https://godotengine.org/license/) is distributed under the MIT license. Engine and bundled third-party notices are available in the [Godot copyright file](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt).
