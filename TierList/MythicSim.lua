-- MythicSim's BiS lists (0.21.0): builds the ready-made lists of every class and build from Data\MythicSim.lua.
-- The data is compact (one string per list); tiers, slots and the notes are worked out here, and the notes are
-- made when they are shown, so 75 lists do not fill the saved variables with text.
local _, TL = ...
local M = TL.Mythic
TL.Seeds = TL.Seeds or {}
TL.PHASE_SETS = TL.PHASE_SETS or {}

local PAGE_SLOTS = { "head", "neck", "shoulders", "back", "chest", "wrists", "hands", "waist", "legs", "feet",
    "ring 1", "ring 2", "trinket 1", "trinket 2", "main hand", "off hand", "ranged" }
local SLOT_KEYS = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER", "FINGER", "TRINKET", "TRINKET", "MAINHAND", "OFFHAND", "RANGED" }
local PHASE = {
    pre = { id = "preraid", name = "pre-raid", text = "pre-raid: dungeons, quests, crafting, reputation and vendors, " ..
        "no raid drops" },
    raid = { id = "raid", name = "raid", text = "raid (Tier 1): Hyjal Summit, The Barrow Deeps and Onyxia, plus what " ..
        "stays good from before" },
}
M.rows = {} -- seed id -> item id -> { slot, value, otherSlot, otherValue, unconfirmed, sets }
M.best = {} -- seed id -> page slot -> { item ids }

local function Tier(v)
    if v == "b" then
        return "S"
    end
    local n = tonumber(v) or 0 -- "t" = a tie
    return n <= 1 and "A" or n <= 2 and "B" or "C"
end

-- the leveling lists of a class end where these start (shown list only, see seed.replaces)
local LEVELING = {
    WARRIOR = { "tierlist-prot-warrior-leveling-1", "tierlist-prot-warrior-leveling-21", "tierlist-prot-warrior-leveling-41" },
    PRIEST = { "tierlist-shadow-priest-leveling-1", "tierlist-shadow-priest-leveling-21", "tierlist-shadow-priest-leveling-41" },
    MAGE = { "tierlist-mage-arcane-leveling" },
}

for _, b in ipairs(M.builds) do
    -- one build in the window: its button says "Combat", the phase buttons switch between its lists (0.22.0)
    local classWord = b.class:sub(1, 1) .. b.class:sub(2):lower()
    local set = { key = b.key, class = b.class, spec = b.spec, main = b.main, talents = b.talents, label = (b.name:gsub("%s*" .. classWord, "")) }
    for _, phase in ipairs({ "pre", "raid" }) do
        local d, p = b[phase], PHASE[phase]
        if d then
            local id = "mythicsim-" .. b.key .. "-" .. p.id
            local seed = {
                id = id, name = b.name .. " (" .. p.name .. ")", class = b.class, spec = b.spec,
                build = "Level 60 " .. b.name .. ", " .. p.text .. ". S = the simmed best-in-slot set (" .. d.value ..
                    " as " .. b.race .. "), A = alternatives up to 1% worse, B = up to 2%, C = more; each one swapped " ..
                    "in alone. MythicSim calls the lists provisional.",
                source = M.source, minLevel = 58,
                manual = true, -- never handed out by EnsureActive (a new character must not get a random build)
                quiet = true, -- one chat line for all of them, not one each
                tiers = { S = {}, A = {}, B = {}, C = {} }, slots = {}, faction = M.faction,
            }
            if phase == "pre" and b.main then
                -- a level-58+ character of this talent tree without a list, or still on a leveling list, gets it
                seed.activate, seed.replaces = "spec", LEVELING[b.class]
            end
            local rows, best = {}, {}
            for row in d.items:gmatch("[^;]+") do
                local item, slot, value, oslot, ovalue, un, sets = strsplit(",", row)
                item, slot = tonumber(item), tonumber(slot)
                rows[item] = { slot, value, tonumber(oslot or ""), ovalue, un == "u", sets }
                local t = seed.tiers[Tier(value)]
                t[#t + 1] = item
                seed.slots[item] = SLOT_KEYS[slot]
                if value == "b" then
                    best[slot] = best[slot] or {}
                    table.insert(best[slot], item)
                end
                if ovalue == "b" then
                    best[tonumber(oslot)] = best[tonumber(oslot)] or {}
                    table.insert(best[tonumber(oslot)], item)
                end
            end
            M.rows[id], M.best[id] = rows, best
            TL.Seeds[#TL.Seeds + 1] = seed
            set[#set + 1] = { id, phase == "pre" and "Pre-Raid" or "Raid" }
        end
    end
    TL.PHASE_SETS[#TL.PHASE_SETS + 1] = set
end

-- "0.98% worse than Ironfoe"; where the factions have their own best item, the one of the player's faction
local function Worth(seedId, slot, value)
    if value == "b" then
        return "best in slot (" .. PAGE_SLOTS[slot] .. ")"
    end
    local than
    for _, id in ipairs(M.best[seedId][slot] or {}) do
        local f = M.faction[id]
        if not than or f == TL.playerFaction then
            than = id
        end
    end
    local d = than and TL.ItemDB and TL.ItemDB[than]
    local name = d and d[1] or "the best item"
    if value == "t" then
        return "a tie with " .. name
    end
    return value .. "% worse than " .. name
end

-- The note of an item in a MythicSim list; nil for other lists and items added by hand.
function TL.MythicNote(seedId, id)
    local r = seedId and M.rows[seedId] and M.rows[seedId][id]
    if not r then
        return nil
    end
    local s = "MythicSim: " .. Worth(seedId, r[1], r[2]) .. "."
    if r[3] then
        s = s .. " As " .. PAGE_SLOTS[r[3]] .. ": " .. Worth(seedId, r[3], r[4]) .. "."
    end
    if M.from[id] then
        s = s .. " " .. M.from[id] .. "."
    end
    if M.token[id] then
        s = s .. " Drops as the token 'Corrupted " .. M.token[id] .. "'; Loren Ravenlock (Mount Hyjal) has the quest " ..
            "that turns it into this piece."
    end
    if r[6] and r[6] ~= "" then
        s = s .. " With more set pieces: " .. r[6] .. "."
    end
    if r[5] then
        s = s .. " MythicSim has not confirmed this drop in Forever yet."
    end
    return s
end
