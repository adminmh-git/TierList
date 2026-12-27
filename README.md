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
- **Which lists count for a character.** In the **List** menu, tick the box next to a list to use it for the character you are playing: its items then show up in tooltips, loot alerts and the dungeon pop-up. Click a list's name to just look at it, and hover it for details. The **Use for ...** box at the bottom of the window does the same for the list that is shown. List names are in their class colour, so you can tell a Druid list (orange) from a Paladin list (pink) at a glance.
- **Enchants.** Ready-made lists show the guide's best enchant next to each slot name, and a cheaper option after a coin and "cheaper:". The cheaper option is the guide's own where it names one, otherwise TierList picks the same kind of stat one step smaller, and the hover says so. Hover either one for details and the guide's other options, such as a threat enchant for tanks. Click it to search the Auction House (Auctionator or Blizzard's search), and shift-click it to link it in chat.
- **Tooltips** show an item's tier on the lists you use and where it comes from: boss and dungeon, quest, vendor and cost, crafting, or Auction House for BoE items.
- **Loot alerts.** When an item from your list drops in a group, a banner tells you to roll Need. Offspec lists say "Greed" instead.
- **Main spec and offspec.** Each list can be tied to a talent tree. Edit the list to set this, and use `/tl spec` to check what the addon detected.
- **Fill.** Adds GearQuest's ranked level-60 picks per slot to a list. You can filter them by source and quality.
- **Stat weights.** The tab below the window (or `/tl weights`) shows what each class and spec values on gear: the guides' stat priorities (ConquestCapped, Grayston) next to GearQuest's weights, which Fill ranks by.
- **Import and export.** Lists can be shared as text. `/tl import` also reads wowsims gear and Sixty Upgrades sets.
- `/tl version` shows your version. TierList users in the same group or guild tell each other their versions, so an old copy prints once that a newer one is out.
- `/tl help` lists all commands.

The look follows EllesmereUI if you use it, and falls back to a plain flat style if you don't.

## Included lists

A character with no list yet gets one ready-made list of its class (a Shaman gets the one for their talent tree; a Druid in the Restoration tree gets the Resto Druid pre-raid list instead of Balance, and the Resto Druid raid list counts for it too). All other lists are in the **List** menu: tick one to use it.

| List | Class / spec | Source |
| --- | --- | --- |
| Shockadin (Grayston pre-raid) | Paladin, Holy (Shockadin) | Grayston's "WoW Forever 2H Shockadin Phase 1 Pre-BiS Guide" |
| Shockadin (Alacor pre-raid) | Paladin, Holy (Shockadin) | Alacor's Shockadin pre-raid BiS video (YouTube) |
| Shockadin | Paladin, Holy (Shockadin) | wowsims example set |
| Prot Tank (Jurdi pre-raid) | Paladin, Protection | Jurdi's Prot Paladin pre-raid video (YouTube) |
| AoE Farm Tank (Jampanos) | Paladin, Protection | Mobalytics "Paladin AoE Farming" by Jampanos |
| Holy Healer (Wowhead pre-raid) | Paladin, Holy | Wowhead "Holy Paladin Healer Best in Slot Gear" by Harreks |
| Balance (ConquestCapped pre-raid) | Druid, Balance | ConquestCapped "WoW Forever Balance Druid Pre-Raid BiS" by Kir |
| Feral Tank (ConquestCapped pre-raid) | Druid, Feral (Bear Tank) | ConquestCapped "WoW Forever Feral Tank Druid Pre-Raid BiS" by Kir |
| Feral Cat (ConquestCapped pre-raid) | Druid, Feral | ConquestCapped "WoW Forever Feral Druid Pre-Raid BiS" by Kir |
| Resto Druid (ConquestCapped pre-raid) | Druid, Restoration | ConquestCapped "WoW Forever Restoration Druid BiS" by Kir: the pre-raid sets and options, no raid loot |
| Resto Druid (ConquestCapped raid) | Druid, Restoration | The same guide's Phase 1 raid BiS: Hyjal Summit, Barrow Deeps, Onyxia and the Tier 1 Grovekeeper Raiment |
| Discipline (Wowhead pre-raid) | Priest, Discipline | Wowhead "Discipline Priest Healer Best in Slot Gear" by Voulk |
| Enhancement (ConquestCapped pre-raid) | Shaman, Enhancement | ConquestCapped "WoW Forever Enhancement Shaman Pre-Raid BiS" by Kir |
| Elemental (ConquestCapped pre-raid) | Shaman, Elemental | ConquestCapped "WoW Forever Elemental Shaman Pre-Raid BiS" by Kir |
| Resto Shaman (ConquestCapped pre-raid) | Shaman, Restoration | ConquestCapped "WoW Forever Restoration Shaman Pre-Raid BiS" by Kir |
| Arcane Leveling 1-57 | Mage, Arcane | TierList's own leveling picks for any Horde Mage: quests, dungeon boss drops, the Auction House, Tailoring (Pearly, Golden and Nethershine cloth) and Enchanting |
| Arcane/Fire Pre-Raid | Mage, Arcane | TierList's own level-60 ranking for an Arcane/Fire Mage (Arcane Power, Pyroblast with Heating Up): the top 5 per slot from dungeons, quests, crafting, reputation, vendors and world drops - no raid loot |
| Arcane/Fire Raid | Mage, Arcane | The same ranking with the raids: Hyjal Summit, Barrow Deeps, Onyxia and the Tier 1 Manaflare Regalia |
| *Build* (MythicSim pre-raid) and (MythicSim raid) | All classes, 40 builds | [MythicSim](https://mythicsim.com/wow-forever/bis) "WoW Forever BiS Lists": the simmed best-in-slot set and its alternatives. The five healer builds are pre-raid only |
| Prot Leveling 1-20 / 21-40 / 41-60 | Warrior, Protection | TierList's own leveling picks for one-hand and shield: quests (Troll), dungeon boss drops, the Auction House, Blacksmithing and Leatherworking |

Tiers follow each guide's own ranking. The item notes in tooltips quote the guide. In the leveling lists the tiers are leveling stages instead:

- "Arcane Leveling 1-57": C from level 1, B from 20, A from 35, S from 48.
- "Prot Leveling": C from level 1, B from 10, A from 15, S from 18 in "1-20"; C from 18, B from 26, A from 31, S from 36 in "21-40"; C from 38, B from 46, A from 51, S from 56 in "41-60". The next list takes over at level 21 and 41.
- "Arcane/Fire Pre-Raid" and "Arcane/Fire Raid" rank instead: S is the best item of a slot, A the 2nd and 3rd, B the 4th and 5th. A Mage gets the pre-raid list as its shown list at level 58 once its talents are in the Arcane tree; it then takes over from "Arcane Leveling 1-57". The raid list counts for the Mage too (tooltips, raid pop-up) without being the shown list.
- The MythicSim lists rank by simulation: S is the best-in-slot set, A up to 1% worse, B up to 2%, C more. A level 58+ character without a list gets the pre-raid list of its talent tree, and the raid list counts for it too.

Builds with a pre-raid and a raid list have **Pre-Raid** and **Raid** buttons next to "All items" to switch between them.

## Credits

Item sources and rankings come from these addons and projects. Thanks to their authors.

- **MythicSim** (mythicsim.com). The simmed best-in-slot lists for every class.
- **GearQuestForever** by Henrik8210. Item facts and the ranked picks used by Fill.
- **Wishwell** by Squirt.
- **wowsims** (WoW Forever sim). Item data and example sets.
- **QuestieDB / Questie**. Quest, vendor and drop data, used under GPLv3.
- **ForeverDungeonJournal** by Exehn. Dungeon loot and quest rewards.
- The bundled libraries are LibStub, CallbackHandler-1.0, LibDataBroker-1.1 and LibDBIcon-1.0. Their licenses are in `TierList/Libs/THIRD_PARTY_NOTICES.txt`.

## License

TierList's own code and data are licensed under [GPL-3.0](LICENSE). The bundled libraries keep their own licenses.

TierList is a fan project. It is not affiliated with or endorsed by Blizzard Entertainment.
