# Qolf

![Qolf title screen](Docs/title.png)

**First Light** is a par-three hole suspended over a mountain valley. Try for an ace through two quantum barriers or take three shorter putts through the gaps.

## Play

Open `project.godot` with Godot 4.7.2 and press F5. The standalone macOS build runs without Godot. Options and personal best are stored in `user://qolf.cfg` on the local machine.

| Action | Control |
| --- | --- |
| Aim and putt | Hold the left mouse button over the intended stopping point, drag to adjust and release |
| Cancel while aiming | Right-click or Esc |
| Adjust direction and power | A/D and W/S, or arrow keys. Hold Shift for fine control |
| Putt using the current aim | Space or the Putt button |
| Switch between angled and overhead views | Tab or the view button |
| Pause, resume or return | Esc |
| Navigate menus | Mouse, or Up/Down and Enter |

![A shot with two predicted transmission probabilities](Docs/first-light.png)

White dots show the path assuming transmission at every encounter. Each label shows the chance of passing that gate and the perpendicular impact energy followed by the barrier height, both in electron volts. Later predictions assume success at earlier barriers. Aim for a cup entry speed of 3.2 course m/s or less. Rails retain 80% of the incoming speed.

## The model

The electron rolls on a flat plane in a 3D world with a constant deceleration of 3.6 course m/s². The game maps each course m/s to 60,000 m/s for the quantum calculation. The power meter uses total kinetic energy. At a barrier, the component normal to its face supplies the scattering energy, so an oblique shot changes the odds.

| Barrier | Height | Physical width |
| --- | ---: | ---: |
| Violet | 0.95 eV | 0.23 nm |
| Coral | 0.65 eV | 0.26 nm |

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

The physics suite checks reference coefficients, the threshold, angle and width effects, rolling, rails, cup capture, frame independence and 12,000 direct shots. The playthrough uses menu buttons and projected pointer input to finish the safe route and verify scoring and replay.

For a local universal Mac app, install the matching macOS export template. The preset uses ad hoc signing and does not notarize the app.

```sh
mkdir -p build
touch build/.gdignore
godot --headless --export-release macOS build/Qolf.app
codesign --verify --deep --strict build/Qolf.app
```

## Project layout and credits

- [Main scene](Qolf.tscn) loads [game state and input](game/main.gd), [procedural geometry and cameras](game/course.gd), [menus and HUD](game/interface.gd) and [shaders](shaders).
- [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) is distributed under the [SIL Open Font License](assets/Outfit-OFL.txt).
- Kenney's [Digital Audio](assets/audio/digital-audio.txt) and [Impact Sounds](assets/audio/impact-sounds.txt) effects are CC0. The four original Ogg files came from [this archive mirror](https://github.com/mge372585-png/kenney-audio-packs).
- [Godot Engine](https://godotengine.org/license/) is distributed under the MIT license. Engine and bundled third-party notices are available in the [Godot copyright file](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt).
