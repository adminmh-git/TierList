-- Wowhead's class guides (0.24.0): builds a second set of ready-made lists from Data\Wowhead.lua, next to MythicSim's.
-- The window shows one source at a time (TL:SetSource). Like MythicSim.lua: compact data, notes made when shown.
local _, TL = ...
local W, M = TL.Wowhead, TL.Mythic

local PHASE = {
    pre = { id = "preraid", label = "Pre-Raid", name = "pre-raid", text = "pre-raid: dungeons, quests, crafting, reputation, " ..
        "vendors and PvP, no raid drops" },
    raid = { id = "raid", label = "Raid", name = "raid", text = "raid (Tier 1): Hyjal Summit, The Barrow Deeps and Onyxia, plus " ..
        "what stays good from before" },
}
W.rows = {} -- seed id -> item id -> { rank word, mark, other slot, phase }

local MYTHIC_SET = {}
for _, set in ipairs(TL.PHASE_SETS) do
    MYTHIC_SET[set.key] = set
end

for _, b in ipairs(W.builds) do
    local classWord = b.class:sub(1, 1) .. b.class:sub(2):lower()
    local full = b.name:gsub("^[^,]+", "%0 " .. classWord) -- "Survival Hunter, melee"
    local set = { key = "wowhead-" .. b.key, class = b.class, spec = b.spec, main = b.main, label = b.name,
        source = "wowhead", pair = {} }
    for _, key in ipairs(b.pair) do
        set.pair[#set.pair + 1] = "mythicsim-" .. key
    end
    -- Wowhead's gear guides name no talents: the ones of MythicSim's build, labelled as such
    local twin = MYTHIC_SET[b.pair[1]]
    if twin and twin.talents then
        set.talents, set.talentsFrom = twin.talents, "MythicSim"
    end
    for _, phase in ipairs({ "pre", "raid" }) do
        local p = PHASE[phase]
        local id = "wowhead-" .. b.key .. "-" .. p.id
        local seed = {
            id = id, name = full .. " (Wowhead " .. p.name .. ")", class = b.class, spec = b.spec,
            build = "Level 60 " .. full .. ", " .. p.text .. ". S = best in slot in the guide, A = nearly as good, B = good " ..
                "or best only against some enemies, C = other options. Hover an item for the guide's own word.",
            source = "Wowhead - " .. full .. " guide by " .. b.author .. " (" .. b.date .. "), wowhead.com/forever",
            minLevel = 58, manual = true, quiet = true,
            tiers = { S = {}, A = {}, B = {}, C = {} }, slots = {}, faction = W.faction,
        }
        local rows = {}
        for row in b[phase].items:gmatch("[^;]+") do
            local item, slot, tier, rank, mark, other = strsplit(",", row)
            item = tonumber(item)
            -- the best one a faction can get where the guide's best is only for the other one
            if (mark == "h" and TL.playerFaction ~= "Alliance") or (mark == "a" and TL.playerFaction ~= "Horde") then
                tier = "S"
            end
            rows[item] = { W.ranks[tonumber(rank or "")], mark or "", W.slots[tonumber(other or "")], p.name }
            table.insert(seed.tiers[tier], item)
            seed.slots[item] = W.slots[tonumber(slot)]
        end
        W.rows[id] = rows
        TL.Seeds[#TL.Seeds + 1] = seed
        set[#set + 1] = { id, p.label }
    end
    TL.PHASE_SETS[#TL.PHASE_SETS + 1] = set
end
for key, set in pairs(MYTHIC_SET) do
    set.key, set.source = "mythicsim-" .. key, "mythicsim"
end

local HAND = { MAINHAND = "main hand", OFFHAND = "off hand" }

-- The note of an item in a Wowhead list; nil for other lists and items added by hand.
function TL.WowheadNote(seedId, id)
    local r = seedId and W.rows[seedId] and W.rows[seedId][id]
    if not r then
        return nil
    end
    local rank, mark, other, phase = r[1], r[2], r[3], r[4]
    local parts = {}
    if rank then
        parts[1] = "ranked \"" .. rank .. "\""
    end
    if mark == "s" then
        parts[#parts + 1] = "in the guide's " .. phase .. " set"
    elseif mark:find("^o:") then
        parts[#parts + 1] = "in the guide's " .. mark:sub(3) .. " set"
    elseif mark == "f" then
        parts[#parts + 1] = "the first one in the guide's table that needs no raid"
    elseif (mark == "h" and TL.playerFaction ~= "Alliance") or (mark == "a" and TL.playerFaction ~= "Horde") then
        parts[#parts + 1] = "the best one in the guide's table for your faction"
    end
    local s = "Wowhead: " .. (#parts > 0 and table.concat(parts, ", ") or "listed") .. "."
    if other then
        s = s .. " Also listed as " .. (HAND[other] or other:lower()) .. "."
    end
    local token = M.token[id]
    if token then
        s = s .. " Drops as the token 'Corrupted " .. token .. "'; Loren Ravenlock (Mount Hyjal) has the quest that turns it " ..
            "into this piece."
    end
    return s
end
