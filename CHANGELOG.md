# Changelog

## 0.26.0

- **New: a shopping list for enchants.** Click an enchant next to a slot name and it goes on the list. The window shows each recipe and all materials added up, and it stays open while you shop.
- Each material shows how many you have and need, and what the missing ones cost (prices from Auctionator). Bags and bank count, and so do stacks you bought at the Auction House that are still in your mailbox.
- Click a material to search the Auction House for it. **Search all** looks for everything still missing (needs Auctionator).
- Click an enchant twice if you need it twice, or use **+** and **-** in the list.
- Armor kits, shield spikes and scopes are bought ready-made. Click **Buy** to switch to **Craft** and get the materials instead.
- The list is shared by all your characters. It opens with the Auction House while something is on it. Switch that off under **Options**.
- Open it with the **Shopping list** button at the top of the window, from the minimap button's right-click menu, or with `/tl shop`.
- **Changed:** searching the Auction House for the enchant or its formula is now a **right-click**.
- Restart the game once after this update: it adds new files, which a `/reload` does not load.

## 0.25.1

- **The search shows what you already have.** Next to the hits, each slot in **This list** now shows what you wear ("equipped") and what you have in your bags or bank, in list order. You see it even when every hit of that slot is hidden because yours is better.
- Something you wear that is not on the list comes first in its slot, marked "not on this list". Click **+** to add it.

## 0.25.0

- **Items worse than yours no longer get in the way.** If you already have a better item for a slot, the search in **This list**, the dungeon pop-up, the overview's dungeon drops and the minimap tooltip leave the worse ones out. Example: you wear Spellweaver's Turban and search for "strat", so Crimson Felt Hat is not shown.
- A line above the search results says how many items are hidden. Click it to show them.
- The full list and **All items** still show everything. Items you have better ones for are grey and marked "have better". Hover one to see which item is better.
- **Switch it off** under **Options > Hide items worse than yours**, or with `/tl worse`.
- "Better" follows the order of your list. Worn items count, and so do items in your bags and bank that you have the level for (open the bank once per character). If an item you have is not on the list, nothing is hidden because of it.
- Rings, trinkets and one-hand weapons of dual-wielding classes need two better ones. One-handers and two-handers are not compared with each other.
- With a pre-raid list, pieces from the same build's raid list count as better.
- **Fixed:** the loot banner no longer says "NEED!" when a better item is in your bags or bank.

## 0.24.1

- **Fixed:** the **Pre-Raid** and **Raid** buttons no longer disappear when you switch a healer build to MythicSim. MythicSim has no raid lists for healers, so **Raid** is grey there, and its tooltip says why. Wowhead has raid lists for them.

## 0.24.0

- **New: Wowhead lists for every class and spec.** 62 ready-made lists for 31 builds from Wowhead's "Best in Slot Gear" guides (as of December 28), each with a pre-raid and a raid list. Healers now have raid lists too.
- **Switch between MythicSim and Wowhead.** Two new buttons next to **Pre-Raid** and **Raid** show the same build and phase from the other source. If your character uses the build, tooltips, alerts and the dungeon pop-up follow. Only one of the two counts at a time.
- MythicSim stays the source you start with, and nothing changes for your characters until you click **Wowhead**.
- S is the guide's set and everything it ranks "BiS", A is close to that, B is good or best only against some enemies, C is the rest. Hover an item for the guide's own word.
- Wowhead's pre-raid lists leave out raid drops. The Holy Paladin guide has no pre-raid set: there S is the first item per slot that needs no raid.
- Gear that only one faction can get is only added for yours. If the guide's best item belongs to the other faction, you get its counterpart or the next best one.
- Enchants come from the guides. The Retribution, Affliction and Demonology guides have none, so those lists show MythicSim's. Talents are MythicSim's for all Wowhead lists.
- 97 items were added to the item data, most of them raid drops with their boss.
- If the **Wowhead** button is missing after a `/reload`, restart the game once: this version adds new files.

## 0.23.0

- **Talents.** Below the build buttons you see how a build spends its points, for example "Assassination 21 / Combat 30 / Subtlety 0".
- **Talent tree.** The new button opens the build's three trees in place of the gear list, with the rank on each icon. Hover a talent for its text.
- **Your own talents.** For your own class the line shows how many of the build's points you have, and talents where your rank differs are orange.
- All 35 MythicSim DPS and tank builds have talents. MythicSim names none for the five healer builds.
- TierList only shows talents. It never spends or resets a point.

## 0.22.0

- **New way to pick a list.** The List menu is gone. Click a class icon at the top of the window, then a build: Rogue has Assassination, Combat and Subtlety. Builds your character uses have a check mark.
- **Pre-raid and raid are one entry now.** The **Pre-Raid** and **Raid** buttons switch between them. If your character uses the build, tooltips, alerts and the dungeon pop-up follow the phase you switch to. Before, both lists counted at once. Leveling lists work the same way, with a button per level range.
- **Only MythicSim lists are left**, next to TierList's own leveling lists. Removed: Grayston, Alacor, Jurdi, Jampanos, Wowhead, ConquestCapped, the wowsims example and TierList's Arcane/Fire Mage lists.
  - Characters that used one of them now use MythicSim's list for that spec.
  - Lists you made yourself stay as they are.
  - A removed list that you had changed by hand is put aside. `/tl restore` brings it back as a list of your own.
- **At level 58** the MythicSim list of your talent tree takes over from a leveling list.
- **Removed: Fill and the Stat weights tab**, including GearQuest's rankings behind them. Items that Fill added to your lists stay.
- New, Edit, Import and Export moved into the **Lists** button at the top right.
- **Fixed:** the text in the search box no longer breaks into a second line.

## 0.21.0

- **New: MythicSim lists for every class and build.** 75 ready-made lists for the 40 builds on MythicSim's WoW Forever BiS pages (sim of December 27, which MythicSim marks as provisional). Each has the best item and up to 5 alternatives per slot, weapons included.
  - 35 DPS and tank builds have a pre-raid and a raid list (Hyjal Summit, The Barrow Deeps, Onyxia). The five healer builds have a pre-raid list; MythicSim has no raid list for them yet.
  - S is the simmed best-in-slot set, A is up to 1% worse, B up to 2%, C more. Hover an item in the window for the exact number.
  - Tier 1 pieces name the token they come from.
  - Gear that only one faction can buy is only added for yours.
  - Enchants from the same pages are shown per slot. The cheaper options next to them are TierList's own picks.
- **All lists you already have stay as they are.** A MythicSim list only becomes your shown list by itself on a level 58+ character that has no list yet. If you use a MythicSim pre-raid list, its raid list counts too from level 58.
- **The List menu shows one class at a time.** It opens with the class of the list you are looking at, plus every list your character uses. The other classes are one click away at the bottom.
- The **Pre-Raid / Raid** buttons work for all these builds.
- 287 raid items were added to the item data with their boss, and 20 items that had no full source now have one.
- "Copy to ..." in an item's menu no longer offers every ready-made list, only your own lists, lists in use and guides of the same class. `/tl lists` leaves out unused MythicSim lists of other classes.

## 0.20.0

- **New: two Combat Rogue lists** from MythicSim's Combat Rogue BiS page (sim of December 27, which MythicSim marks as provisional), with all its alternatives for armor, jewelry, trinkets and weapons.
  - **"Combat Rogue (MythicSim pre-raid)"**: dungeons, quests, crafting, reputation and vendors. S is the best-in-slot set, for example Ironfoe with Felstriker, Darkmantle, Devilsaur and Heart of Wyrmthalak.
  - **"Combat Rogue (MythicSim raid)"**: Hyjal Summit, The Barrow Deeps and Onyxia, for example Deathbringer with Rumination and Tier 1 Grimstitch, plus the pre-raid items that stay good.
  - Tiers follow the simmed DPS loss when only that item is swapped: A up to 1%, B up to 2%, C more. The note of each item has the exact number, what it does in the other hand, set bonus values and whether MythicSim has not confirmed the drop yet.
  - Grimstitch pieces name their token ("... of the Sentinel") in the note.
  - Battleground reputation gear is only added for your own faction.
  - A Rogue in the Combat tree gets the pre-raid list as its shown list from level 58, unless it already uses another list. The raid list then counts for it too.
- **New: Pre-Raid / Raid buttons** next to "All items". They switch between the two lists of a build and show up for the Combat Rogue, Resto Druid and Arcane/Fire Mage lists. They only change what the window shows. "Use for ..." at the bottom still decides per list whether it counts for your character.
- **Enchants for both Rogue lists**, from the same page. The cheaper options next to them are TierList's own picks.
- Seven items without a full source now name it, for example Felstriker and Eye of Rend (Blackrock Spire) and Tarnished Elven Ring (Dire Maul tribute chest).

## 0.19.0

- **New: two Restoration Druid lists** from ConquestCapped's "WoW Forever Restoration Druid BiS" guide by Kir (updated December 15). Each slot has up to 5 items.
  - **"Resto Druid (ConquestCapped pre-raid)"**: S is the guide's Pre-Raid BiS, A its realistic pick (or the next option), B and C its other options in the guide's order. It has no Hyjal Summit, Barrow Deeps or Onyxia loot and no Tier 1 tokens. Examples: Living Crown, Dragon's Eye, Embrace of the Wind Serpent, Caretaker's Cord, Mindtap Talisman or Darkmoon Card: Blue Dragon, Serenity Field, Gift of the Elven Magi with Penelope's Rose, and four or six Feralheart pieces.
  - **"Resto Druid (ConquestCapped raid)"**: the guide's Phase 1 raid BiS, such as Gallowsbough, Hands of the Ancestors and the Tier 1 Grovekeeper Raiment from the Warden tokens, then the other raid drops.
  - A Druid whose talents are in the Restoration tree gets the pre-raid list as its shown list. It takes over from the Balance list that a new Druid gets first, and the raid list counts for it too (tooltips, raid pop-up). A Balance or Feral Druid gets neither list. If TierList cannot read your talents, `/tl spec restoration` sets the tree by hand.
  - Idol of Swiftness and the crafted Grovekeeper Legguards, Handguards and Boots are in the pre-raid list, because they are sold on the Auction House. Their note says that the recipe needs Malleable Essence of Nature, which only comes from disenchanting Hyjal Summit and Barrow Deeps loot.
  - Where the guide gives stat numbers for raid items that differ from the item data, the note leaves them out. The tooltip shows the real stats.
- **Enchants for both lists**, from the guide's enchant page (by Sibop):
  - Arcanum of Focus on head and legs, Lesser Arcanum of Voracity (Spirit) as the cheaper choice.
  - Healing Power on the necklace and the bracers.
  - Major Intellect on the chest, Minor Haste on the gloves, Spirit on the boots, Excellent Spirit on the off hand.
  - Insight on a one-hander, Mighty Healing Power on a staff.
  - Subtlety, Boots - Speed and Mighty Spirit are in the hover as alternatives.
- The raid items of the Resto Druid lists now show their boss in tooltips, for example "Khalith the Dreadspinner - The Barrow Deeps".

## 0.18.3

- **Smooth scrolling in the list window.** One notch of the mouse wheel used to jump half the window (about six rows) at once. Now each notch moves about two rows and the list glides there. Quick notches add up, so you still get through a long list fast. Dragging the scroll bar works as before.

## 0.18.2

- **The list info next to the search no longer runs over the buttons.** The ready-made lists have long build texts, and the window printed all of it there, wrapping across Fill, Options and the first slot rows. It is now two short lines that never wrap: the item count and class on top, the head of the build below (for example "Level 60 Arcane/Fire Mage"), cut with "..." if it is still too long. Hover it to read the whole build, the spec and who uses the list.
- The chat line for a new ready-made list also names only the head of its build.

## 0.18.1

- **"Arcane/Fire 60" is split in two**, because it mixed raid loot into what you should farm before raiding:
  - **"Arcane/Fire Pre-Raid"**: the top 5 per slot from dungeons, quests, crafting, reputation, vendors and world drops. No Hyjal Summit, Barrow Deeps or Onyxia loot, no Tier 1, no items for The Watchers reputation (it comes from the Barrow Deeps raid) and no reward for the Head of Onyxia. This is your shown list from level 58 with Arcane talents. It now has, for example, the Tier 0.5 Sorcerer's Crown, Rod of the Ogre Magi, Witchblade and the crafted Manaflare Boots.
  - **"Arcane/Fire Raid"**: the ranking with the raids, as "Arcane/Fire 60" was. It counts for your Mage too, so tooltips and the raid pop-up show raid upgrades, but it is not the shown list.
- The old "Arcane/Fire 60" list is deleted once when you log in, with a line in the chat.
- The crafted Manaflare pieces (Tailoring 300) now say in their note that they are not the Tier 1 pieces of the same name, and that nobody knows yet where the pattern comes from.

## 0.18.0

- **The Mage lists are now two instead of five.** "Arcane Leveling 12-40", "Arcane Leveling 27-45" and "Frost Leveling 1-20 / 21-40 / 41-60" are gone. TierList deletes them once when you log in and says so in the chat. Lists you made yourself are not touched.
- **"Arcane Leveling 1-57"** replaces all of them: one list for levels 1 to 57, with up to 8 choices per slot from quests, dungeon boss drops, the Auction House, Tailoring and Enchanting. It ranks Arcane damage and spell damage first, then Fire damage, Intellect, crit and hit. The Arcane cloth sets from the Durotar Supply and Logistics camp (Pearly, Golden, Nethershine) are in. The tiers are leveling stages: C from level 1, B from 20, A from 35, S from 48. A new Mage gets this list right away.
- **New: "Arcane/Fire 60"**, for an Arcane/Fire Mage at level 60 (Arcane Power, Pyroblast with Heating Up, Fire Blast on cooldown). It lists the **top 5 items per slot**: S is the best, A the 2nd and 3rd, B the 4th and 5th.
  - It includes the **raids that opened on December 9**: Hyjal Summit, Barrow Deeps and Onyxia's Lair. Molten Core is not open in WoW Forever, so its loot is not in the list. PvP items are left out.
  - It includes the **Tier 1 set, Manaflare Regalia**. Each piece comes from a "Corrupted ... of the Warden" token: the helm from Onyxia, the shoulders from Kathris the Haunted, the chest from The Wild King and the boots from Tracker Stillwind. No loot table names a boss for the gloves and pants tokens yet. The 5-piece bonus takes 60 seconds off the cooldown of Arcane Power.
  - The ranking weighs spell damage 1, Arcane damage 0.6, Fire damage 0.4, Intellect 0.55 (Arcane Blast and Arcane Wrath scale with it), 1% crit 10 and 1% hit 8. Proc and use effects on trinkets are estimates, and the item note says so.
  - A Mage gets the list at level 58 once its talents are in the Arcane tree. It then takes over from "Arcane Leveling 1-57". If TierList cannot read your talents, `/tl spec arcane` sets the tree by hand.
- The new raid items now show their boss and level in tooltips, for example "Time-Lost Battalion - Hyjal Summit".
- Enchants for both lists: Spellblasting on a staff, Spell Power on a one-hander (its formula drops in Molten Core, which is not open yet), Greater Spellpower on the bracers, Superior Intellect on the chest and off hand, and the Rugged armor kit on hands and legs.

## 0.17.0

- Six new lists for **Priests leveling** (Horde: Undead and Troll), each with up to 8 choices per slot from quests, dungeon boss drops, the Auction House, Tailoring and Enchanting:
  - **"Shadow Leveling 1-20"**, **"21-40"** and **"41-60"**. This is your shown list. It ranks Shadow damage and spell damage first, then Intellect, Spirit (Spirit Tap doubles it after every kill), crit and hit, mana per 5 sec and Stamina. Holy damage counts a little, for Smite before Mind Flay.
  - **"Heal Set Leveling 1-20"**, **"21-40"** and **"41-60"**. These are for a second set you swap to when you heal a dungeon. They rank healing first, then mana per 5 sec, Intellect, Spirit, crit and Stamina. They **count for your Priest without becoming the shown list**: tooltips and the dungeon pop-up name them, and with Shadow talents they count as offspec (Greed, no Need banner).
- The tiers are leveling stages, as in the other leveling lists: 1-20 = C from level 1, B 10, A 15, S 18; 21-40 = C 18, B 26, A 31, S 36; 41-60 = C 38, B 46, A 51, S 56.
- **No price cap** on these lists. Expensive Auction House items such as Hand of Edward the Odd are in, with their price in the note. Raid loot, PvP items, the Tier 0.5 chain and items that need Revered or Exalted reputation are still left out.
- **Weapons:** staves, or a dagger or mace together with an off hand. The ranged slot lists wands. The Priest school sets from the Durotar Supply and Logistics camp (Shadow, Pristine) are in; they are BoP, and the note says that only a Tailor can make and wear them.
- **A new Priest gets "Shadow Leveling" right away**, instead of the Discipline pre-raid list. At level 21 and 41 the next Shadow list takes over, and the next Heal Set list replaces the one before it.
- The slot headers show enchants. Enchants have no level limit in WoW Forever, so the best pick is the strongest one, with a cheaper one next to it:
  - Weapon: **Insight** (35% chance on a spell cast: +100% Spirit for 10 seconds). From level 41 there are luxury options: Spellblasting (+65 spell power) on a staff, Spell Power (+30) on a one-hander, and Mighty Healing Power for the heal set.
  - Necklace: Spell Power, or Healing Power on the heal set. Bracers: Greater Spellpower, or Greater Spirit as the cheaper choice.
  - Chest: Greater Stats, or Stats as the cheaper choice. Cloak: Greater Defense.
  - Hands and legs: the Mystic armor kits. Boots: Speed. Off hand: Excellent Spirit (Shadow) or Superior Intellect (heal set), or Wisdom as the cheaper choice.

## 0.16.0

- Three new lists for **Frost Mages leveling**: **"Frost Leveling 1-20"**, **"Frost Leveling 21-40"** and **"Frost Leveling 41-60"**. Each has up to 8 choices per slot, from quests, dungeon boss drops, the Auction House, Tailoring and Enchanting. The tiers are **leveling stages**, as in the Prot lists:
  - 1-20: C from level 1, B from 10, A from 15, S from 18.
  - 21-40: C from level 18, B from 26, A from 31, S from 36.
  - 41-60: C from level 38, B from 46, A from 51, S from 56.

  Within a stage, the better item comes first.
- These are TierList's own picks for **any Horde Frost Mage**, with no guide behind them. Items are ranked by a leveling score: Frost damage and spell damage first, then Intellect, crit and hit, mana per 5 sec, Stamina and Spirit. Arcane damage counts a little, for Arcane Missiles and Arcane Explosion.
- **WoW Forever's Frost cloth sets are in, next to the normal items.** Silky (levels 12 to 25), Frothing (30 to 50) and Netherfroth (42 and 45) have the same stats as the Arcane sets, Pearly, Golden and Nethershine. Their mat is a Globe of Water (about 4 silver) instead of a Golden Pearl (about 1.30 gold). These pieces are **BoP**, and the item note says that only a Tailor can make and wear them. Arcane-only items such as the Windweaver Staff and the Golden set are not in the Frost lists.
- **Weapons:** staves, or a dagger or one-hand sword together with an off hand. A one-hander is ranked together with the best off hand of its stage, and its note names that off hand. The ranged slot lists wands.
- **Quests are checked for Horde Mages.** A quest only Undead or only Trolls can do says so in the note.
- **Left out:**
  - raid loot, PvP items, the Tier 0.5 chain, and items that need Revered or Exalted reputation;
  - anything whose cheapest way costs more than 50 gold, for example the Elemental Mage Staff (about 415 gold) or the Belt of the Archmage pattern.

  Each item note says the level, the stats, where the item comes from, and the Auction House price on the Horde side (4 December 2026).
- **Switching from Arcane:** the Frost lists wait until your talents are in the Frost tree. Then the list for your level becomes your active list instead of "Arcane Leveling". At level 21 and 41 the next Frost list takes over. If TierList can't read your talents, `/tl spec frost` sets the tree by hand.
- The slot headers show enchants for Frost leveling:
  - Weapon: Revelation. **Winter's Might** (+15 Frost damage) is the alternative, if an enchanter has the formula from the Winter Veil holiday quest.
  - Necklace: Spell Power. Bracers: Greater Spellpower, or Intellect as the cheaper choice.
  - Legs: the Mystic armor kits.
  - Boots: Speed.

## 0.15.0

- **The Overview has tabs now.** A row of tabs sits under its title:
  - **Now** shows what the Overview showed before: in a dungeon the items of your list that drop there, elsewhere your next upgrades and the ones coming up.
  - **One tab per gear slot** lists every item of your list for that slot, best first. Each row shows the level you need (red while it is too high), the tier, the item, "worn", "bags" or "bank" if you have it, and where it comes from. Hover a row for the item tooltip.
- Each slot tab shows the icon of what you wear there right now. A **green corner** means your list has an upgrade for that slot that you can use now. Hover the tab to see which one.
- The Overview remembers the last tab, also after /reload.
- The short dungeon pop-up that fades on its own has no tabs. **Pin** turns it into the Overview with tabs.

## 0.14.0

- **New: the Overview.** It is the small panel that pops up when you enter a dungeon, but you can now switch it on whenever you want. **It stays open until you switch it off**: it does not fade, and it comes back after /reload and logout. That way you can keep it on screen while you level and hover the items for their tooltips.
  - **In a dungeon or raid** it shows the items of your list that drop there, the same as the pop-up.
  - **Everywhere else** it shows your **next upgrades**. For each slot you get the best item from your list that you can wear at your level and do not wear yet (two for rings and trinkets), with its tier and where it comes from. If you already carry it, it says so, for example "bags - put it on". Under **Coming up** are the better items you can wear within the next 5 levels. This fits the leveling lists well.
  - It updates when you level up, change gear, loot something or edit the list.
- **Ways to switch it on and off:**
  - the new **Overview** button at the top left of the TierList window (it says "Overview: on" while the Overview is open)
  - **middle-click** on the minimap button
  - "Overview (stays open)" in the minimap button's right-click menu and in Options
  - `/tl overview` (or `/tl pin`)
  - a **key binding**: Key Bindings > AddOns > TierList > "Show / hide the overview"
- The dungeon pop-up now has a **Pin** button. It turns the pop-up into the Overview, so it no longer fades. **Unpin** or the X closes the Overview again.

## 0.13.0

- Three new lists for **Protection Warriors leveling with one-hand weapon and shield**: **"Prot Leveling 1-20"**, **"Prot Leveling 21-40"** and **"Prot Leveling 41-60"**. Each has 5 to 8 choices per slot, from quests, dungeon boss drops, Blacksmithing and Leatherworking, and the Auction House. The tiers are **leveling stages**, as in the Arcane lists:
  - 1-20: C from level 1, B from 10, A from 15, S from 18.
  - 21-40: C from level 18, B from 26, A from 31, S from 36.
  - 41-60: C from level 38, B from 46, A from 51, S from 56.

  Within a stage, the better item comes first.
- These are TierList's own picks, with no guide behind them. Items are ranked by a leveling score: Strength first, then Stamina, Agility and armor, and weapon damage counts a lot. A raid-tank score would rank big shields and Defense too high for questing.
- **Weapons are One-Hand only.** In WoW Forever, Devastate needs a one-hand weapon, so "Main Hand" weapons are left out. The off hand slot lists shields only.
- **Quests are checked for a Troll Warrior.** Several Tirisfal quests are Undead-only, for example the Making Repairs chain. Those rewards are not in the lists. Raid loot, PvP items and Engineering helmets are left out too. So are the Tier 0.5 chain and items that need Revered or Exalted reputation.
- **Crafted items** include Blacksmithing's new Merchant's Favor sets (Veteran's, Guard's, Officer's and Sentinel's) and Leatherworking's (Defender's and Brawler's). These are **BoP**, so only the crafter can wear them. Each item note says the level, the stats, where the item comes from, and the Auction House price on the Horde side (2 December 2026).
- The slot headers show enchants for Prot leveling:
  - Main hand: Fiery Weapon. It has no level or item-level limit, so it is worth putting on every new weapon.
  - Shield: Thorium Shield Spike, or Iron Shield Spike as the cheaper choice. A Blacksmith has to put the spike on.
  - Feet: Boots - Speed (8%). The cheaper Minor Speed is only 4% in Forever.
  - Necklace: the new Necklace - Strength.
  - Legs: the new Forceful Armor Kits.
  - Bracers, gloves, chest and cloak: Strength, Stats and Defense enchants.
- A Warrior without a list gets "Prot Leveling 1-20". The next list takes over at level 21, and the last one at 41, on the level-up itself, as with the Arcane lists.

## 0.12.0

- New list **"Arcane Leveling 27-45"** for Mages, the follow-up to "Arcane Leveling 12-40". Here too the tiers are **leveling stages**: C from level 27, B from 30, A from 35, S from 40. Most of its 26 items are crafted or cheap on the Auction House:
  - Tailoring: WoW Forever's Arcane cloth after the Pearly set: Golden Slippers (30), Golden Handwraps (35), Golden Cord (40), Nethershine Shoulders (42) and Nethershine Cuffs (45), plus the Red Mageweave Headband (43, +19 spell damage and +20 Intellect).
  - Enchanting: the Radiant Staff (45), formula from Beneris.
  - Auction House: Windweaver Staff (32), Robe of the Magi (35), Star Belt and wands.
  - Horde quests: the Sacrificial Sword with the Celestial Orb, Jarkal's Enhancing Necklace and Bloodmaster's Ring.
  Every item note gives the level, where the item comes from, the Merchant's Favor and reputation a pattern needs, and what the materials cost (Horde Auction House, 30 November 2026).
- The enchants in the slot headers suit an enchanter with skill 225: you can do Chest - Greater Intellect (+6), Bracer - Intellect (+5) and Boots - Minor Speed yourself. The best picks are still Bracer - Greater Spellpower and Boots - Speed.
- **The leveling lists follow your level.** If your Mage still shows "Arcane Leveling 12-40", the new list becomes the active list at level 27, on the level-up itself, without /reload. The old list then no longer counts for that character in tooltips and loot banners. It stays in the **List** menu, where you can tick it again. If you show the old list again by hand, TierList leaves it that way. A new Mage of level 27 or higher gets the new list straight away.

## 0.11.0

- **"You have it"**: TierList now knows which list items you already own, whether you wear them, carry them in your bags or keep them in the bank. The item tooltip says so ("You have it - in your bank"), and the loot banner no longer says **NEED** for an item you already have. It says "You have it" instead, without the sound, so you do not roll twice for the same piece. The chat line, the dungeon pop-up and the minimap button tooltip mark these items too.
- The bank can only be read while it is open. Open your bank once on every character after updating; from then on TierList remembers what lies there, even far away from the bank.
- **Shorter item tooltips.** Each list you use gets one line: the class icon and the list name without the guide in brackets ("Resto Shaman" instead of "TierList Resto Shaman (ConquestCapped pre-raid)"), with the tier and place on the right. The "(offspec)" tag and the guide's notes are gone from the item tooltip. Below that: one line whether you have the item or whether it is an upgrade, and where it comes from. For items you can trade, the Auction House price is on the same line.
- If two of your lists have the same short name, the guide stays in the name, for example "Shockadin (Grayston)".
- The guide's note on an item (EP, enchant, tips) now shows when you hover the item in the TierList window.
- In the window, an item you own says "in bags", "in bank" or "in bags + bank" instead of "in bags/bank".

## 0.10.0

- New list **"Arcane Leveling 12-40"** for Mages: gear from level 12 to 40 that makes leveling fast without costing much. Most of it you make yourself with Tailoring and Enchanting: WoW Forever's Pearly cloth (+Arcane damage, patterns from Jim'bek at the Durotar Supply and Logistics camp in the Barrens), then the Golden cloth from level 30, and the Glimmering Staff (Enchanting, formula from Beneris in the same camp). Bought on the Auction House: wands, a few greens and the Windweaver Staff (+51 Arcane damage at level 32, usually only a few gold).
- In this list the tiers are **leveling stages**, not quality: C from level 12, B from 20, A from 25, S from 30. Every item note says the level, where to get it and what the materials cost (Horde Auction House, 28 November 2026).
- The slot headers show an enchant for each slot: the best one to buy from an enchanter, such as Bracer - Greater Spellpower (+16 spell power) or Boots - Speed (8% run speed), and a cheaper one you can do yourself, such as Bracer - Lesser Intellect. In WoW Forever, enchants have no item level limit, so they also work on leveling gear.
- A Mage with no list yet gets this list as the active list. There is no guide behind it: these are TierList's own picks, based on GearQuest's level rankings and the item stats.

## 0.9.9

- New **Stat weights** tab below the window (or `/tl weights`). It shows what every class and spec values on gear: pick a class at the top, then a spec. The guide's stat priority is on the left and GearQuest's weights on the right, so you can compare them.
- Guide data: ConquestCapped's stat priority pages by Kir for Balance, Feral, Feral Tank, Discipline, Elemental, Enhancement and Restoration Shaman. These name an order of stats, most important first, with no numbers. Hover a stat to see why it is where it is. Grayston's sheet gives real EP numbers for the 2H Shockadin, where 1 EP = 1 Attack Power, including the error he reports for each number. Specs with guide data have a star on their button.
- GearQuest's weights cover every class and spec. TierList's **Fill** ranks items by these same weights, so the tab also shows what the A/B/C picks are based on. Numbers are split into "per point" and "per 1 %" (Hit, Crit, Haste, Expertise, Dodge, Parry, Block), each with a bar.
- The tab opens on the class and spec of the list you are looking at.

## 0.9.8

- Three new Shaman lists from ConquestCapped's guides by Kir: "Enhancement (ConquestCapped pre-raid)" with 104 items, "Elemental (ConquestCapped pre-raid)" with 82 items and "Resto Shaman (ConquestCapped pre-raid)" with 63 items. As in the Druid lists, the BiS set is S, the realistic set A, and the other options follow the guide's order. Where Horde and Alliance have their own version of an item (for example Darkspear and Theramore reputation gear), both are on the list.
- Enhancement uses a two-hander (Forest Defender's Axe as BiS, Hammer of Thundering Hooves in the realistic set). Elemental and Resto use a one-hander and an off hand (Witchblade with Draconian Aegis of the Legion, Gift of the Elven Magi with Penelope's Rose).
- A Shaman with no list yet gets the list for their talent tree as soon as the talents can be read, about two seconds after login. The other two lists are in the **List** menu. If TierList cannot read your talents, `/tl spec enhancement` (or `elemental`, `restoration`) sets the tree by hand.
- Enchants from ConquestCapped's Shaman enchant guides. The Elemental and Restoration guides name a cheaper option for every slot. The Enhancement guide names alternatives instead, which the hover shows as "Or", for example Insight, Crusader or 2H Strength instead of Revelation on the weapon. Where an alternative is the cheaper version of the same slot, it is the cheaper option: Lesser Arcanum of Voracity (Strength) instead of Arcanum of Rapidity on the head, and Forceful Rugged Armor Kit on the legs and feet. For the cloak, chest, bracers and gloves, TierList picks the cheaper enchant itself.

## 0.9.7

- New Paladin list "AoE Farm Tank (Jampanos)" with 33 items, from Jampanos' "Paladin AoE Farming" guide on Mobalytics. It is for the Protection build that pulls whole low level dungeons, such as SM Armory and Cathedral. The build kills mobs with damage reflection and Consecration and lives on passive healing.
- S is his gear set plus the items he marks as key: the Krol'dok Warplate 4-set, Demon Forged Breastplate, Girdle of Extracted Answers and Uther's Strength. Hand of Edward the Odd is S too, because he calls it the obvious weapon, but it is very expensive. A is the alternatives he names for a slot. B is his other trinket options and the shields he says have a catch. C is the low level reflect shields that cost too much armor.
- The item notes give his tips, for example "you want a SLOW weapon" and "carry several shields, they break very fast".
- Enchants from his gear set: Arcanum of Protection on head and legs, Deflection on the necklace, Superior Deflection on the bracers, Absorption on the chest, Agility on the cloak and gloves, Speed on the boots, Steel Weapon Chain on the weapon and Thorium Shield Spike on the shield. The cheaper bracer enchant (Deflection) is his. TierList picks the cheaper chest (Lesser Absorption), cloak (Lesser Agility) and boots (Minor Speed) enchants.
- The list is not ticked for any character. Tick it in the **List** menu to use it.

## 0.9.6

- Two new Druid lists from ConquestCapped's guides by Kir: "Feral Tank (ConquestCapped pre-raid)" with 56 items, for the Bear Tank build, and "Feral Cat (ConquestCapped pre-raid)" with 75 items. As in the Balance list, the BiS set is S, the realistic set A, and the other options follow the guide's order. Neither list is ticked for any character. Tick them in the **List** menu to use them.
- Both lists show the enchants from ConquestCapped's Feral Druid and Feral Tank Druid enchant guides. The Feral guide names a cheaper option for every slot. The Feral Tank guide names a threat option instead, which the hover shows as "For threat". There, the cheaper option is TierList's own pick: Greater Defense on the cloak, Rugged Armor Kit instead of Wild Leather Armor Kit, and Deflection on the bracers.
- Lesser Arcanum of Voracity comes in five versions with the same name (Strength, Agility, Stamina, Intellect, Spirit). TierList now shows which one is meant, for example "Voracity (Strength)" in the slot header, and the hover, icon and chat link use that version. Before, the hover of the healer and Shockadin lists showed the Strength version.
- Dire Warbear Harness and Dire Warbear Woolies (Meilosh, Felwood) are now in the item data, taken from QuestieDB.

## 0.9.5

- Cheaper enchants for every list. Where a guide names no cheaper enchant, TierList picks the same kind of stat one step smaller. For example, Greater Spellpower (16) becomes Spell Power (12), Spellblasting (65) becomes Mighty Spell Power (55), and Healing Power bracers (24) become Lesser Healing Power (16). The hover says "Picked by TierList" so you can tell these picks from the guide's own.
- Head: Lesser Arcanum of Voracity, because there is no smaller spell damage Arcanum (Stamina for the tank list, Intellect or Spirit for healers). Legs: Mystic Rugged Armor Kit. Hands and feet with a Mystic Rugged Armor Kit: Mystic Thick Armor Kit.
- No cheaper pick where nothing smaller of the same kind exists: the necklace enchants, Chromatic Mantle of the Dawn, Crusader, the shield block enchant, Minor Speed and Off-Hand Wisdom.
- The ConquestCapped lists (Balance Druid, Discipline Priest) keep the guide's own cheaper options, including the slots where the guide says no cheaper enchant is worth it.

## 0.9.4

- Cheaper enchants. Where a guide names a cheaper option for a slot, it is shown next to the best enchant, with a coin icon and "cheaper:", for example "Subtlety  cheaper: Greater Resistance". It works like the best enchant: hover for details, click to search the Auction House, shift-click to link it. For weapons, the cheaper option matches the weapon type (one-hander or staff).
- The Discipline Priest list now takes its enchants from ConquestCapped's Discipline Priest enchant guide, which names a best and a cheaper enchant for every slot. Before, they came from Wowhead's gear sets. The cheaper head and legs option is Lesser Arcanum of Voracity (Intellect or Spirit).
- Cheaper options come from ConquestCapped's guides (Balance Druid and Discipline Priest). The other guides name only one enchant per slot.

## 0.9.3

- Enchants. Each ready-made list shows the best enchant for each slot next to the slot name, for example "Arcanum of Focus" on Head and Legs. The enchants come from the same guide as the list: Grayston's sheet, Alacor's and Jurdi's videos, the Wowhead guides, ConquestCapped's Balance Druid enchant guide and the wowsims set.
- Hover an enchant to see what it does, the guide's own words, and other options the guide names, such as a cheaper enchant or the staff enchant.
- Click an enchant to search the Auction House for it. For an Arcanum it searches the Libram as well, and for an enchanting formula it searches the formula. If the Auction House is closed, the search starts when you open it. It uses Auctionator if you have it, otherwise Blizzard's search box. Shift-click links the enchant in chat.
- The **List** button keeps long list names inside the button (cut off with "..."). Hover it to see the full name and the list's details.

## 0.9.2

- New list "Holy Healer (Wowhead pre-raid)" for Paladins, from Wowhead's Holy Paladin BiS guide by Harreks. It has 62 items. Its notes give vendor prices in gold or Tarnished Undermine Real, and mark the two-hand weapons; the guide's BiS set uses a one-hander and an off hand.
- The new list is not ticked for any character. Tick it in the **List** menu to use it.
- List names are shown in their class colour everywhere: the List menu, the window, tooltips, loot banners, chat and the minimap menu. For example, Druid lists are orange and Paladin lists are pink. Class and character names in the List menu and the Edit dialog are coloured too. Lists for any class stay white.
- In the List menu, the list shown in the window has a tinted background instead of a coloured name.
- The List menu is shorter: each row shows only the list name and its item count. Hover a name to see the class, spec (main spec or offspec), who uses it and where it comes from.
- Item tooltips only show the lists that are ticked for the character you play. The option "Other characters' lists in tooltips" and `/tl others` are gone.
- More space between check boxes and their text, in the List menu and in all dialogs.
- A new list takes the class its name mentions ("Resto Druid" becomes a Druid list), unless you pick a class yourself. Before, it always got the class of the character you were playing.
- One-time fix at your next login: your own lists whose name mentions a different class than the one they were saved with get that class. The chat says which ones.

## 0.9.1

- Opening a list no longer makes it count for your character. Before, every list you looked at showed up in your tooltips and loot alerts.
- The List menu has a box next to each list. Tick it to use the list for your current character (tooltips, NEED banner, dungeon pop-up); click the name to just show the list. Lists of another class say so, for example "Druid list".
- New "Use for <character>" box at the bottom of the window, for the list that is shown.
- One-time clean-up at your next login: lists of another class that only got tied to a character because it opened them are taken off that character. The chat says which ones.
- Lists you import as a new list count for you right away if they are for your class.

## 0.9.0

- First public release on GitHub. Install and update with WowUp-CF (**Get Addons > Install from URL**), or download the zip.
- Version check. TierList users in the same group or guild tell each other their versions, and an older copy prints once that a newer one is out, with the download link.
- New command `/tl version`.

## 0.8.2

- New list "Discipline (Wowhead pre-raid)" for Priests, from Wowhead's Discipline Priest BiS guide by Voulk. It has 62 items. Its notes say which items are in the guide's Spendy and Budget sets.

## 0.8.1

- New list "Balance (ConquestCapped pre-raid)" for Druids, from ConquestCapped's Balance Druid pre-raid BiS guide. It has 72 items, with the BiS set as S and the realistic set as A.

## 0.8.0

- Better item sources, now also from ForeverDungeonJournal and QuestieDB. This adds quest chains, quest zones, combined items and vendor drops. Almost no items are "unknown" any more.
- BoE items are marked "(BoE, AH)", and the Auctionator price is shown when Auctionator is installed.
- Vendor prices in gold, currencies, honor or marks are recorded when you open a vendor window, and then shown in tooltips.

## 0.7.0 - 0.7.1

- Main spec and offspec per list, read from your talent tree. Offspec drops get a blue "Offspec - Greed" banner, with no Need prompt and no sound.
- New command `/tl spec`, plus a spec choice in the Edit dialog.
- New list "Prot Tank (Jurdi pre-raid)" for Paladins. It is offspec unless you are specced Protection.
- Ready-made lists can now receive later items once.

## 0.6.0 - 0.6.1

- New list "Shockadin (Grayston pre-raid)" from Grayston's 2H Shockadin pre-raid guide. It is the active list for Paladins.
- New list "Shockadin (Alacor pre-raid)" from Alacor's video.

## 0.5.0

- Fill dialog, with filters for source (dungeons, quests, vendors, crafting, PvP), quality and place.
- Full GearQuest ranking. PvP items are marked.

## 0.4.0

- EllesmereUI look when EllesmereUI is installed, otherwise a flat style.

## 0.3.0

- Minimap button.

## 0.2.0

- Fill, with `/tl fill` and `/tl unfill`: adds GearQuest's level-60 picks per slot.
- Sixty Upgrades set import.

## 0.1.0

- First version: S/A/B/C lists per slot and per character, drop sources, tooltips, the Need banner, the dungeon pop-up, and wowsims import.
