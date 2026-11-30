# Meio Nameplates

Enemy nameplates show the damage still coming from you and how many hits the mob still takes.

For WoW Forever. Does one job: hits to kill on enemy nameplates.

![Two enemy nameplates, the mouse on one with Shift held: before, plain health bars and
tooltip; with Meio Nameplates, a band per DoT and the Shadow Bolt being cast, "x11" wand shots
left, "kill" on the mob the DoTs will finish, and the tooltip naming each band in its
colour](docs/before-after.png)

## What it does

From the end of each enemy's health bar, bands eat back the damage already on its way, so the
red that stays is what the mob will have left. Beside it, `xN` more attacks to kill, or `kill`
when your DoTs finish it.

- Yellow is the spell you are casting; each DoT gets its own colour and shrinks tick by tick
- Pale is one of your main attacks: a wand shot, Auto Shot, melee swing or your main spell,
  plus your pet's damage on the mob it attacks

![A hunter's nameplates: one Auto Shot plus the wolf's damage per band, "x8" to kill, and the
mob's tooltip with Shift held](docs/hunter.png)

- Hover a mob: its tooltip counts each of your attacks; Shift adds each DoT and hit sizes
- Warlock and Mage: crowd control timers. Warlock: a soul shard icon when Drain Soul would
  finish the mob
- Works on Blizzard's and Threat Plates' nameplates, and uses DoesItDie (hiding its own plate
  marker once; `/did` brings it back) and Meio DPS when installed
- Every client language: spells are matched by ID, and damage on non-English clients comes
  from the game's spell data

WoW Forever hides the combat log from addons, so DoTs are estimated from your casts and
spell tooltips.

Settings: Esc > Options > AddOns > MeioNameplates, or `/meioplates`. New extras start off.

## Off by default, try them in Settings

- Finish-it skull: a skull in place of `x1` when one more hit kills, counting Shadowburn,
  Execute and Hammer of Wrath when you can use them now
- Target marker: the damage coming on the target frame too, and a red X when it kills
- Party DoTs: party members who run Meio Nameplates see each other's DoTs as one more band
- Plater and Platynator (beta): the bands on their health bars
- Own plates (beta): enemy plates drawn by Meio Nameplates, with threat colours, sizes by
  threat, a cast bar, raid mark, your debuffs and crowd control

## Commands

- `/meioplates help`: the commands; `/meioplates status`: your attacks and DoT colours
- `/meioplates on|off`: everything
- `/meioplates attack|pet|dots|cast|text|tooltip|cc|drainsoul on|off`: one part
- `/meioplates execute|target|party|plater|own on|off`: the parts that start off
- `/meioplates threat instance|always|off`, `role auto|tank|damage`, `sizes on|off`: own plates
- `/meioplates count auto|wand|shot|melee|spell`: what `xN` counts in
- `/meioplates shards N`: Drain Soul cue only below N shards
- `/meioplates clear`: forget the DoTs and timers; `/meioplates reset`: default settings

## Install

Use your addon manager (CurseForge, Wago), or unzip a GitHub release into
`World of Warcraft\_forever_\Interface\AddOns` and restart WoW fully.

## Feedback

Bugs, ideas or just a thumbs up: leave a comment on the CurseForge or Wago page you got it from. [GitHub issues](https://github.com/MeioNeiz/MeioPlates/issues) are welcome too.

## More Meio addons

[Meio Trainer Compare](https://www.curseforge.com/wow/addons/trainercompare) | [Meio Next Stop](https://www.curseforge.com/wow/addons/leavebutton) | [Meio Auto Rank](https://www.curseforge.com/wow/addons/meio-autorank) | [Meio Meter Hover](https://www.curseforge.com/wow/addons/meterhover) | [Meio Map](https://addons.wago.io/addons/meiomap) | [Meio Alts](https://addons.wago.io/addons/meioalts) | [Meio DPS](https://addons.wago.io/addons/meiodps) | [Meio Hub](https://addons.wago.io/addons/meiohub) | [Meio Pets](https://addons.wago.io/addons/meiopets) | [Meio Stats](https://addons.wago.io/addons/meiostats) | [Meio Bags](https://addons.wago.io/addons/meiobags) | [Meio Fixes](https://addons.wago.io/addons/meiofixes) | [Meio Flight Times](https://addons.wago.io/addons/meioflighttimes) | [Meio Tooltips](https://addons.wago.io/addons/meiotooltipfold) | [Meio Autorun](https://addons.wago.io/addons/meioautorunturn) | [Meio Mail](https://addons.wago.io/addons/meiomail) | [Meio QoL](https://addons.wago.io/addons/meioqol) | [Meio TSM Browse](https://addons.wago.io/addons/tsmbrowse) | [Meio Shards](https://addons.wago.io/addons/meioshards) | [Meionomics](https://www.curseforge.com/wow/addons/meionomics) | [Meio Spike Check](https://addons.wago.io/addons/meiospikecheck) | [Meio BiS Extras](https://addons.wago.io/addons/meiobisextras) | [Meio Buff Thanks](https://addons.wago.io/addons/meiobuffthanks) | [Meio Flare Fixes](https://addons.wago.io/addons/meioflarefixes) | [Meio Flare Questie](https://addons.wago.io/addons/meioflarequestie) | [Meio Deaths](https://addons.wago.io/addons/meiodeaths) | [Meio Ding](https://addons.wago.io/addons/meioding) | [Meio Dungeons](https://addons.wago.io/addons/meiodungeons) | [Meio Errors](https://addons.wago.io/addons/meioerrors) | [Meio Escort](https://addons.wago.io/addons/meioescort) | [Meio Guild Race](https://addons.wago.io/addons/meioguildrace) | [Meio Notes](https://addons.wago.io/addons/meionotes) | [Meio Quests](https://addons.wago.io/addons/meioquests) | [Meio Rares](https://addons.wago.io/addons/meiorares) | [Meio Rolls](https://addons.wago.io/addons/meiorolls)

## Licence

[MIT](LICENSE)
