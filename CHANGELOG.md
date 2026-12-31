# Changelog

What players and contributors will notice, newest first. Follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org).

## [Unreleased]

## [1.0.0] - 2026-12-31

The whole game: ten jobs, each on three washing days and with at least three ways in, one of them without any colour. Story, Replay, Time Trial and Practice, three difficulties, and the laundry to come home to.

A save from 0.2.0-alpha.1 still works. The jobs have more parts now, so you may come back a little earlier in a job than where you left it.

An automatic test player finishes every job on every day by every way in, and long runs of many hours have found no crash. What it can't tell is how the game runs and sounds on your machine:

- **Speed.** Nobody has measured it on a real graphics card yet. If it is slow, choose a lower quality in Settings. Please start the game with `--measure`, let it run for a minute and a half, and share the `benchmark.txt` it leaves in your save folder. It names your hardware, not you.
- **Macs, sound and gamepads.** They pass our automatic tests, but nobody has yet told us how they feel from start to end.
- **Anything odd.** Please [open an issue](https://github.com/Gear-Box-Git/Turncoat/issues).

### Added
- More to do in all ten jobs: look the place over from a roof, ask people, run errands in any order, follow somebody unnoticed, shake off a hunt. Places, people and guards move with the washing day.
- Hints that come only when somebody is stuck, and leave the colours to be worked out.
- Perches up the harbour mast, on beams and on the tallest towers that count as finds.
- The last job is now the longest, in three acts: six coats pressed on Oda's big cloth, four letters read aloud, then a chase with the cloth and a climb to hang it between the towers of the dome.
- Goals high above the street show where the way up begins.
- An old sail to slide down from the mast in High wind.
- A full square for the last job: people make way for a runner and change coats as each letter is read.
- Limewash in pink, ochre, pale blue and white, no two neighbours alike, with more bare brick, deeper windows, a chimney on nearly every roof, and tall houses and works chimneys behind the town.
- Townspeople wear long and short coats, coat-dresses over plain skirts, and waistcoats with shirt sleeves.
- Thrown water is clear and breaks into drops. Letting go of a line or rolling out of a drop at the right moment shows in how Ilo moves.
- Sounds for the new jobs: lamps put out, a flag run up, a crane that rattles before it moves off, letters fluttering over the roofs, rain heard from a dry doorway and a crowd that shuffles aside.
- Ivy hangs from some eaves, and weeds have taken root where roof tiles broke.
- If the graphics driver is too old to show the colours right, the title says so and what helps.
- One more decision in five jobs: a seal for the notice, a second visit to a crane that has grown wary, ropes to tie in the storm, a place for Oda's ribbons, and somebody to hear the last letter first.
- Five jobs have one more thing to do: overhear a merchant with two prices, muffle alarm bells before a theft, look for words under bread crumbs, listen to two neighbours at a gate by night, and carry seedlings across the square.
- In Before noon, work out from what people heard which of three baskets the goose is in. In The swinging crane, follow the clerk with the receipts.
- What the jobs ask for looks like what it is called: a goose in his basket, alarm bells that can be muffled, seedlings, a ledger, notices, marked crates, a lamp snuffer, receipts, writing desks.

### Changed
- In the first two jobs a warden's first grabs slip off the wet coat, and in the first the hunt starts later. On the gentle setting the first two grabs miss in every job.
- Nothing in a job hangs in the air or sticks out of a wall, things are carried on open palms, and what is handed over stands at that person's feet.
- With the view pressed against a wall, Ilo and passers-by turn see-through instead of filling the picture.
- People with a name have the same face, hat and clothes in every job and on every day, and look the way their lines describe them.
- In the Purple Room the goal sign leads through the front door and up the stairs.
- Errands done within a part of a job stay done when you close the game or go back to the last safe point.
- Whoever is caught twice in the same place is let out on the side of the goal.
- The first two jobs have fewer wardens on their first day.
- The practice yard says which key to press and points to the nearest place to try each move.
- The first time you are caught, turn a new colour or could use the flask, one line says what to do. Signs never double up, and never point to cloth that would give you away.
- Windows in narrow, shaded streets are dark by day instead of pale grey. Lit rooms still glow at night.
- Clear days have whiter sunlight, so pale houses look white instead of yellow. Shadows have crisper edges, and stone ledges look like stone.
- Hanging cloth falls in deep, close folds, at rest and when somebody runs through it.

### Fixed
- Nobody stands inside a pillar on the square any more, or walks through a pile of crates, a cypress or the corner of a house on the way to a ladder.
- When you look a place over, the goal sign goes on to the next lookout once this one has nothing left to show. In Running orange the first lookout shows enough on its own.
- On the second day of The letter-writer the pen case lies on a crate, not inside it.
- Dark blots on headscarves, and white specks in the hems of deep yellow clothes.
- Dark lanes at night are no longer black: you can see where they go, who stands in them and what colour your coat is. Dark is still safe, and lamps still stand out.
- Whatever Ilo hands over leaves his hands: the pears, the goose, the snuffer. He used to walk on with it in his arms.
- Tamsin no longer walks through crates on her way out of the jail.
- On the second day of Running orange no warden walks through the lane where orange is mixed.
- Wardens' helmets, townspeople's hair and long skirts hold up from every side, close by and through the spyglass: no scalp through hair, no skirt through a coat, no crumpled brass.
- A warden who loses his helmet under a falling sheet walks over, picks it up and puts it on. It used to fly back and hang in the air beside his head.
- A lost helmet stops at the edge of the quay or a roof, and never rests inside a step. It used to fall for ever.
- On Low quality, scalp no longer comes through hair, and a warden far off no longer wears a helmet that lies in the street.
- Baskets are held against the chest, coats cover the hip in a slide, and people far off have whole shoulders.
- Under a sloping roof Ilo climbs on from the lower lip to the roof. He used to leap and catch the same lip again and again.
- Somebody who has the job to offer and small talk too offers the job first.
- What Ilo carries no longer lies on the ground as well, and is still in his hands after loading a game.
- A judge's golden stole lies on the robe at every step, instead of sinking into it.
- The second child in the chase looks like a child, not a small old man.
- People sit with their skirts over their laps, and eat apples with their mouths.
- Street lamps keep their roofs when seen from above, barrels and dye tubs no longer let daylight through, and stalls, baskets and the gull's nest have the sides they were missing.
- Running through wet cloth no longer makes the picture hitch for a moment as the dye splashes.
- Stone no longer shows through the lowest row of tiles on pitched roofs.
- Signs no longer lead you to cloth that would give you the very coat the wardens are after.

## [0.2.0-alpha.1] - 2026-12-30

The first build to download, for trying the game early. Expect rough edges, and expect things to change.

An automatic test player has finished all ten jobs, on every washing day and by every way in. These still need people:

- **Speed.** Nobody has measured it on a real graphics card yet. Please start the game with `--measure`, let it run for a minute and a half, and share the `benchmark.txt` it leaves in your save folder. It names your hardware, not you.
  - Windows: `Turncoat.exe --measure`
  - Linux: `./Turncoat.x86_64 --measure`
  - macOS: `Turncoat.app/Contents/MacOS/Turncoat --measure`
- **Macs.** The Mac build installs and plays through in our tests, but only without a picture. Nobody has seen it on a real Mac's screen yet, so please tell us what you see.
- **Sound and gamepad.** Nobody has listened to the whole game or played it with a gamepad yet.

The game is not signed with a paid certificate, so Windows and macOS warn you the first time you open it. `README.txt` in the download says what to do, and where your save folder is. Please report problems under [Issues](https://github.com/gear-box-git/turncoat/issues).

### Added
- Windows with rooms behind them: curtains, furniture, a pot or a cat on the sill, the sky in the upper panes, and at night some lit, each by its own lamp.
- Houses that stand in the ground: stone gutters, base courses, worn doorsteps, weeds, dirt along the walls and hollows that fill with rain.
- The coat: wet cloth dyes it, two primaries mix, and dye drains with pace and rain.
- Parkour movement: vaults, climbs, wall runs, line swings, banner slides, awnings and rolls.
- Coats and skirts lie over the legs, hands and feet hold on to what they climb, dye wicks up from the hem, and Ilo's coat darkens in rain.
- Greatcoats part round the stride and stream behind a run, and townspeople differ in height, build, skin, hair, hats, shawls and aprons.
- The city of Selvedge: four connected quarters, each with its own colour and pattern.
- Townsfolk and wardens who spread a description from person to person.
- Ten jobs, each with three washing days and several ways in.
- The laundry hub, menus, HUD, settings and three save slots with backups.
- Original score, sound and voices.
- A clean run over the roofs plucks a rising tune in the music's key, and a stumble stops it. The notes soften the longer you run, and a setting turns them off. A well-timed release or roll rings like glass.
- Sellers call, brooms sweep, washing is shaken out, bees hum, a galley cooks, and a warden's helmet clanks and rolls. The full square hushes for each letter and answers louder every time.
- Music and street noise make room for lines, whispers and warnings that matter.
- Dangers can be told by ear: a stare rings from whoever stares, a warden's first look knocks, a bucket sloshes as it comes up, and a gust is heard rising.
- Downloads for Windows, Linux and macOS, each installed clean and played before release.
- Walls, setts and flagstones at real scale up close, props that sit on the ground, and haze that parts near roofs from far.
- Rain that streaks, rings in the puddles and shines; lantern pools at night; warm, dimmer rooms.
- People with expressions: eyes turn before heads, faces suit the moment, and there are gestures for calling, folding, pointing, gasping and catching.
- Life in the street: sellers call to passers-by, washing gets folded on doorsteps, wardens shade their eyes, and whoever sees your coat change gasps, then points.
- Cut sheets that billow down and drape over whoever is below.
- The Red Dome from inside: sun through its windows, a dark gallery, a lamp in the crown and an eye of sky over the Purple Room table.
- A benchmark, `Turncoat --measure`: ninety seconds through the busiest places, then frame rates, a saved text file and the quality that suits the computer. "Keep it at 60" lowers the sharpness for a moment when the picture falls behind.
- Low and Medium quality ask much less of the graphics card and look nearly the same, with patches of shade under people and shadowed streets below the roofs.
- The bottle with the letter in "High Wind" can be seen.
- Streets lie in real shade between bright roofs: darker the narrower they are, with a little warmth on the walls that face the sunny side. Soot gathers under ledges and eaves. Paving is dark grey stone, the haze keeps its distance, and the sky is paler.
- The Purple Room looks out on sky and far roofs, and the white cloths on climbs show at night.
- Awnings and stall canopies lie on their frames, dip under a landing and swing down when they give way.
- Dye patterns that read in sun, shade and rain with any kind of colour blindness; "Bold patterns" makes them stronger on cloth and roofs.
- Harbour and gardens: a lit lighthouse, a mole, a dyers' barge, an old glasshouse, a goose cut from a hedge, and streets that change with the washing day.
- Water with depth, glints and foam at the quay, a cheaper version for low settings, planked boats that rock at anchor, and lawns with worn paths, clover and long grass.
- More ways up from low roofs in the harbour and gardens, climbs in pale rope and wood, gulls that take off as you pass, bees, butterflies, galley smoke, and something to find for whoever climbs high.
- Lanes with something to come across: a whale half painted on a wall, fish hung to dry over an interested cat, lemons trained along a garden wall, a hedge goose with her goslings, and a supper left under a lantern. Two places that no job points to are remembered if you find them.
- Market and courts: a noon clock tower, a tiled well, quarter gates, trade signs, a bell over the campanile, a court front and scales, a barred jail, a grand door and hall for the Red Dome, and three different washing days for each.
- A striped white cloth is tied to every ladder, trellis and net: if it has one, you can climb it.
- No gaps beside the Red Dome's windows, and a straight gold rail round the Purple Room.
- The Purple Room has a carpet, candles, and the four quarters' cloths on its wall. The Chancellor's portrait is a proper old painting, and the square's pillars and painted ring are worn by weather and feet.
- Market stalls sell fruit you can tell apart up close and cloth that lies in real folds, and no two chalk walls show the same drawings.
- Timbers sticking out of two walls in the courts now go all the way to the roof, and every low one leads somewhere.
- Every roof in the market and the courts has at least two ways on, and a house one floor up that looks within reach is.
- Four flat roofs in the market and the courts are lived on: a garden with a scarecrow, a judge's deckchair and washed wigs, a lookout who knits, and racing pigeons. Each is one line of vault, slide and leap to the next roof.
- Something to find at the top of the campanile and the noon tower, and a ladder up the noon tower.
- Walls in the market and the courts tell small stories: chalk games, a coat on a peg, a mended crack, a doorway bricked up long ago, dye run down from a sill.
- The title plays over the live city, and a short first-run page sets text size, brightness, quality and difficulty.
- Pick the flask's dye at home; tool counts, keys and the wax timer sit under the coat meter.
- The job map lists each way in, letters and rewards, and Oda has advice for every job.
- Menus on a gamepad: a steady stick, held directions repeat, and the right stick scrolls.
- A real map of Selvedge for choosing jobs: every house, lane and garden, with the ways in you have found ticked.
- One page at the end of a job: your time against your best on each washing day, ways in, what is new and the next job. One press tries again.
- "Start the job again" in the pause menu while playing against the clock.
- A page with the numbers after measuring this computer, and one button to use the quality that suits it.
- Text size goes up to 200%, and the arrow keys turn the view, so the city can be played without a mouse.
- The loading screen keeps moving while a day in the city is built, and leaving the title no longer freezes.
- A job pauses when you switch to another window.
- The first ten minutes explain themselves: one key at a time on the first roof, a wet sheet on the way to the first goal, and a laundry that shows only what a new player can use.
- Oda never raises the alarm on Ilo, and people in the street keep quiet while the story is being told.
- Dangers you can hear can be seen too: a pail over a warden about to throw, footprints for one running up from behind, and a coat meter that blinks when the coat is about to set.
- The game no longer hangs now and then while closing.
- Saves look after themselves: two running copies cannot overwrite each other, a file that cannot be opened is put aside, and the game says so whenever something had to be rescued.
