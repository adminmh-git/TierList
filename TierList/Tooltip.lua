-- TierList tooltip lines (0.11.0, tidied up): one short line per list the character uses (class icon,
-- list name without the source, tier and place), one line whether you already have the item
-- (equipped, bags, bank) or whether it is an upgrade, and where it comes from.
local _, TL = ...
local Tooltip = {}
TL.Tooltip = Tooltip

local GREY = "|cff9d9d9d"
local GREEN = "|cff40ff40"
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t "

-- class icon + short list name in the class colour
function Tooltip.ListLabel(list, others)
    local icon = TL.ClassIcon(list.class)
    return (icon ~= "" and (icon .. " ") or "") .. TL.ClassText(list.class, TL:ShortListName(list, others))
end

-- "Upgrade over your B" / "No upgrade - you wear S", judged by one list; nil when it cannot say
local function UpgradeLine(list, id)
    local up, wornId = TL:UpgradeInfo(list, id)
    local worn = wornId and TL:Entry(list, wornId)
    if up then
        local over = (worn and ("your " .. TL.TierText(worn.tier))) or (wornId and "an unlisted item") or "an empty slot"
        return GREEN .. "Upgrade|r" .. GREY .. " over |r" .. over
    elseif up == false then
        return GREY .. "No upgrade - you " .. (wornId and not TL:IsEquipped(wornId) and "have" or "wear") .. " |r" .. (worn and TL.TierText(worn.tier) or (GREY .. "something better|r"))
    end
end

-- Where the item comes from, with the Auction House price on the same line when it is tradeable.
local function SourceLines(lines, id)
    local d = TL.ItemDB and TL.ItemDB[id]
    local src = TL:SourceBase(id)
    if TL:IsBoE(id) then
        local ah = TL:AHPrice(id)
        src = src .. (ah and (" (BoE, AH " .. TL.MoneyText(ah) .. ")") or " (BoE, AH)")
    end
    lines[#lines + 1] = { GREY .. src .. "|r", wrap = true }
    local detail = d and d[9]
    local chain = type(detail) == "string" and detail:match("(Quest chain.-%.)$")
    if chain then
        lines[#lines + 1] = { GREY .. chain .. "|r", wrap = true }
    end
    local cost, vendor = TL:VendorCost(id)
    if cost and d and d[5] ~= "V" and not d[10] then
        lines[#lines + 1] = { GREY .. "Buy: " .. cost .. (vendor and (" (" .. vendor .. ")") or "") .. "|r" }
    end
end

-- Lines to add for an item id: { {left, right}, {text, wrap = bool}, ... }, nil when it is on no list
function Tooltip.Lines(id)
    local db = TL.db
    if not id or not db or not db.settings.tooltip then
        return nil
    end
    -- only the lists this character uses (ticked); main spec lists first
    local mine = TL:ListsForChar()
    local hits = {}
    for i, list in ipairs(mine) do
        local e = TL:Entry(list, id)
        if e then
            hits[#hits + 1] = { list = list, e = e, off = TL:IsOffspec(list), i = i }
        end
    end
    if #hits == 0 then
        return nil
    end
    table.sort(hits, function(a, b)
        if a.off ~= b.off then
            return not a.off
        end
        return a.i < b.i
    end)
    local lines = {}
    for _, h in ipairs(hits) do
        local place = TL:PlaceInSlot(h.list, id)
        lines[#lines + 1] = {
            Tooltip.ListLabel(h.list, mine),
            TL.TierText(h.e.tier) .. (place and (GREY .. " #" .. place .. "|r") or ""),
        }
    end
    local owned = TL:Owned(id)
    if owned then
        lines[#lines + 1] = { CHECK .. GREEN .. "You have it|r" .. GREY .. " - " .. TL.OwnedWhere(owned) .. "|r" }
    else
        local up = UpgradeLine(hits[1].list, id)
        if up then
            lines[#lines + 1] = { up }
        end
    end
    SourceLines(lines, id)
    return lines
end

local function Add(tooltip, id, show)
    if not id or not tooltip or not tooltip.AddLine then
        return
    end
    -- the same tooltip can be processed twice for one item; add our lines once
    if tooltip.tierListShown == id then
        return
    end
    local lines = Tooltip.Lines(id)
    if not lines then
        return
    end
    tooltip.tierListShown = id
    -- a gap between the item's own text and ours
    tooltip:AddLine(" ")
    for _, l in ipairs(lines) do
        if l[2] then
            tooltip:AddDoubleLine(l[1], l[2], 1, 1, 1, 1, 1, 1)
        else
            tooltip:AddLine(l[1], 1, 1, 1, l.wrap)
        end
    end
    if show and tooltip.Show then
        tooltip:Show()
    end
end

local function HookClear(tip)
    if tip and tip.HookScript and not tip.tierListClearHooked then
        tip.tierListClearHooked = true
        tip:HookScript("OnTooltipCleared", function(self)
            self.tierListShown = nil
        end)
    end
end

function Tooltip.Hook()
    if Tooltip.hooked then
        return
    end
    Tooltip.hooked = true
    for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        HookClear(tip)
    end
    local hasProcessor = TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    if hasProcessor then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            TL.Safe("tooltip", function()
                local id = data and TL.Plain(data.id)
                if not id and tooltip.GetItem then
                    local _, link = tooltip:GetItem()
                    id = TL.ItemIDFromLink(TL.Plain(link))
                end
                HookClear(tooltip)
                Add(tooltip, id, false)
            end)
        end)
        return
    end
    for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        if tip and tip.HookScript then
            tip:HookScript("OnTooltipSetItem", function(self)
                TL.Safe("tooltip", function()
                    local _, link = self:GetItem()
                    Add(self, TL.ItemIDFromLink(TL.Plain(link)), true)
                end)
            end)
        end
    end
end
