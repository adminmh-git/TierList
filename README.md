# TierList

A World of Warcraft: Forever addon for your own S/A/B/C gear lists per slot. You keep one list per build or character. It shows where each item comes from, marks items in tooltips, and tells you when a drop is worth a Need roll.

## Install

### With WowUp-CF (recommended, gives you an Update button)

The CurseForge app does not support WoW Forever. [WowUp-CF](https://github.com/WowUp/WowUp.CF) does.

1. Open WowUp-CF and pick **World of Warcraft: Forever** at the top.
2. Go to **Get Addons**, then **Install from URL**.
3. Paste `https://github.com/adminmh-git/TierList` and install.

New versions then appear under **My Addons** like any other addon. Click **Update** to install them.

### Manually

1. Download `TierList-<version>-forever.zip` from the [latest release](https://github.com/adminmh-git/TierList/releases/latest).
2. Extract it into `World of Warcraft\_forever_\Interface\AddOns\`. You should end up with `AddOns\TierList\TierList.toc`.
3. Type `/reload` in game, or restart the game.

## Using it

- `/tl` or the minimap button opens the window. Each gear slot lists its items by tier.
- **Picking a list.** Click a class icon at the top, then a build, for example Rogue and Combat. **Pre-Raid** and **Raid** switch between the two lists of that build. Leveling lists have a button per level range instead.
- **MythicSim or Wowhead.** The two buttons next to **Pre-Raid** and **Raid** switch the ready-made lists between these sources. You stay on the same build and phase, so you can compare them with one click. If your character uses the build, it uses the list you switch to.
- **Which lists count for a character.** The first build you pick for a character counts for it: its items show up in tooltips, loot alerts and the dungeon pop-up. For more lists, or to stop using one, tick or untick **Use for ...** at the bottom of the window. Builds in use have a check mark on their button. Only one phase of a build counts at a time: the one you switched to.
- **Talents.** The line below the builds shows how many points a build has in each tree. **Talent tree** opens the trees in place of the gear list. For your own class, talents where your rank differs from the build are orange. Healer builds have none. Wowhead lists show the talents of the matching MythicSim build.
- **Your own lists.** The **Lists** button at the top right makes a new list, edits or deletes the shown one, and holds import and export. Your lists appear as buttons next to the builds of their class.
- **Enchants.** Ready-made lists show the best enchant next to each slot name, and a cheaper option after a coin and "cheaper:". For the MythicSim and Wowhead lists the cheaper option is TierList's own pick: the same kind of stat one step smaller. Hover either one for details. Click it to put it on the **shopping list**: a window with the recipes and all materials added up, what you already have, and prices from Auctionator. Right-click it to search the Auction House (Auctionator or Blizzard's search), and shift-click it to link it in chat.
- **Tooltips** show an item's tier on the lists you use and where it comes from: boss and dungeon, quest, vendor and cost, crafting, or Auction House for BoE items.
- **Loot alerts.** When an item from your list drops in a group, a banner tells you to roll Need. Offspec lists say "Greed" instead.
- **Items worse than yours.** The search in a list and the dungeon pop-up leave out items when you already have a better one from the list, worn or in your bags or bank. The search also shows what you have for each slot with hits. The full list shows worse items in grey. Switch this off under **Options** or with `/tl worse`.
- **Main spec and offspec.** Each list can be tied to a talent tree. Edit the list to set this, and use `/tl spec` to check what the addon detected.
- **Import and export.** Lists can be shared as text. `/tl import` also reads wowsims gear and Sixty Upgrades sets.
- `/tl version` shows your version. TierList users in the same group or guild tell each other their versions, so an old copy prints once that a newer one is out.
- `/tl help` lists all commands.

The look follows EllesmereUI if you use it, and falls back to a plain flat style if you don't.

## Included lists

| List | Class / spec | Source |
| --- | --- | --- |
| All 40 builds, pre-raid and raid | All classes | [MythicSim](https://mythicsim.com/wow-forever/bis) "WoW Forever BiS Lists": the simmed best-in-slot set and its alternatives. The five healer builds are pre-raid only |
| 31 builds, pre-raid and raid | All classes | [Wowhead](https://www.wowhead.com/forever/guides)'s "Best in Slot Gear" class guides, as of December 28, 2026. The guide's author and date are in the list's tooltip |
| Arcane leveling 1-57 | Mage | TierList's own leveling picks for any Horde Mage: quests, dungeon boss drops, the Auction House, Tailoring and Enchanting |
| Shadow leveling and Heal leveling 1-20 / 21-40 / 41-60 | Priest | TierList's own leveling picks for a Horde Priest |
| Protection leveling 1-20 / 21-40 / 41-60 | Warrior | TierList's own leveling picks for one-hand and shield (Troll quests) |

- **MythicSim lists** rank by simulation: S is the best-in-slot set, A is up to 1% worse, B up to 2%, C more. MythicSim calls the lists provisional.
- **Wowhead lists** follow the guide's own words: S is the guide's set and everything it ranks "BiS", A is close to that, B is good or best only against some enemies, C is the rest. Hover an item for the exact word. Pre-raid lists leave out raid drops. Where a guide has no enchants, the list shows MythicSim's.
- **Leveling lists** use the tiers as stages: C is for the start of the level range, S for its end. The next range takes over when you reach its level.
- A Mage, Priest or Warrior below 58 without a list gets its leveling list. At level 58 the MythicSim pre-raid list of your talent tree takes over. Other classes get their list at 58, or as soon as you pick one.

## Credits

Item sources and rankings come from these addons and projects. Thanks to their authors.

- **MythicSim** (mythicsim.com). The simmed best-in-slot lists for every class.
- **Wowhead** (wowhead.com) and the authors of its WoW Forever class guides. The author of each guide is named in the list.
- **GearQuestForever** by Henrik8210. Item facts and sources.
- **Wishwell** by Squirt.
- **wowsims** (WoW Forever sim). Item data and talent trees, used under the MIT License.
- **QuestieDB / Questie**. Quest, vendor and drop data, used under GPLv3.
- **ForeverDungeonJournal** by Exehn. Dungeon loot and quest rewards.
- The bundled libraries are LibStub, CallbackHandler-1.0, LibDataBroker-1.1 and LibDBIcon-1.0. Their licenses are in `TierList/Libs/THIRD_PARTY_NOTICES.txt`.

## License

TierList's own code and data are licensed under [GPL-3.0](LICENSE). The bundled libraries keep their own licenses.

TierList is a fan project. It is not affiliated with or endorsed by Blizzard Entertainment.
