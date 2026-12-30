# Stability record

What long and rough runs have shown, on which commit, and what they leave open. The scripts are in `tools/soak`; `CONTRIBUTING.md` says when to run them. All runs so far were on Linux with 4 cores and no graphics card.

## Long play

| Commit | Run | Length | Result |
|---|---|---|---|
| 8374a8e | Everything, headless | 2.01 h of play, 108 rounds | No crash. One logged error: a bottle with no mesh in High Wind. |
| cbe7620 | Everything, headless, seed 31 | 2.01 h of play, 112 rounds | No crash, no error. |
| c99c4aa | Menus and laundry only, headless | 15 min on the clock, 699 rounds | No error. |
| 6ce1c10 | Everything, drawn with software Vulkan | 20 min on the clock, 17 rounds | No error in play; froze while closing (fixed since, see below). |

"Everything" is a random mix of jobs by all their routes, on all days, in Replay, Time Trial and Practice, with pauses, retries, giving up, leaving while it loads, doing a job again, the title, the menus and wild button presses. Changing every setting during a job was added after the first run.

The run on cbe7620, measured each time the player was back in the laundry:

| | First round | Half way | End |
|---|---|---|---|
| Memory | 270 MB | 307 MB | 312 MB |
| Nodes | 415 | 416 | 414 |
| Orphan nodes | 0 | 0 | 0 |

Memory rises while each job's props and people are loaded for the first time, then by about 5 MB an hour. Its frame times are not given, because other tests ran beside it.

## Rough handling

| Test | Result |
|---|---|
| Killed while saving, 111 times | The last finished save was there every time |
| Full disk, read-only folder | The old save was kept and the failure was reported |
| Two copies on one slot | The one that is behind holds back and says so |
| Closed at 51 different moments, headless | All clean |
| Window from 1x1 to 1600x300, minimised, out of focus; pad lost while loading | All seven checks pass |
| Opened and closed in a window 50 times from an empty shader cache, half while loading (02ffdd4, software Vulkan) | 50 of 50 clean, but see the freeze below |

## Faults in Godot 4.7.2 that the game works round

- **Sound mixer, signal 11.** A mix that is interrupted for long enough reads volumes that were already freed. `AudioDirector.wait_for_mixer()` prevents it. With 12 games at once on 4 cores, 8 of 96 runs crashed without it and 0 of 96 with it.
- **Freeze while closing.** The engine waits forever at shutdown if low-priority background work is still queued. `Game._exit_tree()` lets the queue run out first. With such work queued, 6 of 6 runs froze without it and 0 of 6 with it. Seen once in ordinary use, after 20 minutes of drawn play. How often players would have met it is not known: the 50 window runs also closed cleanly without the fix, and so did 4 more that left at the start of a job. They show that closing works, not that the fix is what made it work.

## Not tested

Long play on a real graphics card, on Windows or on macOS; file locking on Windows; a real gamepad being unplugged.
