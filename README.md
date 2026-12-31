# Lisa World

A Roblox game where players compete in short challenges that change with the time of year.
Everyone votes on the next challenge, plays it, and earns points for that season's ranking.

| Season | Dates (UTC) | Challenges |
| --- | --- | --- |
| Christmas & New Year | 1 Dec to 6 Jan | Fix the Christmas Tree, Photos with Santa, Present Hunt, New Year Fireworks (from 26 Dec) |
| Snow Days | 7 Jan to end of Feb | Snowman Race, Snowflake Rush, Penguin Paparazzi |
| Spring Bloom | March to May | Egg Hunt, Garden Race, Bunny Photos |
| Summer Beach | June to August | Sandcastle Race, Seashell Scramble, Flamingo Selfies |
| Autumn Harvest | September to November | Pumpkin Patch, Scarecrow Race, Ghost Spotting |

The season changes by itself, between rounds, when the date does.

## Play it

1. Install the tools with [Rokit](https://github.com/rojo-rbx/rokit): `rokit install`
2. Build the place: `rojo build -o LisaWorld.rbxl`
3. Open `LisaWorld.rbxl` in Roblox Studio and press **Play**.

The map is built when the game starts, so Studio only shows bare ground until you press Play.

To try another season, select **Workspace** in Studio and set its `ForceSeason` attribute to
`holiday`, `winter`, `spring`, `summer` or `autumn`. Clear it before you publish. Points earned
in a forced season are not saved.

Saving and the all-server ranking need a published place. To test them in Studio, also turn on
**Game Settings > Security > Enable Studio Access to API Services**.

## Change it

- `src/shared/Seasons.luau`: dates, colours and challenges. A new challenge that uses an existing
  mode only needs an entry here.
- `src/shared/Config.luau`: round lengths, points, distances.
- `src/server/Props.luau` and `BuildTargets.luau`: how everything looks. It is all built from
  plain parts, with no uploaded assets.
- `src/server/Modes/`: the rules of the four kinds of challenge (Collect, Build, Photo, Launch).
- `src/client/`: the on-screen display and effects.

## Check it

`lune run tests/run` checks the calendar, scoring and saving, builds every season, and has bots
play every challenge.
