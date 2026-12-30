# Audio

All sound is synthesised by the scripts in `tools/audio` (NumPy and SciPy, encoded with ffmpeg). No samples, no outside material.

## Ilo's theme

4/4, D minor with a raised fourth. A leap of a fifth (the jump), a sly half-step under it (the coat turning), the leap again a third higher, then higher, then a sidelong walk home.

```
Dm                            G/D                               F                             Am
D4:.5 A4:1.5 G#4:.5 A4:.5 C5:1 | B4:.5 A4:.5 G4:1.5 F4:.5 E4:1 | F4:.5 C5:1.5 B4:.5 C5:.5 E5:1 | D5:.5 C5:.5 A4:3 |
Dm            Bb                 Gm                C                A7                                        Dm
D4:.5 A4:1 D5:1.5 C5:.5 Bb4:.5 | A4:.5 Bb4:.5 A4:.5 G4:.5 F4:1 G4:1 | G#4:.5 A4:1 F4:.5 E4:.5 C#4:.5 E4:1 | D4:3 r:1
```

`pitch:length in beats`, `r` is a rest. The finale and credits end on it in D major. Every quarter bends it to its own metre.

| Track | Metre, tempo, key | Lead | Loop |
|---|---|---|---|
| yellow | 4/4, 112, D minor (raised 4th) | oud | 102.9 s |
| red | 4/4, 88, G minor | low double reeds, frame drum | 98.2 s |
| blue | 6/8, dotted quarter 66, A minor | concertina, bowed bass | 101.8 s |
| green | 7/8 (3+2+2), eighth 208, G major / E minor | wooden flute, harp | 96.9 s |
| rain_escape | 4/4, 138, D minor | all in turn | 97.4 s |
| finale | 4/4, 104, D minor to D major | one stem per quarter | 92.3 s |
| purple_room | 4/4, 56, D minor | viol, harp, glass | 102.9 s |
| hub / title | 3/4, 80, F / 4/4, 66, D minor | harp, concertina / flute | 90 / 87.3 s |
| credits | 4/4, 104 | everyone, once each, then together | 135 s, no loop |

Quarter stems: `bed`, `rhythm`, `lead`, `speed` (sprint), `suspicion` (Noticed), `chase` (Wanted, Washed). Bed, rhythm and lead together sit near -16 LUFS. `tone` in `Song` is one EQ given to every stem of a track, so the balance between them stays; `CHASE_EQ` keeps the chase from piling up under 100 Hz. Red and the Purple Room are meant to be the darkest, about 2 to 6 dB under the others above 2 kHz, no more. Tails and reverb are wrapped round the loop when rendered, so there is no seam.

## Build

```
python3 tools/audio/build.py            all of it
python3 tools/audio/build.py list       names
python3 tools/audio/build.py red:lead   one stem; also sfx_feet, voices, ambience:rain ...
python3 tools/audio/check.py [track]    loudness, true peak, octave balance, seam, beat grid, key
python3 tools/audio/check.py files      clipping and total size of every file
```

Every build rewrites `game/audio/audio_manifest.gd`, the only list of files the runtime uses. `score.py` holds the notation and the players, `strings.py`, `lines.py` and `perc.py` the instruments, `foley.py` the effect parts.

## Runtime (`Audio`)

`game/audio/audio_director.gd` listens to `Events`; most systems need no direct call.

| Call | Use |
|---|---|
| `music(track)` | a track above, `"city"` to follow the quarter, `""` for silence |
| `stinger(name)` | complete, failure, caught, noticed, wanted, washed, hunt_lost, letter, objective, checkpoint, change, mix, quarter_* |
| `play_ui(name)` | move, confirm, back, error, toggle, slider, page, pause, stamp, record, mark_on, mark_off, zoom_in, zoom_out |
| `play(name, pos, db, pitch)` | any effect; with no position it is not placed |
| `loop(id, name, level, pos)` | named loop, e.g. `dyes_loop`, `fountain_loop`; level 0 ends it |
| `set_place(place)` | none, city, attic (laundry), dome (sealed rooms): ambience and echo |
| `finale_join(quarter)`, `finale_reset()` | bring a quarter's instrument into the finale |

- `quarter_entered` starts `"city"` if nothing else was asked for. A named track stays until the next `music()` call.
- `mission_event`: `ui {sound}`, `sound {name, pos}`, `job_complete`, `job_failed`, `letter_taken`, `letter_delivered {quarter}`.
- The title, the laundry and the credits start their own music, place and vats (`SCENES`); a new job starts silent and the first `quarter_entered` brings the city in.
- Found by themselves as they enter the tree: `MissionThing` (a sound by what it looks like and says, or `sound` in its data), `SwingLoad` (`crane_ready` 1.3 s before it moves off, winch, rope), `Bucket`, `Crowd`, fountains of the `City`.
- `JobCues.WORDS` lets the words of a thing choose the sound before its look does ("Put out", "Hoist", "Lift the lid"). A letter that moves by itself flutters (`paper_loop`) for as long as it flies. `goose_honk` is for jobs to send with `mission_event` `sound`; it carries about 100 m.
- Rain: a ray from the player looks for a roof within 7 m; under one the rain falls back by 10 dB and `rain_eaves` drips close by.
- `LifeCues`: hives, a galley, dripping nets and hoists, from the `life` a layout lists (gulls call `Audio` themselves). `HandCues`: sweeping, folding, sellers' calls and single gasps at fixed seconds of the clip a person near by is playing (`CLIPS`; add a line there for a new clip), and a warden's helmet, whose bounces and rolling are read from how it moves.
- A gathered square (`Crowd.gather`) has a hum of its own that grows with the people and with each quarter's letter. Words in quotation marks are read aloud: the square hushes from the moment the thing is used until the line ends. The fourth letter gets the whole square's cheer. People who step aside within 9 m of the ear shuffle (`part_loop`).
- `RunCues`: a clean run plays a tune. The player's own `chain` says what counts and when it breaks; take-offs sing at once although the chain counts them on landing. Without one, a link is any `jumped` but a standing one, or roll, vault, mantle, slide, banner, swing, wallrun, or cloth touched at speed. From the second link on, each plucks the next higher note of the chord the music is on (`chords` in the manifest), on its next small beat, up to 0.17 s after the move's own sound. A landing plays the bass note. Under 2 m/s on the feet or hanging for 0.7 s, or 4 s with no link, ends the chain quietly; stumble, caught and fallen end it with a dead string and drop the `speed` stem. The notes get quieter over a long chain and over an evening of running, and recover with rest (`CHAIN_FADE`, `LONG_FADE`); the setting `run_notes` turns them off, but not the stumble. `Player.timed` plays `run_timed` at once, off the beat and even with the notes off: two quick glass notes that say this was the good moment.
- `CrowdCues`: steps of the five nearest neighbours, wardens' boots up to 36 m, a murmur placed where the people are that turns to whispers when Ilo is wanted, a gasp when a change is seen, a cheer for each letter in the finale.
- `DangerCues`: a stare rings from whoever stares, a warden's first look knocks, a bucket is heard coming up. See the table below.
- Starting an Ogg costs about 0.5 ms, plain samples almost nothing. `SoundPool.warm_up()` therefore has a worker unpack every sound up to 1.5 s while a job begins; loops stay packed (their names must end in `_loop`) and wait, paused, for a minute after they fade. Crowd and danger cues look at 40 people a frame.
- `wait_for_mixer()` runs at the start of every frame. Do not remove it: without it Godot 4.7.2 can crash in the mixer thread when frames are much faster than the mixer (`AudioServer` frees a sound's bus volumes two frames after replacing them).
- Layer changes wait for a bar line; chase and suspicion wait only for a beat. Tracks cross-fade from a bar line.
- Buses: Master, Music, Sfx, Voice, Ambience, Reverb, Speech. Story lines, whispers, shouts, wardens, and all talk while Ilo is noticed go to Speech, 5 dB up; compressors on the others listen to it and give way (`YIELDS`). Speech must stay the last bus, because the mixer goes from last to first. It sends to Voice, so the voice volume covers it.
- `tools/audio/mix` records each bus of a running scene and says how far those lines stand above everything else: `sh tools/audio/mix/mix.sh <godot> market rain chase run reading`. Aim for 4 dB or more.
- Placed sounds reach Reverb through areas round the ear, one for each bus with placed sounds, on physics layers 20 to 23 (`SoundPool.ECHO`). In Godot 4.7.2 a sound inside a reverb area is sent to its own bus only if the area overrides the bus by name; without that it is heard only as echo, 20 dB down. A new bus for placed sounds needs an area of its own.
- `vol_sfx` also sets ambience.

## Dangers by ear and by eye

Nothing may be known only from its sound or only from the picture. A new danger needs a line here with both.

| Danger | By ear | By eye |
|---|---|---|
| People begin to stare | `stare_loop` from the one who stares, from the first moment; louder and up to a fifth higher until a warden shouts | eye over the head, arrow on the ring when out of view, filling eye by "Wanted" |
| A warden's eyes find the coat | `warden_look` from the warden, once until it has looked away for 6 s; then "noticed" and a line | the same eye or arrow; the warden turns and stares |
| Whispers pass a description on | whispering voices | three dots over each speaker |
| Seen while changing colour | `danger` from the witness, gasp | sign "Has seen you change" |
| Wanted, washed | shout, sting, chase music, tense murmur | red panel, sign over the shouter |
| A warden closes in | boots to 36 m | red eye or arrow while it sees Ilo; a plain mark on the ring when it does not |
| A bucket comes up | `bucket_raise`, 0.4 s before the water leaves; then `bucket_throw` and where it lands | the warden's arm, the shouted line; a pail over the head and on the ring |
| The coat is about to set | drips, `drying` 2 s before, `dried` | meter "Still wet"; it blinks for those 2 s |
| The dye runs out | `heart_drip` from 20 %, faster and louder; `expired` | "Dye left" blinks from 15 %, from 20 % |
| A gust | `gust`: rises for 1.4 s, blows for 2.4 s | sign "Gust coming" for anyone above 3 m or in the air |
| A guard loses patience | the warning, then a shout 2.5 s later | subtitle, sign over the guard |
| Purple gone in a sealed room | `danger`, once a second | sign "Five seconds!", then "Four" down to "One" |
| The hunt is over | "hunt lost" sting, music calms | "Wanted: nobody" |

By ear alone one can tell that a danger is there, what it is, where it comes from and how soon it falls due. The city itself, its ledges, lines and colours, has to be seen.

## Voices

Speech is a wordless murmur; subtitles carry the words. Talk carries about 30 m, whispers 16 m, shouts 95 m, so a shout can be followed by ear as it spreads. `VoiceCast` picks the take whose syllable count is closest to the line. A person sounds like `ilo`, `oda`, `mordant`, `judge` or `warden` if a `voice` meta, `model` or `person_name` says so, or if in group `warden`; everybody else is given one of six neighbours and keeps it.
