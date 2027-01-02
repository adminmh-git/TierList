-- TierList: your own S/A/B/C tier lists per gear slot, for any build and any character.
-- Core: saved data, lists, item facts, equipped/owned state, upgrade logic, events, slash commands.
local ADDON, TL = ...
_G.TierList = TL
TL.VERSION = "0.26.0"
BINDING_HEADER_TIERLIST = "TierList"
BINDING_NAME_TIERLIST_TOGGLE = "Open / close TierList"
BINDING_NAME_TIERLIST_OVERVIEW = "Show / hide the overview (stays open)"

-- ---------------------------------------------------------------------------
-- Constants
-- ---------------------------------------------------------------------------
TL.TIERS = { "S", "A", "B", "C" }
TL.TIER_RANK = { S = 1, A = 2, B = 3, C = 4 }
TL.TIER_RGB = {
    S = { 1.00, 0.50, 0.00 },
    A = { 0.64, 0.21, 0.93 },
    B = { 0.00, 0.44, 0.87 },
    C = { 0.12, 0.75, 0.00 },
}
TL.TIER_HEX = { S = "ffff8000", A = "ffa335ee", B = "ff0070dd", C = "ff1eff00" }
TL.UNRANKED = 99

TL.SLOTS = {
    { key = "HEAD", label = "Head", inv = { 1 } },
    { key = "NECK", label = "Neck", inv = { 2 } },
    { key = "SHOULDER", label = "Shoulder", inv = { 3 } },
    { key = "BACK", label = "Back", inv = { 15 } },
    { key = "CHEST", label = "Chest", inv = { 5 } },
    { key = "WRIST", label = "Wrist", inv = { 9 } },
    { key = "HANDS", label = "Hands", inv = { 10 } },
    { key = "WAIST", label = "Waist", inv = { 6 } },
    { key = "LEGS", label = "Legs", inv = { 7 } },
    { key = "FEET", label = "Feet", inv = { 8 } },
    { key = "FINGER", label = "Rings", inv = { 11, 12 } },
    { key = "TRINKET", label = "Trinkets", inv = { 13, 14 } },
    { key = "MAINHAND", label = "Main Hand", inv = { 16 } },
    { key = "OFFHAND", label = "Off Hand", inv = { 17 } },
    { key = "RANGED", label = "Ranged / Relic", inv = { 18 } },
    { key = "OTHER", label = "Other", inv = {} },
}
TL.SLOT_BY_KEY = {}
for i, s in ipairs(TL.SLOTS) do
    s.index = i
    TL.SLOT_BY_KEY[s.key] = s
end

local EQUIPLOC_SLOT = {
    INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CLOAK = "BACK",
    INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST", INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS",
    INVTYPE_WAIST = "WAIST", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
    INVTYPE_TRINKET = "TRINKET", INVTYPE_2HWEAPON = "MAINHAND", INVTYPE_WEAPON = "MAINHAND",
    INVTYPE_WEAPONMAINHAND = "MAINHAND", INVTYPE_WEAPONOFFHAND = "OFFHAND", INVTYPE_SHIELD = "OFFHAND",
    INVTYPE_HOLDABLE = "OFFHAND", INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED",
    INVTYPE_THROWN = "RANGED", INVTYPE_RELIC = "RANGED",
}
TL.EQUIPLOC_SLOT = EQUIPLOC_SLOT

local KIND_LABEL = {
    B = "Boss drop", T = "Trash drop", R = "Rare drop", W = "World drop", Q = "Quest", P = "Crafted",
    V = "Vendor", O = "Container", C = "Container", F = "Fishing", U = "Unknown source",
}

local CLASS_NAMES = {
    WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}
TL.CLASS_NAMES = CLASS_NAMES
TL.CLASS_ORDER = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

-- Class colours (0.9.2): the game's own (CUSTOM_CLASS_COLORS from a class colour addon, else
-- RAID_CLASS_COLORS), these values only if the client has neither.
local CLASS_HEX = {
    WARRIOR = "ffc69b6d", PALADIN = "fff48cba", HUNTER = "ffaad372", ROGUE = "fffff468", PRIEST = "ffffffff",
    SHAMAN = "ff0070dd", MAGE = "ff3fc7eb", WARLOCK = "ff8788ee", DRUID = "ffff7c0a",
}

-- "ffrrggbb" for a class file name, nil for none / unknown
function TL.ClassHex(class)
    if not class then
        return nil
    end
    local c = (type(CUSTOM_CLASS_COLORS) == "table" and CUSTOM_CLASS_COLORS[class])
        or (type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[class])
    if type(c) == "table" then
        if type(c.colorStr) == "string" and #c.colorStr == 8 then
            return c.colorStr
        end
        if type(c.r) == "number" then
            local function b(v) return math.floor(math.max(0, math.min(1, v or 1)) * 255 + 0.5) end
            return string.format("ff%02x%02x%02x", b(c.r), b(c.g), b(c.b))
        end
    end
    return CLASS_HEX[class]
end

-- text (default: the class name) in the class colour; plain text without a class
function TL.ClassText(class, text)
    text = text or (class and (CLASS_NAMES[class] or class)) or ""
    local hex = TL.ClassHex(class)
    return hex and ("|c" .. hex .. text .. "|r") or text
end

-- a list's name in its class colour; lists for any class get `plain` (a "|cff..." code) or none
function TL:ListName(list, plain)
    if not list then
        return ""
    end
    local hex = TL.ClassHex(list.class)
    if hex then
        return "|c" .. hex .. (list.name or "") .. "|r"
    end
    return plain and (plain .. (list.name or "") .. "|r") or (list.name or "")
end

-- Class icon as a texture code for text (0.11.0), "" without a class. The client's own coordinates
-- (CLASS_ICON_TCOORDS), these only if it has none.
local CLASS_ICON_TEX = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local CLASS_COORDS = {
    WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 },
    ROGUE = { 0.49609375, 0.7421875, 0, 0.25 }, DRUID = { 0.7421875, 0.98828125, 0, 0.25 },
    HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
    PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
    PALADIN = { 0, 0.25, 0.5, 0.75 },
}
function TL.ClassIcon(class, size)
    local c = class and ((type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[class]) or CLASS_COORDS[class])
    if type(c) ~= "table" or #c < 4 then
        return ""
    end
    size = size or 14
    local function px(v) return math.floor(v * 256 + 0.5) end
    return string.format("|T%s:%d:%d:0:0:256:256:%d:%d:%d:%d|t", CLASS_ICON_TEX, size, size, px(c[1]), px(c[2]), px(c[3]), px(c[4]))
end

-- the same icon on a texture (the class buttons, 0.22.0)
function TL.SetClassIcon(tex, class)
    local c = (type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[class]) or CLASS_COORDS[class]
    tex:SetTexture(CLASS_ICON_TEX)
    if type(c) == "table" and #c >= 4 then
        -- a little inside the round border of the art
        local w, h = (c[2] - c[1]) * 0.08, (c[4] - c[3]) * 0.08
        tex:SetTexCoord(c[1] + w, c[2] - w, c[3] + h, c[4] - h)
    end
end

-- A list's name without the source in brackets (0.11.0): "Resto Shaman (ConquestCapped pre-raid)" ->
-- "Resto Shaman". When another of `others` has the same short name the source stays, without
-- "pre-raid": "Shockadin (Grayston)".
local function Short(name)
    local s = TL.Trim((name:gsub("%s*%b()%s*$", "")))
    return s ~= "" and s or name
end
function TL:ShortListName(list, others)
    local name = list and list.name or ""
    local short = Short(name)
    for _, o in ipairs(others or {}) do
        if o ~= list and Short(o.name or "") == short then
            local src = name:match("%(([^()]*)%)%s*$")
            src = src and TL.Trim((src:gsub("%s*pre%-raid", "")))
            if src and src ~= "" then
                return short .. " (" .. src .. ")"
            end
            return name
        end
    end
    return short
end

local DEFAULT_SETTINGS = {
    alerts = true,        -- banner on loot rolls / loot window
    sound = true,         -- sound with an upgrade banner
    chat = true,          -- chat line with alerts and loot
    tooltip = true,       -- TierList lines in item tooltips (only lists the character uses, since 0.9.2)
    popup = true,         -- "drops here" pop-up when entering a dungeon or raid
    hideWorse = true,     -- search and dungeon pop-up leave out items when the character has better ones (0.25.0)
    shopAuto = true,      -- the enchant shopping list opens with the Auction House when something is on it (0.26.0)
}

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------
-- Newer clients can return hidden ("secret") values. Treat them as missing.
function TL.Plain(v)
    if issecretvalue and issecretvalue(v) then
        return nil
    end
    return v
end
local Plain = TL.Plain

local reported = {}
-- Runs fn safely. The first error of each kind is printed once, the rest stay quiet.
function TL.Safe(key, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not reported[key] then
        reported[key] = true
        TL.Print("|cffff5555error in " .. tostring(key) .. ":|r " .. tostring(err))
    end
    return ok
end

function TL.Print(msg)
    local frame = DEFAULT_CHAT_FRAME or ChatFrame1
    if frame then
        frame:AddMessage("|cff33ff99TierList|r: " .. tostring(msg))
    end
end

function TL.Trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- 0.18.2: the head of a build text for one short line, up to the first ":", " (", ". " or " - ":
-- "Level 60 Arcane/Fire Mage (Arcane Power, ...): the top 5 ..." -> "Level 60 Arcane/Fire Mage".
-- The whole text stays in the list tooltip.
function TL.ShortBuild(build)
    build = TL.Trim(build)
    local cut = #build + 1
    for _, sep in ipairs({ ":", " (", ". ", " - " }) do
        local p = build:find(sep, 1, true)
        if p and p > 1 and p < cut then
            cut = p
        end
    end
    return TL.Trim(build:sub(1, cut - 1))
end

function TL.TierText(tier)
    if not tier then
        return "|cff888888-|r"
    end
    return "|c" .. (TL.TIER_HEX[tier] or "ffffffff") .. tier .. "|r"
end

function TL.ItemIDFromLink(link)
    if type(link) ~= "string" then
        return nil
    end
    return tonumber(link:match("item:(%d+)"))
end

local function GetInfoInstant(id)
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not fn then
        return nil
    end
    local ok, itemID, itemType, itemSubType, equipLoc, icon, classID, subClassID = pcall(fn, id)
    if not ok then
        return nil
    end
    return itemID, itemType, itemSubType, equipLoc, icon, classID, subClassID
end

local function GetInfo(id)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not fn then
        return nil
    end
    local ok, name, link, quality, ilvl, reqLevel, _, _, _, equipLoc, icon = pcall(fn, id)
    if not ok then
        return nil
    end
    return name, link, quality, ilvl, reqLevel, equipLoc, icon
end

-- Name, quality, icon, equip location, required level, item level, sub type (Plate, Cloth, ...).
function TL:ItemBasics(id)
    local db = self.ItemDB and self.ItemDB[id]
    local _, _, subType, equipLoc, icon = GetInfoInstant(id)
    local name, quality, ilvl, reqLevel
    if db then
        name, quality, reqLevel, ilvl = db[1], db[2], db[3], db[4]
    end
    if not name or not quality then
        local n, _, q, il, rl, el, ic = GetInfo(id)
        name = name or n
        quality = quality or q
        ilvl = ilvl or il
        reqLevel = reqLevel or rl
        equipLoc = equipLoc or el
        icon = icon or ic
    end
    return name, quality, icon, equipLoc, reqLevel, ilvl, subType
end

function TL:QualityHex(q)
    local c = ITEM_QUALITY_COLORS and q and ITEM_QUALITY_COLORS[q]
    if c and c.hex then
        return c.hex
    end
    if c and c.r then
        return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
    end
    return "|cffffffff"
end

function TL:ItemLink(id)
    local _, link = GetInfo(id)
    if link then
        return link
    end
    local name, q = self:ItemBasics(id)
    return self:QualityHex(q) .. "|Hitem:" .. id .. "::::::::::::|h[" .. (name or ("item " .. id)) .. "]|h|r"
end

function TL:ColoredName(id)
    local name, q = self:ItemBasics(id)
    return self:QualityHex(q) .. (name or ("item " .. id)) .. "|r"
end

local slotCache = {}
function TL:DefaultSlotKey(id)
    local cached = slotCache[id]
    if cached then
        return cached
    end
    local _, _, _, equipLoc = GetInfoInstant(id)
    if not equipLoc or equipLoc == "" then
        local _, _, _, _, _, el = GetInfo(id)
        equipLoc = el
    end
    local key = EQUIPLOC_SLOT[equipLoc or ""]
    if key then
        slotCache[id] = key
    end
    return key or "OTHER"
end

function TL:EquipLoc(id)
    local _, _, _, equipLoc = GetInfoInstant(id)
    return equipLoc
end

function TL:SlotKeyFor(id, entry)
    if entry and entry.slot and TL.SLOT_BY_KEY[entry.slot] then
        return entry.slot
    end
    return self:DefaultSlotKey(id)
end

-- 2 = binds when equipped (tradeable, so the Auction House), 1 = binds when picked up, nil = not known
-- yet (item not cached).
function TL:BindType(id)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not fn or not id then
        return nil
    end
    local r = { pcall(fn, id) }
    if not r[1] then
        return nil
    end
    return tonumber(Plain(r[15]))
end

function TL:IsBoE(id)
    return self:BindType(id) == 2
end

function TL.MoneyText(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

-- What a vendor wants for the item ("75 Tarnished Undermine Real", "1g 20s + 3 Marks"), recorded when a
-- vendor window was open (any character of the account), or nil.
function TL:VendorCost(id)
    local v = self.db and self.db.vendorCost and self.db.vendorCost[id]
    if v then
        return v.text, v.vendor
    end
end

-- Auction House price from Auctionator (its public API), or nil.
function TL:AHPrice(id)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (api and api.GetAuctionPriceByItemID) then
        return nil
    end
    local ok, price = pcall(api.GetAuctionPriceByItemID, "TierList", id)
    price = ok and tonumber(Plain(price)) or nil
    return price and price > 0 and price or nil
end

-- One short line about where an item comes from (+ vendor cost when known, + "BoE, AH" when tradeable).
function TL:SourceShort(id)
    local s = self:SourceBase(id)
    if self:IsBoE(id) then
        s = s .. " (BoE, AH)"
    end
    return s
end

function TL:SourceBase(id)
    local d = self.ItemDB and self.ItemDB[id]
    if not d then
        return "Source unknown"
    end
    local kind, zone, who, rate, detail = d[5], d[6], d[7], d[8], d[9]
    local cost = self:VendorCost(id)
    if d[10] then
        return "PvP: " .. (cost or "Honor / marks")
    end
    local rateText = rate and string.format(" (%s%%)", (rate == math.floor(rate)) and tostring(rate) or string.format("%.1f", rate)) or ""
    if kind == "B" or kind == "R" or kind == "T" then
        local prefix = (detail and detail:find("pattern", 1, true)) and "Pattern from " or ""
        local s = prefix .. (who or KIND_LABEL[kind]) .. rateText
        if zone then
            s = s .. " - " .. zone
        end
        return s
    elseif kind == "Q" then
        return "Quest: " .. (who or "?") .. (zone and (" - " .. zone) or "")
    elseif kind == "P" then
        local skill = detail and detail:match("skill (%d+)")
        return "Crafted: " .. (who or "profession") .. (skill and (" " .. skill) or "")
    elseif kind == "V" then
        return "Vendor: " .. (who or "?") .. (zone and (" - " .. zone) or "") .. (cost and (": " .. cost) or "")
    elseif kind == "W" then
        local lo, hi
        if detail then
            lo, hi = detail:match("level (%d+)%-(%d+)")
        end
        return "World drop" .. ((lo and hi) and (" (lvl " .. lo .. "-" .. hi .. ")") or "")
    elseif kind == "O" or kind == "C" then
        return "Container" .. (who and (": " .. who) or "") .. (zone and (" - " .. zone) or "")
    elseif kind == "F" then
        return "Fishing"
    end
    return KIND_LABEL[kind] or "Source unknown"
end

function TL:SourceDetail(id)
    local d = self.ItemDB and self.ItemDB[id]
    return d and d[9]
end

function TL:SourceZone(id)
    local d = self.ItemDB and self.ItemDB[id]
    if d and (d[5] == "B" or d[5] == "T") then
        return d[6]
    end
end

-- ---------------------------------------------------------------------------
-- Saved data
-- ---------------------------------------------------------------------------
function TL:InitDB()
    TierListDB = TierListDB or {}
    local db = TierListDB
    db.version = db.version or 1
    db.lists = db.lists or {}
    db.nextId = db.nextId or 1
    db.active = db.active or {}
    db.chars = db.chars or {}
    db.collapsed = db.collapsed or {}
    db.window = db.window or {}
    db.settings = db.settings or {}
    for k, v in pairs(DEFAULT_SETTINGS) do
        if db.settings[k] == nil then
            db.settings[k] = v
        end
    end
    self.db = db
end

function TL:CharKey()
    return self.charKey
end

function TL:CharLabel(key)
    local c = self.db.chars[key]
    if c and c.name then
        return c.name
    end
    return (tostring(key):gsub("%-$", ""))
end

-- a character's name in its class colour
function TL:CharName(key)
    local c = self.db.chars[key]
    return TL.ClassText(c and c.class, self:CharLabel(key))
end

function TL:RegisterChar()
    local name = Plain(UnitName("player")) or "?"
    local realm = Plain(GetRealmName and GetRealmName()) or ""
    -- The GUID stays the same even if the realm name (blank on some Forever builds) changes.
    local guid = UnitGUID and Plain(UnitGUID("player"))
    self.charKey = (type(guid) == "string" and guid ~= "") and guid or (name .. "-" .. realm)
    local _, classFile = UnitClass("player")
    self.playerClass = Plain(classFile)
    self.playerFaction = UnitFactionGroup and Plain((UnitFactionGroup("player"))) or nil
    self.db.chars[self.charKey] = { name = name, realm = realm, class = self.playerClass, faction = self.playerFaction, seen = time() }
end

-- ---------------------------------------------------------------------------
-- Lists
-- ---------------------------------------------------------------------------
function TL:GetList(id)
    return id and self.db.lists[id]
end

function TL:SortedLists()
    local out = {}
    for _, l in pairs(self.db.lists) do
        out[#out + 1] = l
    end
    table.sort(out, function(a, b)
        return (a.name or ""):lower() < (b.name or ""):lower()
    end)
    return out
end

function TL:CreateList(name, class, build)
    local id = self.db.nextId
    self.db.nextId = id + 1
    local list = {
        id = id, name = name ~= "" and name or ("List " .. id), class = class, build = build or "",
        chars = {}, items = {}, created = time(), modified = time(),
    }
    self.db.lists[id] = list
    return list
end

function TL:DeleteList(id)
    local list = self.db.lists[id]
    if not list then
        return
    end
    self.db.lists[id] = nil
    for key, lid in pairs(self.db.active) do
        if lid == id then
            self.db.active[key] = nil
        end
    end
    self:EnsureActive()
    self:Changed()
end

function TL:GetActiveList()
    return self:GetList(self.db.active[self.charKey])
end

-- The active list is the one shown in the window (and the target of /tl add). Showing a list does NOT
-- make it count for the character any more (0.9.1): that is list.chars, ticked with the
-- "Use for" box in the window or the Edit dialog.
function TL:SetActiveList(id)
    local list = self:GetList(id)
    if not list then
        return
    end
    self.db.active[self.charKey] = id
    self:Changed()
end

-- One build = one entry in the window (0.22.0), its phases are lists of their own that the phase buttons switch
-- between (0.20.0). MythicSim.lua and Wowhead.lua (loaded before) put their builds in, marked with their source; these are TierList's leveling lists. A set is
-- { key, class, label, spec, main, leveling, { seed id, phase label }, ... } in phase order.
TL.PHASE_SETS = TL.PHASE_SETS or {}
for _, set in ipairs({
    { key = "arcane-leveling", class = "MAGE", label = "Arcane leveling", leveling = true,
      { "tierlist-mage-arcane-leveling", "1-57" } },
    { key = "shadow-leveling", class = "PRIEST", label = "Shadow leveling", leveling = true,
      { "tierlist-shadow-priest-leveling-1", "1-20" }, { "tierlist-shadow-priest-leveling-21", "21-40" },
      { "tierlist-shadow-priest-leveling-41", "41-60" } },
    { key = "heal-leveling", class = "PRIEST", label = "Heal leveling", leveling = true,
      { "tierlist-heal-priest-leveling-1", "1-20" }, { "tierlist-heal-priest-leveling-21", "21-40" },
      { "tierlist-heal-priest-leveling-41", "41-60" } },
    { key = "prot-leveling", class = "WARRIOR", label = "Protection leveling", leveling = true,
      { "tierlist-prot-warrior-leveling-1", "1-20" }, { "tierlist-prot-warrior-leveling-21", "21-40" },
      { "tierlist-prot-warrior-leveling-41", "41-60" } },
}) do
    table.insert(TL.PHASE_SETS, set)
end

function TL.IsMythic(list)
    return list and list.seedId and list.seedId:find("^mythicsim%-") ~= nil or false
end

-- A ready-made level-60 list, from MythicSim or Wowhead (0.24.0)
function TL.IsGuide(list)
    return TL.IsMythic(list) or (list and list.seedId and TL.Wowhead and TL.Wowhead.rows[list.seedId] ~= nil) or false
end

-- The guide's note on an item of a list: stored with the entry, or made from the source's data (0.21.0)
function TL:EntryNote(list, id, e)
    if e and e.note and e.note ~= "" then
        return e.note
    end
    return e and list and (TL.MythicNote and TL.MythicNote(list.seedId, id) or TL.WowheadNote and TL.WowheadNote(list.seedId, id)) or nil
end

-- The lists of a set that exist: { { label = "Pre-Raid", list = <list>, seedId = ... }, ... }
function TL:SetPhases(set)
    local out = {}
    for _, p in ipairs(set) do
        local done = self.db.seedsDone and self.db.seedsDone[p[1]]
        local l = done and self:GetList(done.list)
        if l then
            out[#out + 1] = { label = p[2], list = l, seedId = p[1] }
        end
    end
    return out
end

-- The set a list belongs to and its phases; nil for a list of your own
function TL:SetOf(list)
    if not list or not list.seedId then
        return nil
    end
    for _, set in ipairs(self.PHASE_SETS) do
        for _, p in ipairs(set) do
            if p[1] == list.seedId then
                return set, self:SetPhases(set)
            end
        end
    end
end

-- The phases of a list's build, nil when there is only the one (also when the player deleted the others)
function TL:PhaseLists(list)
    local _, phases = self:SetOf(list)
    return phases and #phases > 1 and phases or nil
end

-- 0.24.0: the ready-made builds come from two sources, the window shows one of them at a time.
TL.SOURCES = { { key = "mythicsim", label = "MythicSim" }, { key = "wowhead", label = "Wowhead" } }

function TL:Source()
    return self.db.window.source or "mythicsim"
end

-- The same build in the other source. Several MythicSim builds can share one Wowhead guide: the way back leads to
-- the one it was opened from.
function TL:Counterpart(set)
    local from = self.db.window.pairs and self.db.window.pairs[set.key]
    local found
    for _, other in ipairs(self.PHASE_SETS) do
        local mythic, wowhead = set, other
        if set.pair then
            mythic, wowhead = other, set
        end
        for i, key in ipairs(mythic.source == "mythicsim" and wowhead.pair or {}) do
            if key == mythic.key then
                if other.key == from then
                    return other
                end
                -- the pair names the closest build first
                if not found or i < found.rank then
                    found = { set = other, rank = i }
                end
            end
        end
    end
    return found and found.set
end

-- The list to show instead of this one when the window shows another source; the list itself if it has none
function TL:InSource(list, source)
    local set, phases = self:SetOf(list)
    if not set or not set.source or set.source == source then
        return list
    end
    local other = self:Counterpart(set)
    local there = other and self:SetPhases(other) or {}
    -- the same phase; a build with one list only (MythicSim's healers) says nothing, then the one picked last
    local want = #phases > 1 and list.seedId:find("%-raid$") and "Raid" or #phases > 1 and "Pre-Raid" or self.db.window.phase
    local pick
    for _, p in ipairs(there) do
        if not pick or p.label == want then
            pick = p.list
        end
    end
    return pick or list, pick and other
end

-- The MythicSim / Wowhead buttons: shows the same build and phase from that source, and when the character uses the
-- build, it uses that list from now on. Your own lists stay shown, only the builds next to them change.
function TL:SetSource(source)
    local list = self:GetActiveList()
    local set = self:SetOf(list)
    local to, other = self:InSource(list, source)
    self.db.window.source = source
    if other then
        self.db.window.pairs = self.db.window.pairs or {}
        self.db.window.pairs[other.key] = set.key
        if self:UsesList(list) then
            to.chars[self.charKey] = true
            self:OnlyPhase(to)
        end
        self:SetActiveList(to.id)
    else
        self:Changed()
    end
end

-- What the window offers for a class (0.22.0): one entry per build, { label, phases = { { label, list } } }.
-- Ready-made builds in their own order, leveling lists after them, then your own lists (also those for any class).
function TL:Builds(class)
    local out, seen = {}, {}
    for _, set in ipairs(self.PHASE_SETS) do
        if set.class == class then
            local phases = self:SetPhases(set)
            for _, p in ipairs(phases) do
                seen[p.list.id] = true
            end
            if #phases > 0 and (not set.source or set.source == self:Source()) then
                out[#out + 1] = { label = set.label, set = set, phases = phases }
            end
        end
    end
    for _, l in ipairs(self:SortedLists()) do
        if not seen[l.id] and (l.class == class or not l.class) then
            out[#out + 1] = { label = l.name, phases = { { list = l } } }
        end
    end
    return out
end

function TL:BuildHas(build, list)
    for _, p in ipairs(build.phases) do
        if p.list == list then
            return true
        end
    end
    return false
end

-- The list of a build this character uses, if any
function TL:BuildUsed(build)
    for _, p in ipairs(build.phases) do
        if self:UsesList(p.list) then
            return p.list
        end
    end
end

-- Which phase a click on a build shows: the one the character uses, the leveling list for its level, else the
-- phase picked last (Pre-Raid until Raid is clicked).
function TL:BuildPhase(build)
    local used = self:BuildUsed(build)
    if used then
        return used
    end
    local leveling = build.set and build.set.leveling
    for _, p in ipairs(build.phases) do
        if leveling then
            for _, seed in ipairs(self.Seeds) do
                if seed.id == p.seedId and self:SeedLevelReady(seed) then
                    return p.list
                end
            end
        elseif p.label and p.label == self.db.window.phase then
            return p.list
        end
    end
    return build.phases[1].list
end

-- Shows a build. A character that uses no list yet uses the first one of its class that it picks.
function TL:ShowBuild(build)
    local list = self:BuildPhase(build)
    if (not list.class or list.class == self.playerClass) and #self:ListsForChar() == 0 then
        list.chars[self.charKey] = true
    end
    self:SetActiveList(list.id)
    return list
end

-- The build a click on a class icon shows: one the character uses, for its own class the one of its talent
-- tree, else the first.
function TL:DefaultBuild(class)
    local builds = self:Builds(class)
    local tree = class == self.playerClass and self.Spec and self.Spec.Current()
    local best, bestScore
    for _, b in ipairs(builds) do
        local used = self:BuildUsed(b)
        local spec = (used and used.spec) or (b.set and b.set.main and b.set.spec)
        local score = (used and 2 or 0) + (tree and spec and self.Spec.TreeOf(spec) == tree and 1 or 0)
        if not best or score > bestScore then
            best, bestScore = b, score
        end
    end
    return best
end

-- Only one phase of a build counts for a character, from one source (0.24.0): takes the others off it
function TL:OnlyPhase(list, key)
    local mine = self:SetOf(list)
    for _, set in ipairs(mine and mine.source and self.PHASE_SETS or {}) do
        local pair = mine.pair or set.pair
        for _, k in ipairs(set.source and set.source ~= mine.source and pair or {}) do
            if k == (mine.pair and set.key or mine.key) then
                for _, p in ipairs(self:SetPhases(set)) do
                    p.list.chars[key or self.charKey] = nil
                end
            end
        end
    end
    for _, p in ipairs(self:PhaseLists(list) or {}) do
        if p.list ~= list then
            p.list.chars[key or self.charKey] = nil
        end
    end
end

-- The phase buttons: shows that phase, and when the character uses the build, it uses this phase from now on.
function TL:SetPhase(list)
    local set, phases = self:SetOf(list)
    for _, p in ipairs(phases or {}) do
        if self:UsesList(p.list) then
            list.chars[self.charKey] = true
        end
        if p.list == list and not set.leveling then
            self.db.window.phase = p.label
        end
    end
    if self:UsesList(list) then
        self:OnlyPhase(list)
    end
    self:SetActiveList(list.id)
end

-- Does this list count for the character (tooltips, NEED banner, dungeon pop-up)?
function TL:UsesList(list, key)
    return list and list.chars and list.chars[key or self.charKey] and true or false
end

function TL:SetListUsed(list, on, key)
    if not list then
        return
    end
    list.chars = list.chars or {}
    list.chars[key or self.charKey] = on and true or nil
    if on then
        self:OnlyPhase(list, key)
    end
    self:Changed()
end

-- Lists that count for this character, the shown one first.
function TL:ListsForChar(key)
    key = key or self.charKey
    local out, active = {}, self.db.active[key]
    local shown = active and self.db.lists[active]
    if shown and shown.chars[key] then
        out[1] = shown
    end
    for _, l in ipairs(self:SortedLists()) do
        if l ~= shown and l.chars[key] then
            out[#out + 1] = l
        end
    end
    return out
end

-- Picks a list to show for a character that has none: one it uses, else an unused one of its class,
-- which then also counts for it (a new character starts with a working list).
function TL:EnsureActive()
    if self.db.active[self.charKey] and self.db.lists[self.db.active[self.charKey]] then
        return
    end
    self.db.active[self.charKey] = nil
    for _, l in ipairs(self:SortedLists()) do
        if l.chars[self.charKey] then
            self.db.active[self.charKey] = l.id
            return
        end
    end
    -- not a list that waits for the talent tree (0.9.8): without this a new Shaman got the Shaman list
    -- that sorts first (Elemental), whatever the spec
    local waits = self:SpecSeedIds()
    for _, l in ipairs(self:SortedLists()) do
        if l.class == self.playerClass and next(l.chars) == nil and not (l.seedId and waits[l.seedId]) then
            l.chars[self.charKey] = true
            self:SetActiveList(l.id)
            return
        end
    end
end

-- The one class a list name names, as a whole word ("Feral Bear Druid" -> DRUID); nil for none or several.
function TL.ClassFromName(name)
    local words = " " .. tostring(name or ""):lower():gsub("[^%a]", " ") .. " "
    local found
    for class, label in pairs(CLASS_NAMES) do
        if words:find(" " .. label:lower() .. " ", 1, true) then
            if found then
                return nil
            end
            found = class
        end
    end
    return found
end

-- 0.9.2, once: the New dialog used to preset the player's class, so a "Feral Bear Druid" list made on
-- a Paladin was a Paladin list (and pink). Own lists whose name names one other class get that class.
function TL:FixClassFromName()
    if self.db.classFromName then
        return
    end
    self.db.classFromName = true
    for _, l in ipairs(self:SortedLists()) do
        local c = not l.seedId and l.class and TL.ClassFromName(l.name)
        if c and c ~= l.class then
            local was = l.class
            l.class = c
            -- a tree of the old class means nothing for the new one
            if l.spec and l.spec ~= "off" and l.spec ~= "any" and TL.Spec then
                local ok = false
                for _, k in ipairs(TL.Spec.Options(c)) do
                    ok = ok or k == l.spec
                end
                if not ok then
                    l.spec = nil
                end
            end
            TL.Print("\"" .. self:ListName(l) .. "\" is a " .. TL.ClassText(c) .. " list now (its name says so; it was saved as a " ..
                TL.ClassText(was) .. " list). Edit changes it back.")
        end
    end
end

-- Up to 0.9.0 just opening a list in the window tied it to the character. Once per character: lists
-- of another class are taken off it, and the window goes back to a list it really uses.
function TL:FixShownLists()
    self.db.usedFixed = self.db.usedFixed or {}
    if self.db.usedFixed[self.charKey] then
        return
    end
    self.db.usedFixed[self.charKey] = true
    local removed = {}
    for _, l in ipairs(self:SortedLists()) do
        if l.chars[self.charKey] and l.class and self.playerClass and l.class ~= self.playerClass then
            l.chars[self.charKey] = nil
            removed[#removed + 1] = "\"" .. self:ListName(l) .. "\""
        end
    end
    local shown = self:GetActiveList()
    if shown and not shown.chars[self.charKey] then
        local pick
        -- the list a ready-made list switched this character to, else a main spec list, else any used one
        for _, seed in ipairs(self.Seeds or {}) do
            local done = seed.id and seed.activate and self.db.seedsDone and self.db.seedsDone[seed.id]
            local l = done and done.chars and done.chars[self.charKey] and self:GetList(done.list)
            if not pick and l and l.chars[self.charKey] then
                pick = l
            end
        end
        for _, l in ipairs(self:SortedLists()) do
            if not pick and l.chars[self.charKey] and not (self.IsOffspec and self:IsOffspec(l)) then
                pick = l
            end
        end
        for _, l in ipairs(self:SortedLists()) do
            if not pick and l.chars[self.charKey] then
                pick = l
            end
        end
        if pick then
            self.db.active[self.charKey] = pick.id
        end
    end
    if #removed > 0 then
        TL.Print("opening a list no longer makes it count for a character. Taken off " ..
            self:CharLabel(self.charKey) .. " (other class): " .. table.concat(removed, ", ") ..
            ". Open a list and tick \"Use for\" to use it.")
    end
end

-- Seeds with activate = "spec" (0.9.8, the three Shaman lists: one per talent tree) wait until the talents
-- are readable (about 2 s after login, Spec.Recheck runs ApplySeeds again); then only the list of the
-- character's tree becomes its active list, the others wait in the window.
-- 0.19.0: assign = "spec" (the Resto Druid raid list) waits the same way, so the list counts only for a
-- character in its tree and not for every character of the class.
function TL:SpecSeedReady(seed)
    if seed.activate ~= "spec" and seed.assign ~= "spec" then
        return true
    end
    local cur = self.Spec and self.Spec.Current()
    return cur ~= nil and self.Spec.TreeOf(seed.spec) == cur
end

-- The character's level: the one PLAYER_LEVEL_UP passed (UnitLevel can still say the old one then), else
-- UnitLevel; nil when unknown.
function TL:PlayerLevel()
    if self.levelNow then
        return self.levelNow
    end
    local ok, l = pcall(UnitLevel, "player")
    l = ok and tonumber(Plain(l)) or nil
    return l and l > 0 and l or nil
end

-- Leveling lists (0.12.0) carry minLevel / maxLevel: they become a character's active list only inside that
-- range ("Arcane Leveling 12-40" up to 26, "Arcane Leveling 27-45" from 27). Unknown level = not ready.
function TL:SeedLevelReady(seed)
    if not (seed.minLevel or seed.maxLevel) then
        return true
    end
    local l = self:PlayerLevel()
    return l ~= nil and (not seed.minLevel or l >= seed.minLevel) and (not seed.maxLevel or l <= seed.maxLevel)
end

-- seed ids of the lists EnsureActive must not hand out on its own (see SpecSeedReady; since 0.12.0 also
-- leveling lists outside the character's level range)
function TL:SpecSeedIds()
    local ids = {}
    for _, seed in ipairs(self.Seeds or {}) do
        if seed.id and (seed.manual or seed.activate == "spec" or seed.assign == "spec" or not self:SeedLevelReady(seed)) then
            ids[seed.id] = true
        end
    end
    return ids
end

-- seed.replaces: the seed id of the list this one takes over from (0.12.0), or since 0.16.0 a list of
-- them (a Frost leveling list follows the Frost list before it or an Arcane leveling list)
function TL.SeedReplaces(seed, seedId)
    local r = seed and seed.replaces
    if not r or not seedId then
        return false
    end
    if type(r) == "table" then
        for _, id in ipairs(r) do
            if id == seedId then
                return true
            end
        end
        return false
    end
    return r == seedId
end

-- Seeds that left the addon -> the seed that takes their place, false = none. Each old list is deleted once; who
-- used or showed it uses or shows the new one.
-- 0.22.0: only MythicSim's lists are left (0.24.0: and Wowhead's new ones, other ids), next to TierList's own leveling lists and your own.
TL.RETIRED_SEEDS = {
    ["tierlist-arcane-mage-leveling"] = false, ["tierlist-arcane-mage-leveling-27"] = false,
    ["tierlist-frost-mage-leveling-1"] = false, ["tierlist-frost-mage-leveling-21"] = false,
    ["tierlist-frost-mage-leveling-41"] = false, ["tierlist-mage-arcane-fire-60"] = false,
    ["tierlist-mage-arcane-fire-preraid"] = "mythicsim-arcane-mage-preraid",
    ["tierlist-mage-arcane-fire-raid"] = "mythicsim-arcane-mage-raid",
    ["grayston-2h-shockadin-p1"] = "mythicsim-shockadin-paladin-preraid",
    ["alacor-shockadin-preraid-2h"] = "mythicsim-shockadin-paladin-preraid",
    ["jurdi-prot-preraid"] = "mythicsim-protection-paladin-preraid",
    ["mobalytics-paladin-aoe-farm"] = "mythicsim-protection-paladin-preraid",
    ["wowhead-holy-paladin-preraid"] = "mythicsim-holy-paladin-preraid",
    ["wowhead-disc-preraid"] = "mythicsim-discipline-priest-preraid",
    ["conquestcapped-balance-preraid"] = "mythicsim-balance-druid-preraid",
    ["conquestcapped-feral-tank-preraid"] = "mythicsim-feral-bear-druid-preraid",
    ["conquestcapped-feral-preraid"] = "mythicsim-feral-druid-preraid",
    ["conquestcapped-resto-druid-preraid"] = "mythicsim-restoration-druid-preraid",
    ["conquestcapped-resto-druid-raid"] = "mythicsim-restoration-druid-preraid", -- MythicSim has no raid list for healers
    ["conquestcapped-enhancement-preraid"] = "mythicsim-enhancement-shaman-preraid",
    ["conquestcapped-elemental-preraid"] = "mythicsim-elemental-shaman-preraid",
    ["conquestcapped-resto-shaman-preraid"] = "mythicsim-restoration-shaman-preraid",
}
-- the 0.1.0 list has no seed id, only this note
local WOWSIMS_NOTE = "wowsims/forever holy_shock.gear.siml, 2026-11-25"

-- Deletes the lists of seeds that are gone. Runs after the new lists were made. A list that was changed by hand
-- is put aside (db.oldLists): /tl restore brings it back as a list of your own.
function TL:RetireSeeds()
    local db = self.db
    db.retired = db.retired or {}
    local gone, kept = {}, 0
    local function retire(list, target)
        db.lists[list.id] = nil
        for key in pairs(list.chars or {}) do
            if target then
                target.chars[key] = true
            end
        end
        for key, lid in pairs(db.active) do
            if lid == list.id then
                db.active[key] = target and target.id or nil
            end
        end
        if (list.modified or 0) - (list.created or 0) > 60 then
            db.oldLists = db.oldLists or {}
            table.insert(db.oldLists, list)
            kept = kept + 1
        end
        gone[#gone + 1] = tostring(list.name)
    end
    local function made(seedId)
        local done = seedId and db.seedsDone and db.seedsDone[seedId]
        return done and db.lists[done.list]
    end
    for rid, to in pairs(self.RETIRED_SEEDS) do
        if not db.retired[rid] then
            db.retired[rid] = true
            local list = made(rid)
            if list and list.seedId == rid then
                retire(list, made(to))
            end
        end
    end
    if not db.retired.wowsims and self.RETIRED_SEEDS["grayston-2h-shockadin-p1"] then
        db.retired.wowsims = true
        for _, l in ipairs(self:SortedLists()) do
            if not l.seedId and l.note == WOWSIMS_NOTE then
                retire(l, made("mythicsim-shockadin-paladin-preraid"))
            end
        end
    end
    if #gone > 0 then
        table.sort(gone)
        TL.Print("removed these old lists: " .. table.concat(gone, ", ") .. ". The ready-made lists now come " ..
            "from MythicSim; characters that used an old one use MythicSim's list of that spec." ..
            (kept > 0 and (" " .. kept .. " of them had changes of yours: /tl restore brings those back.") or ""))
    end
    return #gone
end

-- /tl restore: the put aside lists come back as lists of your own, used by nobody
function TL:RestoreOldLists()
    local names = {}
    for _, l in ipairs(self.db.oldLists or {}) do
        local id = self.db.nextId
        self.db.nextId = id + 1
        l.id, l.seedId, l.chars = id, nil, {}
        self.db.lists[id] = l
        names[#names + 1] = "\"" .. self:ListName(l) .. "\""
    end
    self.db.oldLists = nil
    TL.Print(#names > 0 and ("back as lists of your own: " .. table.concat(names, ", ") .. ".") or "no old lists to bring back.")
    self:Changed()
    return #names
end

-- 0.22.0, once: MythicSim's lists got shorter names, one phase of a build counts per character (0.21.0 let the
-- raid list count next to the pre-raid list), and nothing is marked as a GearQuest pick any more.
function TL:MergePhases()
    local db = self.db
    if db.phasesMerged then
        return
    end
    db.phasesMerged = true
    db.settings.fill = nil
    for _, l in pairs(db.lists) do
        l.fill, l.seedFilled = nil, nil
        for _, e in pairs(l.items) do
            e.src, e.score = nil, nil
        end
        if TL.IsMythic(l) then
            l.name = l.name:gsub(" %(MythicSim ([%a%-]+)%)$", " (%1)")
            local done = db.seedsDone[l.seedId]
            if done then
                done.chars = nil -- a leveling character at 58+ can still get its MythicSim list
            end
        end
    end
    for key in pairs(db.chars) do
        for _, set in ipairs(self.PHASE_SETS) do
            local keep
            for _, p in ipairs(self:SetPhases(set)) do
                if self:UsesList(p.list, key) and (not keep or db.active[key] == p.list.id) then
                    keep = p.list
                end
            end
            if keep then
                self:OnlyPhase(keep, key)
            end
        end
    end
end

function TL:ApplySeeds()
    if not self.Seeds then
        return
    end
    local function create(seed)
        local list = self:CreateList(seed.name, seed.class, seed.build)
        list.note = seed.source
        list.seedId = seed.id
        list.spec = seed.spec
        list.specSeeded = true
        for _, tier in ipairs(self.TIERS) do
            for _, id in ipairs(seed.tiers[tier] or {}) do
                -- 0.20.0: seed.slots = the hand a one-hander is listed for; seed.faction = gear only one faction
                -- can buy, left out for the other one
                local f = seed.faction and seed.faction[id]
                if not f or not self.playerFaction or f == self.playerFaction then
                    self:AddItem(list, id, tier, seed.slots and seed.slots[id])
                end
                local e = list.items[id]
                if e and seed.notes and seed.notes[id] then
                    e.note = seed.notes[id]
                end
            end
        end
        return list
    end
    -- created once each
    self.db.seedsDone = self.db.seedsDone or {}
    local quiet = 0
    for _, seed in ipairs(self.Seeds) do
        if seed.id and not self.db.seedsDone[seed.id] then
            self.db.seedsDone[seed.id] = { list = create(seed).id, v = seed.version }
            if seed.quiet then
                quiet = quiet + 1
            else
                TL.Print("new list \"" .. TL.ClassText(seed.class, seed.name) .. "\" (" .. TL.ShortBuild(seed.build) .. ").")
            end
        end
    end
    self:RetireSeeds()
    self:MergePhases()
    for _, seed in ipairs(self.Seeds) do
        -- once per character of the seed's class: make it the active list if that character still
        -- uses an older seed list (or none); switching back later is respected
        local done = seed.id and self.db.seedsDone[seed.id]
        local list = done and self:GetList(done.list)
        if list and (seed.activate or seed.assign) and seed.class == self.playerClass and self:SpecSeedReady(seed)
            and self:SeedLevelReady(seed) then
            done.chars = done.chars or {}
            if not done.chars[self.charKey] then
                done.chars[self.charKey] = true
                local cur = self:GetActiveList()
                if seed.assign and not seed.activate then
                    -- counts for this character (tooltips, alerts, dungeon pop-up), the active list stays
                    list.chars[self.charKey] = true
                    -- 0.17.0: a counting leveling list (the Priest heal set lists) takes over from the one
                    -- before it, so only the current level band counts
                    local reps = type(seed.replaces) == "table" and seed.replaces or { seed.replaces }
                    for _, rid in ipairs(reps) do
                        local rd = rid and self.db.seedsDone[rid]
                        local rl = rd and self:GetList(rd.list)
                        if rl and rl ~= list and rl.chars[self.charKey] and self.db.active[self.charKey] ~= rl.id then
                            rl.chars[self.charKey] = nil
                        end
                    end
                    TL.Print("\"" .. TL:ListName(list) .. "\" now counts for this character too (" ..
                        TL.Spec.Label(list.spec) .. "; Edit removes it).")
                elseif not cur then
                    list.chars[self.charKey] = true
                    self.db.active[self.charKey] = list.id
                    TL.Print("active list is now \"" .. TL:ListName(list) .. "\".")
                elseif TL.SeedReplaces(seed, cur.seedId) then
                    -- 0.12.0: the next leveling list takes over from the one it follows (shown list only;
                    -- a list the player picked by hand stays). The old one no longer counts for the character.
                    cur.chars[self.charKey] = nil
                    list.chars[self.charKey] = true
                    self.db.active[self.charKey] = list.id
                    TL.Print("active list is now \"" .. TL:ListName(list) .. "\" (level " .. tostring(self:PlayerLevel()) ..
                        "); \"" .. TL:ListName(cur) .. "\" no longer counts for this character - open it and tick \"Use for\" to use it again.")
                end
            end
        end
    end
    if quiet > 0 then
        TL.Print(quiet .. " new ready-made lists for every class and build: /tl, then click a class and a build. The buttons " ..
            "\"MythicSim\" and \"Wowhead\" switch between the two sources.")
    end
    -- Items added to a seed later (seed.version, seed.added[version] = { ids }) go into the list made
    -- from an older version once; items the player removed before are not touched.
    for _, seed in ipairs(self.Seeds) do
        local done = seed.id and self.db.seedsDone[seed.id]
        local list = done and seed.version and self:GetList(done.list)
        if list and (done.v or 1) < seed.version then
            local n = 0
            for v = (done.v or 1) + 1, seed.version do
                for _, id in ipairs(seed.added and seed.added[v] or {}) do
                    if not list.items[id] then
                        local tier = "C"
                        for _, t in ipairs(self.TIERS) do
                            for _, sid in ipairs(seed.tiers[t] or {}) do
                                if sid == id then
                                    tier = t
                                end
                            end
                        end
                        self:AddItem(list, id, tier)
                        if list.items[id] and seed.notes and seed.notes[id] then
                            list.items[id].note = seed.notes[id]
                        end
                        n = n + 1
                    end
                end
            end
            done.v = seed.version
            if n > 0 then
                TL.Print(string.format("added %d items to \"%s\" (update of the list).", n, TL:ListName(list)))
            end
        end
    end
    -- Seed lists get their seed's spec once (0.7.0, also lists made by older versions); a spec the
    -- player picked with Edit stays.
    for _, seed in ipairs(self.Seeds) do
        if seed.spec then
            local done = seed.id and self.db.seedsDone[seed.id]
            for _, list in pairs(self.db.lists) do
                if not list.specSeeded and done and list.id == done.list then
                    list.specSeeded = true
                    if list.spec == nil then
                        list.spec = seed.spec
                    end
                end
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Items in a list
-- ---------------------------------------------------------------------------
local function NextOrder(self, list, slotKey, tier)
    local max = 0
    for id, e in pairs(list.items) do
        if e.tier == tier and self:SlotKeyFor(id, e) == slotKey and (e.order or 0) > max then
            max = e.order or 0
        end
    end
    return max + 1
end

-- Adds an item (or changes its tier). Returns "added", "changed" or "same".
function TL:AddItem(list, id, tier, slotOverride)
    tier = TL.TIER_RANK[tier or ""] and tier or "S"
    local e, listed = self:Entry(list, id)
    if e then
        id = listed -- a variant of this item is already listed: change that one
    end
    if e and e.tier == tier and (not slotOverride or e.slot == slotOverride) then
        return "same"
    end
    if e then
        e.slot = slotOverride or e.slot
        local slotKey = self:SlotKeyFor(id, e)
        e.tier = tier
        e.order = NextOrder(self, list, slotKey, tier)
        list.modified = time()
        return "changed"
    end
    e = { tier = tier, added = time() }
    if slotOverride and TL.SLOT_BY_KEY[slotOverride] then
        e.slot = slotOverride
    end
    e.order = NextOrder(self, list, self:SlotKeyFor(id, e), tier)
    list.items[id] = e
    list.modified = time()
    return "added"
end

function TL:RemoveItem(list, id)
    local e = list.items[id]
    if not e then
        return
    end
    self.undo = { listId = list.id, id = id, entry = e }
    list.items[id] = nil
    list.modified = time()
end

function TL:Undo()
    local u = self.undo
    local list = u and self:GetList(u.listId)
    if not list then
        TL.Print("nothing to undo.")
        return
    end
    list.items[u.id] = u.entry
    TL.Print("restored " .. self:ColoredName(u.id) .. " to " .. TL:ListName(list) .. ".")
    self.undo = nil
    self:Changed()
end

-- "shock" -> "shockadin"; exact name first, then prefix.
function TL:MatchSpec(specs, word)
    if not word or word == "" then
        return nil
    end
    word = word:lower()
    for _, s in ipairs(specs) do
        if s == word then
            return s
        end
    end
    for _, s in ipairs(specs) do
        if s:sub(1, #word) == word then
            return s
        end
    end
end

function TL:SetItemSlot(list, id, slotKey)
    local e = list.items[id]
    if not e then
        return
    end
    e.slot = (slotKey ~= self:DefaultSlotKey(id)) and slotKey or nil
    e.order = NextOrder(self, list, self:SlotKeyFor(id, e), e.tier)
    list.modified = time()
end

-- Items of one slot, best first.
function TL:SlotItems(list, slotKey)
    local out = {}
    for id, e in pairs(list.items) do
        if self:SlotKeyFor(id, e) == slotKey then
            out[#out + 1] = { id = id, e = e }
        end
    end
    table.sort(out, function(a, b)
        local ra, rb = TL.TIER_RANK[a.e.tier] or 9, TL.TIER_RANK[b.e.tier] or 9
        if ra ~= rb then
            return ra < rb
        end
        if (a.e.order or 0) ~= (b.e.order or 0) then
            return (a.e.order or 0) < (b.e.order or 0)
        end
        return a.id < b.id
    end)
    return out
end

-- Position of an item inside its slot (1 = best), and the slot key.
function TL:PlaceInSlot(list, id)
    local e, listed = self:Entry(list, id)
    if not e then
        return nil
    end
    id = listed
    local slotKey = self:SlotKeyFor(id, e)
    for i, row in ipairs(self:SlotItems(list, slotKey)) do
        if row.id == id then
            return i, slotKey
        end
    end
end

-- Moves an item one step up (-1) or down (+1) inside its slot. Crossing a tier border changes its tier.
function TL:MoveItem(list, id, delta)
    local e = list.items[id]
    if not e then
        return
    end
    local rows = self:SlotItems(list, self:SlotKeyFor(id, e))
    local pos
    for i, r in ipairs(rows) do
        if r.id == id then
            pos = i
        end
    end
    local other = pos and rows[pos + delta]
    if not other then
        return
    end
    if other.e.tier ~= e.tier then
        e.tier = other.e.tier
    end
    -- renumber the tier so the swap is exact
    table.remove(rows, pos)
    table.insert(rows, pos + delta, { id = id, e = e })
    local counter = {}
    for _, r in ipairs(rows) do
        counter[r.e.tier] = (counter[r.e.tier] or 0) + 1
        r.e.order = counter[r.e.tier]
    end
    list.modified = time()
end

function TL:CountItems(list)
    local n = 0
    for _ in pairs(list.items) do
        n = n + 1
    end
    return n
end

-- ---------------------------------------------------------------------------
-- What the character has
-- ---------------------------------------------------------------------------
function TL:RefreshEquipped()
    local eq = {}
    for slot = 1, 19 do
        local id = Plain(GetInventoryItemID("player", slot))
        if id then
            eq[slot] = id
        end
    end
    self.equipped = eq
end

function TL:IsEquipped(id)
    local v = self:Variants(id)
    for _, eid in pairs(self.equipped or {}) do
        if eid == id then
            return true
        end
        if v then
            for _, vid in ipairs(v) do
                if eid == vid then
                    return true
                end
            end
        end
    end
    return false
end

-- Bags and bank (0.11.0). Bags are read live (kept for a moment, read again after a bag change); the
-- bank only while it is open, saved per character so it is known everywhere afterwards. The game's
-- own item count (bags + bank) covers a bank that was not opened since 0.11.0.
local function ItemCount(id, bank)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not fn then
        return 0
    end
    local ok, n = pcall(fn, id, bank)
    return ok and tonumber(Plain(n)) or 0
end

local function ContainerSlots(bag)
    local fn = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    if not fn then
        return 0
    end
    local ok, n = pcall(fn, bag)
    return ok and tonumber(Plain(n)) or 0
end

local function ContainerItem(bag, slot)
    local fn = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not fn then
        return nil
    end
    local ok, id = pcall(fn, bag, slot)
    return ok and tonumber(Plain(id)) or nil
end

-- { [itemId] = count } over these containers, plus the number of slots seen
local function ScanContainers(bags)
    local items, slots = {}, 0
    for _, bag in ipairs(bags) do
        local n = ContainerSlots(bag)
        slots = slots + n
        for slot = 1, n do
            local id = ContainerItem(bag, slot)
            if id then
                items[id] = (items[id] or 0) + 1
            end
        end
    end
    return items, slots
end

local function BagIds()
    local out = {}
    for b = 0, NUM_BAG_SLOTS or 4 do
        out[#out + 1] = b
    end
    return out
end

local function BankIds()
    local out = { BANK_CONTAINER or -1 }
    local first = (NUM_BAG_SLOTS or 4) + 1
    for b = first, first + (NUM_BANKBAGSLOTS or 6) - 1 do
        out[#out + 1] = b
    end
    return out
end

function TL:BagItems()
    local now = GetTime()
    if not self.bagItems or not self.bagTime or now - self.bagTime > 2 then
        self.bagItems = ScanContainers(BagIds())
        self.bagTime = now
    end
    return self.bagItems
end

-- Saves what lies in the bank; only while the bank window is open, and never an empty read.
function TL:ScanBank()
    if not (self.bankOpen and self.db and self.charKey) then
        return false
    end
    local items, slots = ScanContainers(BankIds())
    if slots == 0 then
        return false
    end
    self.db.bank = self.db.bank or {}
    self.db.bank[self.charKey] = { items = items, seen = time() }
    return true
end

function TL:BankItems()
    local b = self.db and self.db.bank and self.charKey and self.db.bank[self.charKey]
    return b and b.items
end

local function CountIn(map, ids)
    local n = 0
    if map then
        for _, id in ipairs(ids) do
            n = n + (map[id] or 0)
        end
    end
    return n
end

-- Where this character has the item (faction copies count): { equipped = bool, bags = n, bank = n },
-- nil when it has none.
function TL:Owned(id)
    if not id then
        return nil
    end
    local ids = { id }
    for _, vid in ipairs(self:Variants(id) or {}) do
        ids[#ids + 1] = vid
    end
    local eq = self:IsEquipped(id)
    local bags = CountIn(self:BagItems(), ids)
    local bank = CountIn(self:BankItems(), ids)
    if bank == 0 then
        local live = 0
        for _, vid in ipairs(ids) do
            live = live + math.max(0, ItemCount(vid, true) - ItemCount(vid, false))
        end
        bank = live
    end
    if eq or bags > 0 or bank > 0 then
        return { equipped = eq, bags = bags, bank = bank }
    end
end

-- "equipped", "in your bags", "in your bank", "in your bags + bank" (short: without "in your")
function TL.OwnedWhere(o, short)
    if not o then
        return nil
    end
    if o.equipped then
        return "equipped"
    end
    local where = (o.bags > 0 and o.bank > 0) and "bags + bank" or (o.bags > 0 and "bags") or "bank"
    return short and where or ("in your " .. where)
end

-- "equipped", "owned" (bags or bank) or nil
function TL:ItemState(id)
    local o = self:Owned(id)
    if not o then
        return nil
    end
    return o.equipped and "equipped" or "owned"
end

-- Rank of an item in a list as a sortable number (lower = better), unranked = 99.
function TL:RankValue(list, id)
    local e = self:Entry(list, id)
    if not e then
        return TL.UNRANKED
    end
    return (TL.TIER_RANK[e.tier] or 9) + (e.order or 0) / 1000
end

-- What is worn in the slot this item would go into: the weakest piece for two-slot groups.
-- Returns rankValue, equippedItemId
function TL:WornInSlot(list, slotKey)
    local slot = TL.SLOT_BY_KEY[slotKey]
    if not slot or #slot.inv == 0 then
        return nil
    end
    local worstRank, worstId = -1, nil
    for _, inv in ipairs(slot.inv) do
        local eid = self.equipped and self.equipped[inv]
        local r = eid and self:RankValue(list, eid) or TL.UNRANKED + 1
        if r > worstRank then
            worstRank, worstId = r, eid
        end
    end
    return worstRank, worstId
end

-- Better items the character already has: worn, in the bags or in the bank (0.25.0).
-- A main-hand item is only compared with others of the same kind (two-hand or one-hand), and a one-hander
-- of a class that can dual wield needs two better ones, like rings and trinkets.
local DUAL_WIELD = { ROGUE = true, WARRIOR = true, HUNTER = true, SHAMAN = true }

local function IsTwoHand(id)
    return TL:EquipLoc(id) == "INVTYPE_2HWEAPON"
end

-- The raid list of a pre-raid list's build: it ranks raid pieces the pre-raid list does not know.
local function RaidList(self, list)
    local phases = self:PhaseLists(list)
    if phases and phases[1].list == list and phases[2].label == "Raid" then
        return phases[2].list
    end
end

-- What the character has of a list: { [slotKey] = { { id, rank }, ... } }, best first. Raid pieces that only
-- the raid list knows come first (rank below 0). Pass a slotKey to read one slot only.
function TL:OwnedIndex(list, slotKey)
    local index = {}
    if not list or (list.class and list.class ~= self.playerClass) then
        return index
    end
    local level = self:PlayerLevel() or 60
    local function collect(from, offset)
        for id, e in pairs(from.items) do
            local key = self:SlotKeyFor(id, e)
            if (not slotKey or key == slotKey) and (from == list or not self:Entry(list, id)) then
                local o = self:Owned(id)
                local d = o and self.ItemDB and self.ItemDB[id]
                -- something in the bags that needs a higher level is no help yet
                if o and (o.equipped or not d or (d[3] or 1) <= level) then
                    index[key] = index[key] or {}
                    table.insert(index[key], { id = id, rank = self:RankValue(from, id) + offset })
                end
            end
        end
    end
    collect(list, 0)
    local raid = RaidList(self, list)
    if raid then
        collect(raid, -TL.UNRANKED)
    end
    for _, rows in pairs(index) do
        table.sort(rows, function(a, b)
            if a.rank ~= b.rank then
                return a.rank < b.rank
            end
            return a.id < b.id
        end)
    end
    return index
end

-- The better item that makes this one useless, nil when it is still worth having. Rings and trinkets need two
-- better ones; then it is the weaker of the two. `index` = TL:OwnedIndex(list), when asking for many items.
function TL:BetterOwned(list, id, index)
    local e, listed = self:Entry(list, id)
    if not e then
        return nil
    end
    local slotKey = self:SlotKeyFor(listed, e)
    local slot = TL.SLOT_BY_KEY[slotKey]
    if not slot or #slot.inv == 0 then
        return nil
    end
    index = index or self:OwnedIndex(list, slotKey)
    local want = #slot.inv
    local main = slotKey == "MAINHAND"
    if main and self:EquipLoc(listed) == "INVTYPE_WEAPON" and DUAL_WIELD[self.playerClass or ""] then
        want = 2
    end
    local rank = self:RankValue(list, listed)
    local n = 0
    for _, o in ipairs(index[slotKey] or {}) do
        if o.rank >= rank then
            break
        end
        if not main or IsTwoHand(o.id) == IsTwoHand(listed) then
            n = n + 1
            if n >= want then
                return o.id
            end
        end
    end
end

-- Is this item an upgrade over what is worn, judged by the list? Returns isUpgrade, wornId, wornRank.
-- 0.25.0: a better one in the bags or bank, or a raid piece from the build's raid list, also means "no";
-- wornId is that item then.
function TL:UpgradeInfo(list, id)
    local e = self:Entry(list, id)
    if not e then
        return nil
    end
    local slotKey = self:SlotKeyFor(id, e)
    local wornRank, wornId = self:WornInSlot(list, slotKey)
    if not wornRank then
        return nil
    end
    if self:IsEquipped(id) then
        return false, id, self:RankValue(list, id)
    end
    local up = self:RankValue(list, id) < wornRank
    local better = up and self:BetterOwned(list, id)
    if better then
        return false, better, self:RankValue(list, better)
    end
    return up, wornId, wornRank
end

-- ---------------------------------------------------------------------------
-- Name lookups (search and import)
-- ---------------------------------------------------------------------------
function TL:NameIndex()
    if self.nameIndex then
        return self.nameIndex
    end
    local idx, byName = {}, {}
    for id, d in pairs(self.ItemDB or {}) do
        local lower = d[1]:lower()
        idx[#idx + 1] = { id = id, lower = lower }
        local list = byName[lower]
        if not list then
            list = {}
            byName[lower] = list
        end
        list[#list + 1] = id
    end
    -- for duplicate names prefer the highest item level, then the newer (Forever) id
    for _, ids in pairs(byName) do
        table.sort(ids, function(a, b)
            local la, lb = self.ItemDB[a][4] or 0, self.ItemDB[b][4] or 0
            if la ~= lb then
                return la > lb
            end
            return a > b
        end)
    end
    self.nameIndex, self.byName = idx, byName
    return idx
end

function TL:IdsByName(name)
    self:NameIndex()
    return self.byName[TL.Trim(name):lower()]
end

function TL.Slugify(name)
    local s = name:lower():gsub("'", ""):gsub("[^%w]+", "_"):gsub("_+", "_"):gsub("^_", ""):gsub("_$", "")
    return s
end

-- wowsims gear names: snake_case item names, duplicates carry _ilvlNN or _tagN.
function TL:IdBySlug(slug)
    if not self.bySlug then
        local t = {}
        for id, d in pairs(self.ItemDB or {}) do
            local s = TL.Slugify(d[1])
            t[s] = t[s] or {}
            table.insert(t[s], id)
        end
        for _, ids in pairs(t) do
            table.sort(ids, function(a, b)
                local la, lb = self.ItemDB[a][4] or 0, self.ItemDB[b][4] or 0
                if la ~= lb then
                    return la > lb
                end
                return a > b
            end)
        end
        self.bySlug = t
    end
    local ilvl = tonumber(slug:match("_ilvl(%d+)$"))
    local base = slug:gsub("_ilvl%d+$", ""):gsub("_tag%d+$", "")
    local ids = self.bySlug[base]
    if not ids then
        return nil
    end
    if ilvl then
        for _, id in ipairs(ids) do
            if self.ItemDB[id][4] == ilvl then
                return id
            end
        end
    end
    return ids[1]
end

-- Same name + same item level = the same item for us (faction copies such as
-- Soulforge Spaulders 22093 and 226969). Returns the other ids or nil.
local variantCache = {}
function TL:Variants(id)
    local c = variantCache[id]
    if c ~= nil then
        return c or nil
    end
    local d = self.ItemDB and self.ItemDB[id]
    local out = false
    if d then
        self:NameIndex()
        local ids = self.byName[d[1]:lower()]
        if ids and #ids > 1 then
            local t = {}
            for _, vid in ipairs(ids) do
                if vid ~= id and self.ItemDB[vid][4] == d[4] then
                    t[#t + 1] = vid
                end
            end
            if #t > 0 then
                out = t
            end
        end
    end
    variantCache[id] = out
    return out or nil
end

-- The list entry for an item or one of its variants. Returns entry, listedId.
function TL:Entry(list, id)
    if not list or not id then
        return nil
    end
    local e = list.items[id]
    if e then
        return e, id
    end
    local v = self:Variants(id)
    if v then
        for _, vid in ipairs(v) do
            if list.items[vid] then
                return list.items[vid], vid
            end
        end
    end
end

-- Search the whole item database. Returns up to `limit` ids.
function TL:SearchAll(query, limit)
    query = TL.Trim(query):lower()
    local out = {}
    if query == "" then
        return out
    end
    local asId = tonumber(query)
    if asId then
        out[1] = asId
    end
    local prefix, other = {}, {}
    for _, row in ipairs(self:NameIndex()) do
        if row.id ~= asId then
            local s = row.lower:find(query, 1, true)
            if s == 1 then
                prefix[#prefix + 1] = row.id
            elseif s then
                other[#other + 1] = row.id
            end
        end
    end
    local function byLevel(a, b)
        local la, lb = self.ItemDB[a][4] or 0, self.ItemDB[b][4] or 0
        if la ~= lb then
            return la > lb
        end
        return a < b
    end
    table.sort(prefix, byLevel)
    table.sort(other, byLevel)
    for _, id in ipairs(prefix) do
        if #out >= limit then
            break
        end
        out[#out + 1] = id
    end
    for _, id in ipairs(other) do
        if #out >= limit then
            break
        end
        out[#out + 1] = id
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Change notification (UI refresh)
-- ---------------------------------------------------------------------------
local refreshQueued = false
function TL:Changed()
    if refreshQueued then
        return
    end
    refreshQueued = true
    C_Timer.After(0.05, function()
        refreshQueued = false
        if TL.UI and TL.UI.Refresh then
            TL.Safe("ui", TL.UI.Refresh, TL.UI)
        end
        -- the pinned overview (0.14.0) shows list items too
        if TL.Alerts and TL.Alerts.Overview then
            TL.Alerts.Overview.Queue()
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Adding from text (slash command, add box)
-- ---------------------------------------------------------------------------
-- Turns "link / id / name" into item ids. Returns ids, or nil + message.
function TL:ResolveItems(text)
    text = TL.Trim(text)
    if text == "" then
        return nil, "type an item link, ID or name."
    end
    local ids = {}
    for id in text:gmatch("item:(%d+)") do
        ids[#ids + 1] = tonumber(id)
    end
    if #ids > 0 then
        return ids
    end
    for id in text:gmatch("[Ii]tem[=/](%d+)") do
        ids[#ids + 1] = tonumber(id)
    end
    if #ids > 0 then
        return ids
    end
    if text:match("^[%d%s,;]+$") then
        for id in text:gmatch("%d+") do
            ids[#ids + 1] = tonumber(id)
        end
        return ids
    end
    local byName = self:IdsByName(text)
    if byName then
        return { byName[1] }
    end
    return nil, "no item called \"" .. text .. "\" found. Try the search box with \"All items\"."
end

function TL:AddFromText(text, tier)
    local list = self:GetActiveList()
    if not list then
        TL.Print("no list yet. Open /tl and create one.")
        return false
    end
    local ids, err = self:ResolveItems(text)
    if not ids then
        TL.Print(err)
        return false
    end
    for _, id in ipairs(ids) do
        local res = self:AddItem(list, id, tier)
        if res == "added" then
            TL.Print("added " .. self:ColoredName(id) .. " as " .. TL.TierText(tier) .. " to " .. TL:ListName(list) .. ".")
        elseif res == "changed" then
            TL.Print(self:ColoredName(id) .. " is now " .. TL.TierText(tier) .. " in " .. TL:ListName(list) .. ".")
        else
            TL.Print(self:ColoredName(id) .. " is already " .. TL.TierText(tier) .. ".")
        end
    end
    self:Changed()
    return true
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------
local events = CreateFrame("Frame")
TL.events = events
local handlers = {}
TL.handlers = handlers

function TL:On(event, fn)
    handlers[event] = handlers[event] or {}
    table.insert(handlers[event], fn)
    pcall(events.RegisterEvent, events, event)
end

events:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then
        return
    end
    for _, fn in ipairs(list) do
        TL.Safe(event, fn, ...)
    end
end)

TL:On("ADDON_LOADED", function(name)
    if name ~= ADDON then
        return
    end
    TL:InitDB()
end)

TL:On("PLAYER_LOGIN", function()
    if not TL.db then
        TL:InitDB()
    end
    TL:RegisterChar()
    TL:ApplySeeds()
    TL:FixClassFromName()
    TL:FixShownLists()
    TL:EnsureActive()
    TL:RefreshEquipped()
    if TL.Tooltip and TL.Tooltip.Hook then
        TL.Safe("tooltip-hook", TL.Tooltip.Hook)
    end
    if TL.UI and TL.UI.HookLinks then
        TL.Safe("link-hook", TL.UI.HookLinks)
    end
end)

-- 0.12.0: a leveling list with minLevel takes over on the level-up itself, no /reload needed
TL:On("PLAYER_LEVEL_UP", function(level)
    TL.levelNow = tonumber(Plain(level))
    if TL.db and TL.charKey then
        TL:ApplySeeds()
        TL:EnsureActive()
        TL:Changed()
    end
end)

-- ---------------------------------------------------------------------------
-- Vendor costs: read from an open vendor window (gold, currencies, tokens, honor), kept account wide
-- ---------------------------------------------------------------------------
local function MerchantItem(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
        if ok and type(info) == "table" then
            return tonumber(Plain(info.price)), Plain(info.hasExtendedCost)
        end
    end
    if GetMerchantItemInfo then
        local ok, _, _, price, _, _, _, _, ext = pcall(GetMerchantItemInfo, i)
        if ok then
            return tonumber(Plain(price)), Plain(ext)
        end
    end
end

function TL:ScanMerchant()
    if not (self.db and GetMerchantNumItems and GetMerchantItemLink) then
        return 0
    end
    local ok, n = pcall(GetMerchantNumItems)
    n = ok and tonumber(Plain(n)) or 0
    local vendor = Plain(UnitName("npc"))
    self.db.vendorCost = self.db.vendorCost or {}
    local saved = 0
    for i = 1, n do
        local okL, link = pcall(GetMerchantItemLink, i)
        local id = okL and TL.ItemIDFromLink(Plain(link))
        if id and self.ItemDB and self.ItemDB[id] then
            local price, ext = MerchantItem(i)
            local parts = {}
            if ext and GetMerchantItemCostInfo and GetMerchantItemCostItem then
                local okC, nc = pcall(GetMerchantItemCostInfo, i)
                for c = 1, (okC and tonumber(Plain(nc)) or 0) do
                    local okI, _, value, clink, cname = pcall(GetMerchantItemCostItem, i, c)
                    if okI then
                        value, clink, cname = tonumber(Plain(value)), Plain(clink), Plain(cname)
                        local name = (type(cname) == "string" and cname ~= "" and cname)
                            or (type(clink) == "string" and clink:match("%[(.-)%]"))
                        if value and value > 0 and name then
                            parts[#parts + 1] = value .. " " .. name
                        end
                    end
                end
            end
            if price and price > 0 then
                table.insert(parts, 1, TL.MoneyText(price))
            end
            if #parts > 0 then
                self.db.vendorCost[id] = { text = table.concat(parts, " + "), vendor = vendor, seen = time() }
                saved = saved + 1
            end
        end
    end
    return saved
end

TL:On("MERCHANT_SHOW", function()
    TL:ScanMerchant()
end)
TL:On("MERCHANT_UPDATE", function()
    TL:ScanMerchant()
end)

TL:On("PLAYER_EQUIPMENT_CHANGED", function()
    TL:RefreshEquipped()
    TL:Changed()
end)

TL:On("BAG_UPDATE_DELAYED", function()
    TL.bagItems = nil
    if TL.bankOpen then
        TL:ScanBank()
    end
    if TL.UI and TL.UI.frame and TL.UI.frame:IsShown() then
        TL:Changed()
    end
end)

-- the bank is only readable while its window is open: read it then, and after every change there
TL:On("BANKFRAME_OPENED", function()
    TL.bankOpen = true
    TL:ScanBank()
    -- some builds fill the bank bags a moment after the window opens
    C_Timer.After(1, function()
        TL.Safe("bank", function()
            if TL:ScanBank() then
                TL:Changed()
            end
        end)
    end)
    TL:Changed()
end)
TL:On("PLAYERBANKSLOTS_CHANGED", function()
    TL:ScanBank()
end)
TL:On("BANKFRAME_CLOSED", function()
    TL.bankOpen = false
end)

TL:On("GET_ITEM_INFO_RECEIVED", function()
    if TL.UI and TL.UI.frame and TL.UI.frame:IsShown() then
        TL:Changed()
    end
end)

-- ---------------------------------------------------------------------------
-- Slash commands
-- ---------------------------------------------------------------------------
local SETTING_CMDS = {
    alerts = { "alerts", "loot alerts" },
    sound = { "sound", "alert sound" },
    chat = { "chat", "chat messages" },
    tooltip = { "tooltip", "tooltip lines" },
    popup = { "popup", "dungeon pop-up" },
    worse = { "hideWorse", "hide items worse than yours" },
}

local function Help()
    TL.Print("commands:")
    local lines = {
        "/tl - open or close the window",
        "/tl add <link, ID or name> [S|A|B|C] - add to the active list",
        "/tl import, /tl export - share lists, import wowsims / text",
        "/tl lists - show your lists, /tl use <name> - switch list",
        "/tl undo - bring back the last removed item(s)",
        "/tl spec - your talent tree and which lists are main spec / offspec; /tl spec <name> | auto",
        "/tl restore - bring back old lists of yours that 0.22.0 took out",
        "/tl overview - show or hide the overview: it stays open (drops of the dungeon you are in, elsewhere your next upgrades)",
        "/tl shop - show or hide the enchant shopping list (recipes and materials)",
        "/tl test - show a test alert",
        "/tl minimap - show or hide the minimap button",
        "/tl version - your version and whether a newer one is out",
        "/tl alerts | sound | chat | tooltip | popup | worse - switch options on/off",
    }
    for _, l in ipairs(lines) do
        TL.Print("  " .. l)
    end
end

function TierList_Toggle()
    if TL.UI then
        TL.UI:Toggle()
    end
end

function TierList_OnAddonCompartmentClick()
    TierList_Toggle()
end

SLASH_TIERLIST1 = "/tl"
SLASH_TIERLIST2 = "/tierlist"
SlashCmdList["TIERLIST"] = function(msg)
    msg = TL.Trim(msg)
    local cmd, rest = msg:match("^(%S+)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "" then
        TierList_Toggle()
    elseif cmd == "add" then
        local tier = "S"
        local body, t = rest:match("^(.-)%s+([SsAaBbCc])$")
        if body and t then
            rest, tier = body, t:upper()
        end
        TL:AddFromText(rest, tier)
    elseif cmd == "import" then
        TL.UI:ShowImport()
    elseif cmd == "export" then
        TL.UI:ShowExport()
    elseif cmd == "lists" or cmd == "list" then
        local active = TL:GetActiveList()
        local hidden = 0
        for _, l in ipairs(TL:SortedLists()) do
            local chars = {}
            for key in pairs(l.chars) do
                chars[#chars + 1] = TL:CharName(key)
            end
            -- ready-made lists that nobody uses are only counted
            if l ~= active and #chars == 0 and TL.IsGuide(l) then
                hidden = hidden + 1
            else
            TL.Print((l == active and "> " or "  ") .. TL:ListName(l) .. " (" .. TL:CountItems(l) .. " items" ..
                (#chars > 0 and (", " .. table.concat(chars, ", ")) or "") .. ")")
            end
        end
        if hidden > 0 then
            TL.Print("and " .. hidden .. " ready-made lists nobody uses.")
        end
    elseif cmd == "use" then
        local want = rest:lower()
        for _, l in ipairs(TL:SortedLists()) do
            if l.name:lower() == want then
                TL:SetActiveList(l.id)
                TL.Print("showing list: " .. TL:ListName(l) .. (TL:UsesList(l) and "" or
                    (" (does not count for " .. TL:CharLabel(TL.charKey) .. " - tick \"Use for\" in the window)")))
                return
            end
        end
        TL.Print("no list called \"" .. rest .. "\".")
    elseif cmd == "undo" then
        TL:Undo()
    elseif cmd == "restore" then
        TL:RestoreOldLists()
    elseif cmd == "spec" then
        local word = rest:lower()
        TL.db.specOverride = TL.db.specOverride or {}
        if word == "auto" then
            TL.db.specOverride[TL.charKey] = nil
        elseif word ~= "" then
            local opts = TL.Spec.Options(TL.playerClass)
            local hit = TL:MatchSpec(opts, TL.Spec.ALIASES[word] or word)
            if not hit then
                TL.Print("unknown spec. Use one of: " .. table.concat(opts, ", ") .. ", or auto.")
                return
            end
            TL.db.specOverride[TL.charKey] = hit
        end
        TL.Spec.Recheck(true)
        TL.Print(TL.Spec.Describe())
    elseif cmd == "overview" or cmd == "pin" then
        TierList_ToggleOverview()
    elseif cmd == "shop" then
        TL.Shop.Toggle()
    elseif cmd == "test" then
        if TL.Alerts then
            TL.Alerts:Test()
        end
    elseif cmd == "minimap" then
        if TL.MinimapButton then
            TL.MinimapButton:Toggle()
        end
    elseif cmd == "version" then
        TL.Print(TL.Version and TL.Version.Describe() or ("version " .. TL.VERSION))
    elseif SETTING_CMDS[cmd] then
        local key, label = SETTING_CMDS[cmd][1], SETTING_CMDS[cmd][2]
        TL.db.settings[key] = not TL.db.settings[key]
        TL.Print(label .. ": " .. (TL.db.settings[key] and "|cff00ff00on|r" or "|cffff5555off|r"))
        TL:Changed()
    else
        Help()
    end
end
