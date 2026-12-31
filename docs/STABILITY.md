# Stability record

What long and rough runs have shown, on which commit, and what they leave open. The scripts are in `tools/soak`; `CONTRIBUTING.md` says when to run them. All runs so far were on Linux with 4 cores and no graphics card.

## Long play

| Commit | Run | Length | Result |
|---|---|---|---|
| 4be6e7b, jobs frozen for 1.0.0 | Everything, all ten jobs on all three days, at all three difficulties, headless, seeds 1001, 1002 and 1004, and Under Glass alone, seed 1005 | 7.0 h of play in four runs, 151 rounds | No crash, no freeze, no script error. Memory rose too much for the script in the first two runs, because of the test, see below; level in the other two. |
| 4be6e7b | Everything, drawn with software Vulkan, seed 1003 | 115 min on the clock, 40 min of play, 28 rounds, all ten jobs, 18 of the 30 job days, 12 times left and taken up again | No crash, no freeze, no script error; closed cleanly by itself. Video memory level at 427 MB from half way. |
| be047b9, the files of 0.2.0-alpha.1 | Everything, all ten jobs on all three days, headless, seed 11 | 2.00 h of play, 112 rounds | No crash, no freeze, no script error. The memory check failed; the cause was the test, see below. |
| be047b9 | Everything, drawn with software Vulkan, seed 47 | 2 h on the clock, 24 min of play, 44 rounds, all ten jobs, 17 of the 30 job days | No crash, no freeze. Two script errors in the loading screen, harmless and fixed since. A time limit outside the game stopped it 5 seconds before its end, so it did not get to close by itself; a run of 9 minutes did, cleanly. |
| 8374a8e | Everything, headless | 2.01 h of play, 108 rounds | No crash. One logged error: a bottle with no mesh in High Wind, fixed since. Which jobs were played was not recorded. |
| cbe7620 | **First Wash, day 0 only**, headless, seed 31 | 2.01 h of play, 112 rounds | No crash, no error. |
| c99c4aa | Menus and laundry only, headless | 15 min on the clock, 699 rounds | No error. |
| 6ce1c10 | **First Wash, day 0 only**, drawn with software Vulkan | 20 min on the clock, 17 rounds | No error in play; froze while closing (fixed since, see below). |

"Everything" is a random mix of jobs by all their routes, on all days, in Replay, Time Trial and Practice, with pauses, retries, giving up, leaving while it loads, doing a job again, the title, the menus and wild button presses. Changing every setting during a job was added after the first run, and leaving a job in the middle and coming back to it for the alpha.

**What the runs marked First Wash did not cover.** This file first called them "everything" too. They were not: the script handed the game an option, `--job`, that the game reads itself, so every round fell back to the first job on its first day. The other nine jobs, the other two days and taking up a saved job were not tested by them. The runs that changed every setting before the alpha had the same fault. The script now uses another name, writes down which job each round really played, and fails if that is not the one it asked for.

In the alpha run each job was played on each day, for 10 seconds (Under Glass, first day) to 10 minutes (First Wash, second day). In 18 rounds a job was left in the middle of a part and taken up again, from the safe point or by closing and loading the save. It always came back as it was saved, losing at most the part in hand.

The alpha run, measured each time the player was back in the laundry:

| | First round | Half way | End |
|---|---|---|---|
| Memory | 240 MB | 332 MB | 342 MB |
| Nodes | 423 | 424 | 425 |
| Orphan nodes | 0 | 0 | 0 |

In the drawn run video memory was 343 MB after the first job, 436 MB from the middle and 467 MB at the end, in steps and level between them. The city was drawn in one frame of 20, because there was no graphics card.

Memory rises while each job's props and people are loaded for the first time. After that it rose by 13.8 MB an hour, over the 12 MB the script allows. That came from the test setting the text size to random values between the slider's steps: every new size keeps its letters in memory. With the text size left alone, 40 rounds of changing all other settings stayed between 239 and 241 MB. The script now uses the slider's eleven sizes. Frame times are not given, because other tests ran beside it.

**The runs on 4be6e7b.** A job was left and taken up again 83 times, and came back as saved every time: 17 times while something was carried, 5 while following somebody, 23 with some of a part's errands done, 20 just after a sheet had come down on the nearest warden and his helmet was off, 7 with the finale's big cloth, and 11 at any other moment. Even the slider's eleven text sizes make memory grow, by about 50 MB until each has been used, and then no further: 53 rounds of changing settings and 201 of menus both levelled off. The script now tries new sizes only in the first half, which it does not judge. With that, the third run went from 344.3 MB half way to 344.7 MB at the end.

**Saves from the alpha.** 0.2.0-alpha.1 made 123 saves, one for each part of each job on each day. All of them loaded in 4be6e7b, and the test player finished the job from every one. A save holds the number of the part, and the jobs have more parts now, so most players come back to an earlier part than they left, or a similar one. Ten of these saves are kept in `game/tests/sim/old_saves` and loaded by a test.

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
