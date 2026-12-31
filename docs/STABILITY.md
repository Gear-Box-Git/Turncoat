# Stability record

What long and rough runs have shown, on which commit, and what they leave open. The scripts are in `tools/soak`; `CONTRIBUTING.md` says when to run them. All runs so far were on Linux with 4 cores and no graphics card.

## Long play

| Commit | Run | Length | Result |
|---|---|---|---|
| 9f55e60, the candidate for 1.0.0, **as a finished Linux download** | Everything, headless, seeds 2001, 2008 and 2009; leaving jobs only, seeds 2002 to 2005, 2007 and 2010; ten alpha saves played to the end | 10.5 h of play in ten runs, 188 rounds, all ten jobs on all three days | No crash, no freeze, no script error. Left and taken up again 125 times, always as saved. Memory is not counted in a release build; see below. |
| 9f55e60, the project folder | Everything, headless, seeds 2008 and 2009, to count memory | 4.1 h of play in two runs, 98 rounds, all ten jobs | No crash, no freeze, no script error. Memory level: it rose by 0.6 and 0.8 MB an hour in the second half. |
| 9f55e60, the same files as above | Drawn with software Vulkan, seeds 2006, 2011 and 2012 | 49 min on the clock, 19 min of play in three runs, 8 rounds, five jobs, 8 times left and taken up again | No crash, no freeze, no script error; closed cleanly by itself each time. |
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

**The runs on 9f55e60.** Except for the memory count, these did not use the project folder but the game as a player gets it: the release engine and `Turncoat.pck`, made with `tools/release/build.py --only linux` from that commit. GitHub's own copy of the files could not be fetched from the test computer. Two builds of that commit made here were not the same byte for byte: 16 small scene files of 1947 differed, at the same size, and everything else was equal. So a checksum names one build, not the commit. These were run:

```
f9bce5791e79aa734564eef18a384cbe542056687bb9acb6539da9ddf88e3b87  Turncoat-1.0.0-linux-x86_64.tar.gz
f717ab812ca3d43ec085f20c5a7cc9a01de9b3ca5235dc6a4eca069807a39f00  Turncoat.pck
d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63  Turncoat.x86_64
```

Of the 125 times a job was left, 35 were while something was carried, 21 just after it was handed over (in First Wash, Before Noon and The Hidden Book; in High Wind the hand-over ends the job), 18 with the finale's big cloth, 22 with some errands done, 20 with a warden's helmet off, 5 while following somebody and 4 at any other moment.

A release build does not count its own memory. What the system gave it went from 606 to 645 MB in the second half of one long run and from 627 to 658 MB in the other, which looks like a leak. It is not one in the game: the same two seeds on the same commit with the editor's engine, which does count, stayed between 335 and 337 MB and between 349 and 351 MB for the whole second hour, while the system's number moved up and down by more than that. The rest is most likely memory that was freed but not yet given back; that was not looked into.

**Saves from the alpha.** 0.2.0-alpha.1 made 123 saves, one for each part of each job on each day. All of them loaded in 4be6e7b, and the test player finished the job from every one. A save holds the number of the part, and the jobs have more parts now, so most players come back to an earlier part than they left, or a similar one. The ten kept ones were also finished in the 9f55e60 download. They are in `game/tests/sim/old_saves` and a test loads them.

## Rough handling

| Test | Result |
|---|---|
| Killed while saving, 111 times, and 22 times in the 9f55e60 download | The last finished save was there every time |
| Full disk, read-only folder | The old save was kept and the failure was reported |
| Two copies on one slot | The one that is behind holds back and says so, also in the 9f55e60 download |
| Closed at 51 different moments, headless, also in the 9f55e60 download | All clean |
| Window from 1x1 to 1600x300, minimised, out of focus; pad lost while loading | All seven checks pass, also in the 9f55e60 download |
| Opened and closed in a window 50 times from an empty shader cache, half while loading (02ffdd4, software Vulkan) | 50 of 50 clean, but see the freeze below |

## Faults in Godot 4.7.2 that the game works round

- **Sound mixer, signal 11.** A mix that is interrupted for long enough reads volumes that were already freed. `AudioDirector.wait_for_mixer()` prevents it. With 12 games at once on 4 cores, 8 of 96 runs crashed without it and 0 of 96 with it. In the 9f55e60 download 0 of 48 crashed with it.
- **Freeze while closing.** The engine waits forever at shutdown if low-priority background work is still queued. `Game._exit_tree()` lets the queue run out first. With such work queued, 6 of 6 runs froze without it and 0 of 6 with it. Seen once in ordinary use, after 20 minutes of drawn play. How often players would have met it is not known: the 50 window runs also closed cleanly without the fix, and so did 4 more that left at the start of a job. They show that closing works, not that the fix is what made it work.

## Not tested

Long play on a real graphics card, on Windows or on macOS; file locking on Windows; a real gamepad being unplugged.
