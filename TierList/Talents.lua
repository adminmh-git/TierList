-- The talents of a build (0.23.0): "Assassination 21 / Combat 30 / Subtlety 0" below the build buttons, and the three
-- trees with the build's points, compared with the character's own talents. Read-only, it never spends a point.
local _, TL = ...
local Talents = {}
TL.Talents = Talents
local UI, Skin = TL.UI, TL.Skin

local ICON, STEP_X, STEP_Y = 36, 46, 47
local ROWS, COLS, GAP = 7, 4, 6
local GREY, GREEN, ORANGE = "|cff9d9d9d", "|cff40ff40", "|cffff9933"
local UNKNOWN_ICON = 134400 -- question mark

-- ---------------------------------------------------------------------------
-- Data
-- ---------------------------------------------------------------------------
local parsed = {}
-- { { name, talents = { { row, col, max, spell, def, entry, needs, name } } } x3 }
function Talents.Trees(class)
    if not parsed[class] and TL.TalentTrees and TL.TalentTrees[class] then
        local out = {}
        for i, tree in ipairs(TL.TalentTrees[class]) do
            local list = {}
            for rec in tree.talents:gmatch("[^;]+") do
                local r, c, max, spell, def, entry, needs, name = strsplit(",", rec)
                list[#list + 1] = { row = tonumber(r), col = tonumber(c), max = tonumber(max), spell = tonumber(spell),
                    def = tonumber(def), entry = tonumber(entry), needs = tonumber(needs), name = name }
            end
            out[i] = { name = tree.name, talents = list }
        end
        parsed[class] = out
    end
    return parsed[class]
end

-- "0053-32-" -> { { rank, ... } x3 }, { points, points, points }
function Talents.Parse(str, class)
    local ranks, points, i = {}, {}, 0
    for part in (str .. "-"):gmatch("(%d*)%-") do
        i = i + 1
        ranks[i], points[i] = {}, 0
        for d in part:gmatch("%d") do
            table.insert(ranks[i], tonumber(d))
            points[i] = points[i] + tonumber(d)
        end
    end
    for t = 1, 3 do
        ranks[t], points[t] = ranks[t] or {}, points[t] or 0
        for n = #ranks[t] + 1, #(Talents.Trees(class) or { {}, {}, {} })[t].talents do
            ranks[t][n] = 0
        end
    end
    return ranks, points
end

-- The talents of a list's build: talent string, class, whose build it is if not the list's own source (0.24.0: Wowhead's
-- gear guides name none, their lists show MythicSim's). nil for other lists; false when there are none (healers).
function Talents.Of(list)
    local set = list and TL:SetOf(list)
    if not set or not TL.IsGuide(list) then
        return nil
    end
    return set.talents or false, set.class, set.talentsFrom
end

local function Plain(v)
    if issecretvalue and issecretvalue(v) then
        return nil
    end
    return v
end

local function Call(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, a = pcall(fn, ...)
    return ok and Plain(a) or nil
end

-- The character's own ranks, same shape as Parse; nil for another class or when the game gives nothing.
function Talents.Own(class)
    if class ~= TL.playerClass or not (C_ClassTalents and C_Traits) then
        return nil
    end
    local trees = Talents.Trees(class)
    local config = Call(C_ClassTalents.GetActiveConfigID)
    local info = config and Call(C_Traits.GetConfigInfo, config)
    local ids = type(info) == "table" and Plain(info.treeIDs)
    if not trees or type(ids) ~= "table" then
        return nil
    end
    local byDef, found = {}, false
    for _, treeID in ipairs(ids) do
        for _, nodeID in ipairs(Call(C_Traits.GetTreeNodes, treeID) or {}) do
            local node = Call(C_Traits.GetNodeInfo, config, nodeID)
            if type(node) == "table" then
                local active, entries = Plain(node.activeEntry), Plain(node.entryIDs)
                local entryID = type(active) == "table" and Plain(active.entryID) or type(entries) == "table" and Plain(entries[1])
                local entry = entryID and Call(C_Traits.GetEntryInfo, config, entryID)
                local def = type(entry) == "table" and Plain(entry.definitionID)
                if def then
                    byDef[def] = tonumber(Plain(node.ranksPurchased) or Plain(node.activeRank) or Plain(node.currentRank)) or 0
                end
            end
        end
    end
    local ranks, points = {}, {}
    for t, tree in ipairs(trees) do
        ranks[t], points[t] = {}, 0
        for i, talent in ipairs(tree.talents) do
            local rank = byDef[talent.def]
            found = found or rank ~= nil
            ranks[t][i] = rank or 0
            points[t] = points[t] + ranks[t][i]
        end
    end
    if not found then
        return nil
    end
    return ranks, points
end

-- How many of the build's points the character has: 49, 51
function Talents.Match(want, own)
    local have, all = 0, 0
    for t = 1, 3 do
        for i, rank in ipairs(want[t]) do
            have, all = have + math.min(rank, own[t][i] or 0), all + rank
        end
    end
    return have, all
end

function Talents.Text(class, points)
    local out = {}
    for t, tree in ipairs(Talents.Trees(class)) do
        out[t] = (points[t] > 0 and "|cffffffff" or GREY) .. tree.name .. " " .. points[t] .. "|r"
    end
    return table.concat(out, GREY .. " / |r")
end

-- ---------------------------------------------------------------------------
-- The line below the build buttons
-- ---------------------------------------------------------------------------
local function CreateBar(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(22)
    bar.button = UI.Btn(bar, "Talent tree", 90)
    bar.button:SetPoint("LEFT", 0, 0)
    bar.button:SetScript("OnClick", function()
        UI.showTalents = not UI.showTalents
        if UI.search then
            UI.search:ClearFocus()
        end
        UI:Refresh()
    end)
    UI.Tip(bar.button, "Talents", "Switches between the gear list and the talent tree of this build.")
    bar.own = UI.Label(bar, "", "GameFontHighlightSmall")
    bar.own:SetPoint("RIGHT", 0, 0)
    bar.own:SetJustifyH("RIGHT")
    bar.own:SetWordWrap(false)
    bar.text = UI.Label(bar, "", "GameFontHighlightSmall")
    bar.text:SetWordWrap(false)
    return bar
end

-- ---------------------------------------------------------------------------
-- The trees
-- ---------------------------------------------------------------------------
local function Icon(talent)
    local info = C_Traits and Call(C_Traits.GetDefinitionInfo, talent.def)
    local icon = type(info) == "table" and Plain(info.overrideIcon)
    if icon and icon ~= 0 then
        return icon
    end
    return C_Spell and Call(C_Spell.GetSpellTexture, talent.spell) or UNKNOWN_ICON
end

local function NodeTip(self)
    local t = self.talent
    if not t then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    -- the game's text for the build's rank (it has no name in it, and SetTraitEntry would wipe the title, so it is
    -- appended); else the spell's tooltip; else only the name
    GameTooltip:SetText(t.name, 1, 1, 1)
    local ok = GameTooltip.AppendInfo and pcall(GameTooltip.AppendInfo, GameTooltip, "GetTraitEntry", t.entry, math.max(self.want, 1))
    if (not ok or GameTooltip:NumLines() <= 1) and GameTooltip.SetSpellByID then
        pcall(GameTooltip.SetSpellByID, GameTooltip, t.spell)
        if GameTooltip:NumLines() == 0 then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(t.name, 1, 1, 1)
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("This build: " .. self.want .. "/" .. t.max, 1, 1, 1)
    if self.own then
        GameTooltip:AddLine((self.own == self.want and GREEN or ORANGE) .. "You: " .. self.own .. "/" .. t.max .. "|r")
    end
    GameTooltip:Show()
end

local function CreateNode(parent)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(ICON, ICON)
    b:EnableMouse(true)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.rank = UI.Label(b, "", "GameFontHighlightSmall")
    b.rank:SetPoint("BOTTOMRIGHT", 2, -4)
    b.shade = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.shade:SetColorTexture(0, 0, 0, 0.85)
    b.shade:SetPoint("TOPLEFT", b.rank, "TOPLEFT", -2, 1)
    b.shade:SetPoint("BOTTOMRIGHT", b.rank, "BOTTOMRIGHT", 2, -1)
    b:SetScript("OnEnter", NodeTip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- the game's own art of the classic trees, faint; without the files the plain panel stays
local ART = {
    WARRIOR = { "WarriorArms", "WarriorFury", "WarriorProtection" },
    PALADIN = { "PaladinHoly", "PaladinProtection", "PaladinCombat" },
    HUNTER = { "HunterBeastMastery", "HunterMarksmanship", "HunterSurvival" },
    ROGUE = { "RogueAssassination", "RogueCombat", "RogueSubtlety" },
    PRIEST = { "PriestDiscipline", "PriestHoly", "PriestShadow" },
    SHAMAN = { "ShamanElementalCombat", "ShamanEnhancement", "ShamanRestoration" },
    MAGE = { "MageArcane", "MageFire", "MageFrost" },
    WARLOCK = { "WarlockCurses", "WarlockSummoning", "WarlockDestruction" },
    DRUID = { "DruidBalance", "DruidFeralCombat", "DruidRestoration" },
}

local function Art(f, class, t)
    if not f.art then
        -- the middle of the two left tiles (256 px high, and 75 of 128 px) is as wide as our panel
        local h = f:GetHeight() - 2
        local top = f:CreateTexture(nil, "BORDER")
        top:SetPoint("TOPLEFT", 1, -1)
        top:SetPoint("TOPRIGHT", -1, -1)
        top:SetHeight(h * 256 / 331)
        top:SetTexCoord(0.14, 0.86, 0, 1)
        local bottom = f:CreateTexture(nil, "BORDER")
        bottom:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
        bottom:SetPoint("BOTTOMRIGHT", -1, 1)
        bottom:SetTexCoord(0.14, 0.86, 0, 75 / 128)
        top:SetAlpha(0.35)
        bottom:SetAlpha(0.35)
        f.art = { TopLeft = top, BottomLeft = bottom }
    end
    for part, tex in pairs(f.art) do
        local ok = tex:SetTexture("Interface\\TalentFrame\\" .. ART[class][t] .. "-" .. part)
        tex:SetShown(ok ~= false)
    end
end

local function CreateView(parent)
    local v = CreateFrame("Frame", nil, parent)
    v.trees = {}
    local width = COLS * STEP_X + 18
    for t = 1, 3 do
        local f = CreateFrame("Frame", nil, v, "BackdropTemplate")
        f:SetSize(width, 34 + ROWS * STEP_Y)
        f:SetPoint("TOPLEFT", (t - 1) * (width + GAP), 0)
        Skin.Apply("Panel", f, { inset = true })
        f.title = UI.Label(f, "", "GameFontNormal")
        f.title:SetPoint("TOP", 0, -7)
        f.nodes, f.lines = {}, {}
        v.trees[t] = f
    end
    v:SetSize(3 * width + 2 * GAP, 34 + ROWS * STEP_Y)
    v.legend = UI.Label(v, "", "GameFontDisableSmall")
    v.legend:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 2, -6)
    return v
end

local function Place(t)
    return 14 + (t.col - 1) * STEP_X, -28 - (t.row - 1) * STEP_Y
end

local function Fill(view, class, want, points, own)
    local r, g, b = Skin.Accent()
    for t, tree in ipairs(Talents.Trees(class)) do
        local f = view.trees[t]
        f.title:SetText(tree.name .. " " .. (points[t] > 0 and "|cffffffff" or GREY) .. points[t] .. "|r")
        Art(f, class, t)
        local lines = 0
        for i, talent in ipairs(tree.talents) do
            local n = f.nodes[i]
            if not n then
                n = CreateNode(f)
                f.nodes[i] = n
            end
            local rank, mine = want[t][i], own and own[t][i]
            local x, y = Place(talent)
            n.talent, n.want, n.own = talent, rank, mine
            n:ClearAllPoints()
            n:SetPoint("TOPLEFT", x, y)
            n.icon:SetTexture(Icon(talent))
            n.icon:SetDesaturated(rank == 0)
            n.icon:SetAlpha(rank > 0 and 1 or 0.35)
            local differs = mine and mine ~= rank
            n.differs = differs or false
            if differs then
                n.edge:SetColorTexture(1, 0.6, 0.2, 1)
            elseif rank > 0 then
                n.edge:SetColorTexture(r, g, b, 1)
            else
                n.edge:SetColorTexture(0.25, 0.25, 0.27, 1)
            end
            local show = rank > 0 or differs
            n.rank:SetText(show and ((differs and ORANGE or "|cffffffff") .. rank .. "/" .. talent.max .. "|r") or "")
            n.shade:SetShown(show and true or false)
            n:Show()
            local from = tree.talents[talent.needs]
            if from then -- the talent this one needs: a straight line, always in the same row or column
                lines = lines + 1
                local line = f.lines[lines]
                if not line then
                    line = f:CreateTexture(nil, "ARTWORK")
                    f.lines[lines] = line
                end
                local fx, fy = Place(from)
                line:ClearAllPoints()
                if from.col == talent.col then
                    line:SetPoint("TOPLEFT", fx + ICON / 2 - 1, fy - ICON)
                    line:SetSize(2, fy - y - ICON)
                else
                    line:SetPoint("TOPLEFT", math.min(fx, x) + ICON, fy - ICON / 2 + 1)
                    line:SetSize(math.abs(fx - x) - ICON, 2)
                end
                if rank > 0 then
                    line:SetColorTexture(r, g, b, 0.9)
                else
                    line:SetColorTexture(0.4, 0.4, 0.42, 0.7)
                end
                line:Show()
            end
        end
        for i = #tree.talents + 1, #f.nodes do
            f.nodes[i]:Hide()
            f.nodes[i].talent = nil
        end
        for i = lines + 1, #f.lines do
            f.lines[i]:Hide()
        end
    end
    view.legend:SetText(own and (ORANGE .. "Orange|r: your character has another rank there. Hover a talent for both ranks.")
        or "Hover a talent for its text and rank.")
end

-- Called by UI:UpdatePicker with the free space below the build buttons; returns where the next row starts and
-- whether the tree is shown instead of the gear.
function Talents.Update(list, top)
    local parent = UI.listView
    local bar = UI.talentBar
    if not bar then
        bar = CreateBar(parent)
        UI.talentBar = bar
        UI.talentView = CreateView(parent)
    end
    local view = UI.talentView
    local str, class, from = Talents.Of(list)
    if str == nil then
        bar:Hide()
        view:Hide()
        return top, false
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, -top)
    bar:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -16, -top)
    bar:Show()
    bar.button:SetShown(str and true or false)
    bar.own:SetText("")
    bar.text:ClearAllPoints()
    if not str then
        bar.text:SetPoint("LEFT", 2, 0)
        bar.text:SetText(GREY .. "No talents known for this build.|r")
        view:Hide()
        return top + 25, false
    end
    local want, points = Talents.Parse(str, class)
    local own = Talents.Own(class)
    bar.text:SetPoint("LEFT", bar.button, "RIGHT", 10, 0)
    bar.text:SetText(Talents.Text(class, points) .. (from and (GREY .. "  (" .. from .. "'s build)|r") or ""))
    if own then
        local have, all = Talents.Match(want, own)
        bar.own:SetText((have == all and GREEN or ORANGE) .. "You: " .. have .. " of " .. all .. " points|r")
    end
    local open = UI.showTalents and true or false
    bar.button:SetText(open and "Gear list" or "Talent tree")
    view:SetShown(open)
    if open then
        view:ClearAllPoints()
        view:SetPoint("TOP", parent, "TOP", 0, -top - 30)
        Fill(view, class, want, points, own)
    end
    return top + 25, open
end
