# Contributing

## Set up

Install [Godot 4.7.2](https://godotengine.org/download) and Python 3.12, then:

```
godot --headless --path game --import
godot --path game
```

The repository uses SHA-256 git objects, so you need Git 2.42 or later.

Read [Architecture](docs/ARCHITECTURE.md) for how the parts fit and [Requirements](docs/REQUIREMENTS.md) for what the game must do. Name requirement IDs, such as `C2`, in issues and pull requests.

## Make a change

1. Branch from `main`.
2. Keep it to one subject. Files stay under about 500 lines, with static types throughout.
3. Test the part you touched, then everything:
   ```
   godot --headless --fixed-fps 60 --path game -s res://tests/run.gd -- coat
   godot --headless --fixed-fps 60 --path game -s res://tests/run.gd
   ```
4. Write commit subjects as what the change does: "Add three washing days to the harbour jobs".
5. Add a line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md) if a player would notice.
6. Open a pull request into `main`. It merges once CI passes and it has been reviewed.

## Before a release

These take too long for every change, so CI does not run them:

```
python3 tools/soak/soak.py ~/godot/godot --hours 2
python3 tools/soak/edges.py ~/godot/godot
```

`soak.py` plays random jobs, days and modes for two hours of game time in one process, about an hour on the clock, and fails on a crash, a script error, steady growth or a job that does not come back as it was saved. It ends with a list of the jobs it really played: check that all ten are there. `edges.py` quits at every stage of loading, kills the game while it saves, runs two copies at once, pulls the window about and strains the sound mixer. With `--picture --minutes 20` the soak draws the city as well, which needs a display or `xvfb-run`. Both also run on a finished download: unpack it and give its `Turncoat.x86_64` in place of Godot (they put an `override.cfg` beside it, so use a copy), but a leak only shows with the editor's engine, because a finished download does not count its memory. `--saves game/tests/sim/old_saves` plays old saves to the end, and `--only return --when handed` leaves jobs only just after something was handed over. Run the soak alone: other work on the computer shows up in its frame times.

## Art, sound and text

Everything must be original or openly licensed. Generated assets come from scripts in `tools/`, so commit the script along with its output. Log every outside source and its licence in [CREDITS.md](CREDITS.md) in the same pull request. Never copy from other games. Never commit passwords, keys or personal details.

The README's pictures come straight from the game. When the look of the city changes, take them again with `python3 tools/pictures/take.py ~/godot/godot`, look at all nine and commit `docs/pictures/`. The moments and cameras are in `tools/pictures/take.gd`.

## Issues

Use the forms. Each issue gets one type (`bug`, `enhancement`, `documentation`, `balance`, `performance`), an `area:` label, and a `priority:` label once someone has looked at it. The labels are listed in [.github/labels.json](.github/labels.json); after changing that file, run `python3 tools/release/labels.py OWNER/REPO`.

## Build the downloads

On Linux:

```
python3 tools/release/get_godot.py ~/godot
GODOT_BIN=~/godot/godot python3 tools/release/build.py
python3 tools/release/smoke.py dist
```

`build.py` makes all three downloads in `dist/`. `smoke.py` unpacks the one for your computer into an empty folder with an empty home, goes through the first-run pages by keyboard, starts it again, checks that settings and the save last, opens every packed file and lets a bot play the first job to its end. Add `--picture` to check drawing, and `--window` to check closing the game while the title is still building its city; both need a display.

CI does the same on Windows, Linux and both kinds of Mac for every push to `main` and every pull request that touches release files. Pull requests that touch `game/audio`, `game/autoload` or `game/ui` get the Linux part. Closing the game while the title builds its city is tried in a real window on Windows and Linux only. The virtual graphics cards in GitHub's Macs, Intel and Apple silicon alike, cannot draw the game, so drawing and closing it there have to be tried by hand on a real Mac. The builds are kept for a week on the [Release workflow](https://github.com/gear-box-git/turncoat/actions/workflows/release.yml) page.

## Release

Maintainers only.

1. If the look of the game has changed, take the README's pictures again (see above).
2. Run `python3 tools/release/cut.py 1.2.3`. It moves the `Unreleased` lines in `CHANGELOG.md` under the new version and sets the version in `game/project.godot`. Read them through, then open a pull request.
3. Merge it and wait for CI to pass on `main`.
4. Tag that commit `v1.2.3` and push the tag. A tag such as `v1.2.3-beta.1` makes a pre-release.

The workflow stops if the changelog has no section for the version, if tests have not passed on that commit, or if any download fails its clean install. Otherwise it publishes the same files it tested, with checksums.
