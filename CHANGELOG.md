# Meio Nameplates

## 1.2.1

- Meio Pets can now check whether the Subjugate Demon warning really showed for your
  current demon, so it knows when to give its own (needs Meio Pets 1.2.3)

## 1.2.0

- Works on every client language: DoT bands, the cast band, crowd control timers and the
  Imp's attacks no longer need English spell names or tooltips. On non-English clients the
  damage comes from the game's own spell data, matched to the tooltip's numbers

## 1.1.0

- Now called Meio Nameplates: the AddOns list, Settings and chat say MeioNameplates.
  `/meioplates` and your settings stay as they were
- Fixed: Lua errors when enemy health is hidden in combat
- New, all off by default (Settings, or `/meioplates <name> on`):
  - Finish-it skull (`execute`): a skull in place of "x1" when one more hit kills the mob,
    counting finishing spells like Shadowburn, Execute and Hammer of Wrath when you can use
    them now
  - Target marker (`target`): the damage still coming from you on the target frame's health
    bar, and a red X on the portrait when it kills
  - Party DoTs (`party`): shares your DoTs with party members who run Meio Nameplates and
    shows theirs as one more band
  - Plater and Platynator (`plater`, beta): the bands drawn on their health bars
  - Own plates (`own`, beta): enemy plates drawn by Meio Nameplates, with health in class,
    reaction or threat colours, bigger target, elite and threat plates, a cast bar, raid
    mark, your debuffs and crowd control

## 1.0.1

- Fixed: a spell cast at your mouseover or focus (macros) drew on your target's nameplate;
  it now goes on the mob it was cast at
- Fixed: Immolate's cast band was missing (its damage over time was read as the whole spell)
- Fixed: a cast that failed without an error message could leave its band on the nameplate
- Works with Meio Shards for the Drain Soul shard cap

## 1.0.0

- First release: on enemy nameplates, the damage still coming from you (the spell being
  cast, each DoT tick by tick), then one of your main attacks, and `kill` or `xN` attacks
  left
- Counts in wand shots, Auto Shots, melee swings or your main spell, whichever fits your
  class; your pet's damage is added on the mob it attacks
- The mob's tooltip lists how many of each attack it still takes; Shift shows each DoT, hit
  sizes and your pet
- DoTs and channels for Warlock, Priest, Druid, Hunter, Mage, Shaman and Warrior
- Crowd control timers for Warlock and Mage; Drain Soul cue for warlocks
- Settings: Esc > Options > AddOns > MeioPlates, also from the addon compartment
- Works with Threat Plates, DoesItDie and Meio DPS
