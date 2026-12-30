# Turncoat

A third-person parkour spy adventure. Your coat takes the colour of any wet cloth you run through, and in a city that sorts people by colour, that lets you be anyone.

![Ilo bursts through a wet red sheet on a roof, with the dome behind](docs/pictures/cloth.jpg)

You are Ilo, a dyer's apprentice in the city of Selvedge. Chancellor Mordant keeps its four quarters afraid of each other with forged letters. Take back the real ones and deliver them to the people they were written to. Run through yellow washing and the market takes you for one of its own; add blue and you are green. Colour drains as you run and as it rains, and people tell each other what they saw.

| | |
|---|---|
| ![Ilo swings on a line over the red courts](docs/pictures/swing.jpg) | ![A crowd dressed in yellow stares at Ilo's blue coat](docs/pictures/stares.jpg) |
| Climb, swing and slide over the roofs. | The wrong colour in the wrong quarter gets noticed. |
| ![Two wardens chase Ilo down a street](docs/pictures/hunt.jpg) | ![The registry job, with its goal, the colour that is wanted and the dye left in the coat](docs/pictures/play.jpg) |
| Wardens look for the coat, not the face. Change it. | Every job has several ways in, and at least one that needs no colour. |
| ![The harbour and its ships from a roof](docs/pictures/harbour.jpg) | ![The Red Dome across the roofs](docs/pictures/dome.jpg) |
| The harbour, in the blue quarter. | The Red Dome, where the judges sit. |
| ![The laundry, with its dye vats and the map of the town](docs/pictures/laundry.jpg) | ![Ilo and the town before the dome](docs/pictures/finale.jpg) |
| Home: pick a job, a day and a dye. | The last job, in the square. |

The pictures come straight from the game, unedited.

## Play

Downloads for Windows, macOS and Linux are on the [Releases page](https://github.com/gear-box-git/turncoat/releases). If it is still empty, [run the game from source](#run-from-source). Turncoat is in development, so expect rough edges; the [changelog](CHANGELOG.md) says what is new.

You need a 64-bit PC or Mac and a graphics card with Vulkan, Direct3D 12 or Metal. The downloads are not signed with a paid certificate, so Windows and macOS warn you the first time. `README.txt` in the download says what to do then, and where your saves are. The game does not use the network.

### Ways to play

- **Story.** Ten jobs, each with several ways in.
- **Play it again.** Any finished job, on any of its three washing days. Each day changes what hangs wet, the weather and the patrols.
- **Against the clock.** A finished job for the best time.
- **Practice yard.** Try every move, from the laundry, with nobody after you.

Settings has three difficulties, extra time for jumps, colour filters and bold patterns for each dye, larger text, subtitles, and hold or press-once for running and sliding.

### Controls

Every control can be changed in Settings. Prompts in the game show the keys or buttons that you use.

| | Keyboard and mouse | Gamepad (Xbox names) |
|---|---|---|
| Move | W A S D | Left stick |
| Look | Mouse or arrow keys | Right stick |
| Run and climb | Shift | RT |
| Jump | Space | A |
| Slide | Ctrl | LT |
| Let go, bow | Q | B |
| Walk gently | Alt | Tilt the left stick a little |
| Use, cut a line | E | X |
| Look closer | Right mouse button | LT |
| Mark a cloth | F | Y |
| Look back | C | LB |
| Dye flask, line hook, rain wax | 1, 2, 3 | D-pad up, left, right |
| Pause | Esc | Menu |

You earn the three tools as the story goes on.

## Run from source

1. Install [Godot 4.7.2](https://godotengine.org/download) and Git 2.42 or later, and clone this repository.
2. Import the project once, then start it:

   ```
   godot --headless --path game --import
   godot --path game
   ```

To build the downloads yourself, on Linux with Python 3.12:

```
python3 tools/release/get_godot.py ~/godot
GODOT_BIN=~/godot/godot python3 tools/release/build.py
```

They land in `dist/`. [CONTRIBUTING.md](CONTRIBUTING.md) covers tests, checking a build and making a release.

## Report a problem

Open an [issue](https://github.com/gear-box-git/turncoat/issues/new/choose) and attach `logs/godot.log` from your save folder:

- Windows: `%APPDATA%\Turncoat`
- macOS: `~/Library/Application Support/Turncoat`
- Linux: `~/.local/share/Turncoat`

If the game is slow, start it with `--measure` and attach the `benchmark.txt` it leaves in the same folder.

## Read more

- [Story and missions](docs/MISSIONS.md) (gives away the ending)
- [Requirements](docs/REQUIREMENTS.md) and [decisions](docs/DECISIONS.md)
- [Architecture](docs/ARCHITECTURE.md), [the city's layouts](docs/LAYOUTS.md), [how people notice and chase](docs/AI.md) and [sound](docs/AUDIO.md)
- [Performance](docs/PERFORMANCE.md) and [stability](docs/STABILITY.md)
- [Contributing](CONTRIBUTING.md)

## Licence and credits

The code is under the [MIT licence](LICENSE). The art and sound are made for this game by the scripts in `tools/`, apart from the openly licensed sources listed in [CREDITS.md](CREDITS.md).
