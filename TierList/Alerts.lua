-- TierList alerts: a banner when a list item comes up for a roll or lies in the loot window,
-- chat lines for loot, and a "drops here" pop-up when entering a dungeon or raid.
local _, TL = ...
local Alerts = {}
TL.Alerts = Alerts

local Plain = TL.Plain
local GREY, GREEN, YELLOW = "|cff9d9d9d", "|cff40ff40", "|cffffd100"

-- ---------------------------------------------------------------------------
-- Matching an item against this character's lists
-- ---------------------------------------------------------------------------
-- Returns the best hit: { list, entry, upgrade, wornId, isActive, offspec, owned }
-- Order: main-spec upgrade, offspec upgrade, main spec, offspec; the active list wins a tie.
-- An item you already have (equipped, bags or bank, 0.11.0) is never an upgrade: no NEED for a second one.
function Alerts.Match(id)
    if not id or not TL.db then
        return nil
    end
    local owned
    local best, bestScore = nil, 0
    for i, list in ipairs(TL:ListsForChar()) do
        local e = TL:Entry(list, id)
        if e then
            if owned == nil then
                owned = TL:Owned(id) or false
            end
            local up, wornId = TL:UpgradeInfo(list, id)
            if owned then
                up = false
            end
            local off = TL:IsOffspec(list)
            local score = (up and 2 or 0) + (off and 1 or 2)
            if score > bestScore then
                best = { list = list, entry = e, upgrade = up, wornId = wornId, isActive = (i == 1), offspec = off,
                    owned = owned or nil }
                bestScore = score
            end
            if bestScore == 4 then
                break
            end
        end
    end
    return best
end

-- " (offspec)" after a list name, or ""
local OFF = "|cff59a6ff"
local function OffTag(hit)
    return hit.offspec and (OFF .. " (offspec)|r") or ""
end
Alerts.OffTag = OffTag

-- class icon + short list name, as in the item tooltip
local function ListLabel(list)
    return TL.Tooltip and TL.Tooltip.ListLabel(list, TL:ListsForChar()) or TL:ListName(list)
end

-- ---------------------------------------------------------------------------
-- Banner
-- ---------------------------------------------------------------------------
local banner
local function CreateBanner()
    local f = CreateFrame("Button", "TierListAlertBanner", UIParent, "BackdropTemplate")
    f:SetSize(460, 74)
    f:SetPoint("TOP", UIParent, "TOP", 0, -150)
    f:SetFrameStrata("HIGH")
    TL.Skin.Apply("Panel", f)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        TL.db.window.banner = { p, rp, x, y }
    end)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(46, 46)
    f.icon:SetPoint("LEFT", 14, 0)
    TL.Skin.Apply("Icon", f.icon, f)
    -- coloured strip on the left: tier colour, orange for NEED
    f.stripe = f:CreateTexture(nil, "OVERLAY")
    f.stripe:SetWidth(3)
    f.stripe:SetPoint("TOPLEFT", 1, -1)
    f.stripe:SetPoint("BOTTOMLEFT", 1, 1)
    f.tier = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    f.tier:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 12, 2)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("LEFT", f.tier, "RIGHT", 8, 0)
    f.title:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.title:SetJustifyH("LEFT")
    f.line = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.line:SetPoint("TOPLEFT", f.tier, "BOTTOMLEFT", 0, -4)
    f.line:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.line:SetJustifyH("LEFT")
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.sub:SetPoint("TOPLEFT", f.line, "BOTTOMLEFT", 0, -3)
    f.sub:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.sub:SetJustifyH("LEFT")
    for _, fs in ipairs({ f.tier, f.title, f.line, f.sub }) do
        TL.Skin.Apply("Font", fs)
    end
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetScript("OnClick", function(self, button)
        self:Hide()
        if button == "LeftButton" and TL.UI then
            TL.UI:Show()
        end
    end)
    f:SetScript("OnEnter", function(self)
        if self.itemId then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetHyperlink("item:" .. self.itemId)
            GameTooltip:Show()
        end
        self.hold = true
    end)
    f:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self.hold = false
    end)
    f:SetScript("OnUpdate", function(self, elapsed)
        if self.hold then
            self:SetAlpha(1)
            return
        end
        self.left = (self.left or 0) - elapsed
        if self.left <= 0 then
            self:Hide()
        elseif self.left < 1 then
            self:SetAlpha(self.left)
        end
    end)
    f:Hide()
    return f
end

function Alerts.ShowBanner(id, hit, context)
    if not TL.db.settings.alerts then
        return
    end
    banner = banner or CreateBanner()
    local pos = TL.db.window.banner
    if pos then
        banner:ClearAllPoints()
        banner:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    local _, _, icon = TL:ItemBasics(id)
    local slotKey = TL:SlotKeyFor(id, hit.entry)
    local slot = TL.SLOT_BY_KEY[slotKey]
    local place = TL:PlaceInSlot(hit.list, id)
    banner.itemId = id
    banner.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    banner.tier:SetText(TL.TierText(hit.entry.tier))
    local owned = hit.owned
    local need = hit.upgrade and not hit.offspec and not owned
    local c = (need and { 1, 0.5, 0 }) or (owned and { 0.25, 1, 0.25 }) or (hit.offspec and { 0.35, 0.65, 1 })
        or TL.TIER_RGB[hit.entry.tier] or { 0.6, 0.6, 0.6 }
    banner.stripe:SetColorTexture(c[1], c[2], c[3], 1)
    if need then
        banner.title:SetText("|cffff8000NEED!|r  " .. context)
    elseif owned then
        banner.title:SetText(GREEN .. "You have it|r  " .. context)
    elseif hit.offspec then
        banner.title:SetText(OFF .. "Offspec - Greed|r  " .. context)
    else
        banner.title:SetText("|cffffd100On your list|r  " .. context)
    end
    banner.line:SetText(TL:ColoredName(id) .. GREY .. "  " .. (slot and slot.label or "") .. " #" .. (place or "?") .. "|r")
    local worn = hit.wornId and TL:Entry(hit.list, hit.wornId)
    local wornText
    if owned then
        wornText = "already " .. TL.OwnedWhere(owned)
    elseif hit.upgrade then
        wornText = GREEN .. "upgrade|r over " .. (hit.wornId and (TL:ColoredName(hit.wornId) .. " " .. (worn and TL.TierText(worn.tier) or GREY .. "unranked|r")) or "an empty slot")
    else
        wornText = "not an upgrade, you " .. (hit.wornId and not TL:IsEquipped(hit.wornId) and "have " or "wear ") .. (hit.wornId and (TL:ColoredName(hit.wornId) .. " " .. (worn and TL.TierText(worn.tier) or "")) or "?")
    end
    banner.sub:SetText(ListLabel(hit.list) .. GREY .. " - |r" .. wornText)
    banner.left = 9
    banner:SetAlpha(1)
    banner:Show()
    if need and TL.db.settings.sound then
        local kit = SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959
        pcall(PlaySound, kit, "Master")
    end
end

local function ChatLine(msg)
    if TL.db.settings.chat then
        TL.Print(msg)
    end
end

local recent = {}
local function Throttled(key, seconds)
    local now = GetTime()
    if recent[key] and now - recent[key] < seconds then
        return true
    end
    recent[key] = now
    return false
end

-- ---------------------------------------------------------------------------
-- Loot roll (group loot)
-- ---------------------------------------------------------------------------
TL:On("START_LOOT_ROLL", function(rollID)
    if not GetLootRollItemLink then
        return
    end
    local ok, link = pcall(GetLootRollItemLink, rollID)
    local id = ok and TL.ItemIDFromLink(Plain(link))
    local hit = Alerts.Match(id)
    if not hit then
        return
    end
    Alerts.ShowBanner(id, hit, "roll")
    local lead = (hit.owned and (GREEN .. "you have it|r (" .. TL.OwnedWhere(hit.owned, true) .. "): ")) or
        (hit.upgrade and not hit.offspec and "|cffff8000NEED|r on ") or
        (hit.offspec and (OFF .. "GREED|r (offspec) on ")) or "on your list: "
    ChatLine(lead .. TL:ItemLink(id) .. " - " .. TL.TierText(hit.entry.tier) .. " in " .. TL:ListName(hit.list) ..
        ((hit.upgrade or hit.owned) and "" or " (not an upgrade)"))
end)

-- ---------------------------------------------------------------------------
-- Loot window (solo, chests, master loot)
-- ---------------------------------------------------------------------------
TL:On("LOOT_OPENED", function()
    if not GetNumLootItems or not GetLootSlotLink then
        return
    end
    local n = Plain(GetNumLootItems()) or 0
    for slot = 1, n do
        local ok, link = pcall(GetLootSlotLink, slot)
        local id = ok and TL.ItemIDFromLink(Plain(link))
        local hit = Alerts.Match(id)
        if hit and not Throttled("loot" .. id, 20) then
            Alerts.ShowBanner(id, hit, "in loot")
            ChatLine("in the loot: " .. TL:ItemLink(id) .. " - " .. TL.TierText(hit.entry.tier) .. " in " .. TL:ListName(hit.list) .. OffTag(hit))
        end
    end
end)

-- ---------------------------------------------------------------------------
-- Loot messages: you got it / someone else got it
-- ---------------------------------------------------------------------------
local function Prefix(fmt)
    return fmt and fmt:match("^(.-)%%s") or nil
end

TL:On("CHAT_MSG_LOOT", function(msg)
    msg = Plain(msg)
    if type(msg) ~= "string" then
        return
    end
    local id = TL.ItemIDFromLink(msg)
    local hit = Alerts.Match(id)
    if not hit then
        return
    end
    local mine = false
    for _, fmt in ipairs({ LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF,
        LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_CREATED_SELF, LOOT_ITEM_CREATED_SELF_MULTIPLE }) do
        local p = Prefix(fmt)
        if p and p ~= "" and msg:sub(1, #p) == p then
            mine = true
            break
        end
    end
    if mine then
        if not Throttled("got" .. id, 5) then
            ChatLine(GREEN .. "got it!|r " .. TL:ItemLink(id) .. " - " .. TL.TierText(hit.entry.tier) .. " in " .. TL:ListName(hit.list))
        end
        TL:Changed()
    else
        local who = msg:match("^(%S+)")
        if who and not Throttled("other" .. id, 5) then
            ChatLine(GREY .. who .. " got|r " .. TL:ItemLink(id) .. GREY .. " (your " .. "|r" ..
                TL.TierText(hit.entry.tier) .. GREY .. " in " .. TL:ListName(hit.list) .. GREY .. ")|r")
        end
    end
end)

-- ---------------------------------------------------------------------------
-- Dungeon / raid pop-up, and the overview (0.14.0)
-- ---------------------------------------------------------------------------
-- Entering a dungeon or raid shows the list items that drop there; that pop-up fades after 25 s unless the
-- mouse is on it. The OVERVIEW is the same panel switched on by hand: the Overview button in the window's
-- title bar, a middle-click on the minimap button, a key binding, /tl overview, or Pin on the pop-up. It stays
-- (no fading) until it is switched off, also after /reload and logout, and shows
--   - inside a dungeon / raid: the list items that drop there (as the pop-up),
--   - everywhere else: the next upgrades of the character's list for its level (best item per slot that is
--     not worn yet, usable now), then the ones that come within the next few levels.
-- Hovering a row shows the item tooltip, as in the pop-up.
local MAX_LINES = 24
local SOON_LEVELS = 5
local popup
local Overview = {}
Alerts.Overview = Overview

local function SetPinned(f, on)
    f.pinned = on and true or false
    if f.pin then
        f.pin:SetText(on and "Unpin" or "Pin")
    end
    if on then
        f:SetAlpha(1)
    elseif f.tabs then
        f.tabs:Hide()
    end
end

-- Slot tabs of the overview (0.15.0): "Now" (dungeon drops / next upgrades) + one tab per gear slot that lists
-- every item of that slot. The tab icon is what the character wears there (else the empty-slot picture); a
-- green corner = the list has an upgrade for that slot that the character can use now.
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local RED = "|cffff5555"
local INV_SLOT_NAME = {
    HEAD = "HeadSlot", NECK = "NeckSlot", SHOULDER = "ShoulderSlot", BACK = "BackSlot", CHEST = "ChestSlot",
    WRIST = "WristSlot", HANDS = "HandsSlot", WAIST = "WaistSlot", LEGS = "LegsSlot", FEET = "FeetSlot",
    FINGER = "Finger0Slot", TRINKET = "Trinket0Slot", MAINHAND = "MainHandSlot", OFFHAND = "SecondaryHandSlot",
    RANGED = "RangedSlot",
}
local TAB = 22

local function TabButton(parent, w)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, TAB)
    b:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
    b:SetBackdropColor(0, 0, 0, 0.35)
    b:SetBackdropBorderColor(0, 0, 0, 1)
    b.line = b:CreateTexture(nil, "OVERLAY")
    b.line:SetTexture(WHITE8)
    b.line:SetPoint("BOTTOMLEFT", 1, 1)
    b.line:SetPoint("BOTTOMRIGHT", -1, 1)
    b.line:SetHeight(2)
    b.line:Hide()
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetTexture(WHITE8)
    b.mark:SetVertexColor(0.25, 1, 0.25, 1)
    b.mark:SetSize(6, 6)
    b.mark:SetPoint("TOPRIGHT", -1, -1)
    b.mark:Hide()
    TL.Skin.Apply("Highlight", b, 0.12)
    function b:SetSelected(on)
        local r, g, bl = TL.Skin.Accent()
        self.line:SetVertexColor(r, g, bl, 1)
        self.line:SetShown(on)
        self:SetBackdropBorderColor(on and r or 0, on and g or 0, on and bl or 0, 1)
        if self.icon then
            self.icon:SetAlpha(on and 1 or 0.75)
        end
        if self.text then
            local c = on and 1 or 0.65
            self.text:SetTextColor(c, c, c)
        end
    end
    return b
end

local function CreateTabStrip(f)
    local strip = CreateFrame("Frame", nil, f)
    strip:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -28)
    strip:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    strip:SetHeight(TAB)
    strip.buttons = {}
    local now = TabButton(strip, 40)
    now:SetPoint("LEFT", strip, "LEFT", 0, 0)
    now.text = now:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    now.text:SetPoint("CENTER", 0, 1)
    now.text:SetText("Now")
    TL.Skin.Apply("Font", now.text)
    now.key = "NOW"
    strip.buttons.NOW = now
    local prev = now
    for _, slot in ipairs(TL.SLOTS) do
        if #slot.inv > 0 then
            local b = TabButton(strip, TAB)
            b:SetPoint("LEFT", prev, "RIGHT", 2, 0)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetPoint("TOPLEFT", 1, -1)
            b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.key, b.slot = slot.key, slot
            strip.buttons[slot.key] = b
            prev = b
        end
    end
    for key, b in pairs(strip.buttons) do
        b:SetScript("OnClick", function()
            TL.db.window.overviewTab = key
            Overview.Refresh()
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if self.key == "NOW" then
                GameTooltip:AddLine("Now", 1, 1, 1)
                GameTooltip:AddLine("In a dungeon: the items of your list that drop there. Elsewhere: your next " ..
                    "upgrades for your level and the ones coming up.", nil, nil, nil, true)
            else
                GameTooltip:AddLine(self.slot.label, 1, 1, 1)
                GameTooltip:AddLine(self.upgradeText or "Every item of this slot on your list.", nil, nil, nil, true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    strip:Hide()
    return strip
end

local function UpdateTabStrip(f, list, level, current)
    local strip = f.tabs
    local up = {}
    if list then
        local now = Overview.Upgrades(list, level)
        for _, u in ipairs(now) do
            up[u.slot.key] = up[u.slot.key] or u
        end
    end
    for key, b in pairs(strip.buttons) do
        b:SetSelected(key == current)
        if b.icon then
            local inv = b.slot.inv[1]
            local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", inv)
            if not tex and GetInventorySlotInfo then
                local ok, _, empty = pcall(GetInventorySlotInfo, INV_SLOT_NAME[key])
                tex = ok and empty or nil
            end
            b.icon:SetTexture(tex or 134400)
            local u = up[key]
            b.mark:SetShown(u ~= nil)
            b.upgradeText = u and ("Upgrade you can use now: " .. TL:ColoredName(u.id) ..
                (TL:Owned(u.id) and (GREEN .. " (you have it - put it on)|r") or "")) or nil
        end
    end
    strip:Show()
end

local function CreatePopup()
    local f = CreateFrame("Frame", "TierListInstancePopup", UIParent, "BackdropTemplate")
    f:SetSize(430, 60)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -200)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    TL.Skin.Apply("Panel", f)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        TL.db.window.popup = { p, rp, x, y }
    end)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 12, -10)
    f.title:SetPoint("RIGHT", -88, 0)
    f.title:SetJustifyH("LEFT")
    f.title:SetWordWrap(false)
    TL.Skin.Apply("Font", f.title)
    f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.close:SetPoint("TOPRIGHT", 2, 2)
    TL.Skin.Apply("CloseButton", f.close)
    f.close:SetScript("OnClick", function()
        if f.pinned then
            Overview.Set(false)
        else
            f:Hide()
        end
    end)
    -- Pin: keep this panel open (the overview), Unpin: switch the overview off
    f.pin = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.pin:SetSize(54, 18)
    f.pin:SetPoint("TOPRIGHT", -30, -7)
    f.pin:SetText("Pin")
    TL.Skin.Apply("Button", f.pin)
    f.pin:SetScript("OnClick", function()
        Overview.Set(not f.pinned)
    end)
    f.pin:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(f.pinned and "Unpin" or "Pin", 1, 1, 1)
        GameTooltip:AddLine(f.pinned and "Close the overview. It comes back with the Overview button, a middle-click on " ..
            "the minimap button or /tl overview." or "Keep this open: the overview stays until you switch it off - " ..
            "drops of the dungeon you are in, elsewhere your next upgrades.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    f.pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.lines = {}
    f.tabs = CreateTabStrip(f)
    f:SetScript("OnUpdate", function(self, elapsed)
        if self.pinned then
            return
        end
        if self:IsMouseOver() then
            self.left = math.max(self.left or 0, 3)
            self:SetAlpha(1)
            return
        end
        self.left = (self.left or 0) - elapsed
        if self.left <= 0 then
            self:Hide()
        elseif self.left < 1.5 then
            self:SetAlpha(self.left / 1.5)
        end
    end)
    f:Hide()
    return f
end

local function GetPopup()
    popup = popup or CreatePopup()
    local pos = TL.db.window.popup
    if pos then
        popup:ClearAllPoints()
        popup:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    return popup
end

local function PopupLine(f, i)
    local b = f.lines[i]
    if b then
        return b
    end
    b = CreateFrame("Button", nil, f)
    b:SetHeight(18)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetAllPoints()
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    TL.Skin.Apply("Font", b.text)
    TL.Skin.Apply("Highlight", b, 0.06)
    b:SetScript("OnEnter", function(self)
        if self.itemId then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetHyperlink("item:" .. self.itemId)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.lines[i] = b
    return b
end

-- rows = { { text = "...", id = itemId or nil }, ... }
local function Render(f, title, rows)
    f.title:SetText(title)
    local top = (f.tabs and f.tabs:IsShown()) and (30 + TAB + 4) or 30
    local shown = math.min(#rows, MAX_LINES)
    for i = 1, shown do
        local b = PopupLine(f, i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -top - (i - 1) * 18)
        b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
        if i == shown and #rows > MAX_LINES then
            b.itemId = nil
            b.text:SetText(GREY .. "... and " .. (#rows - MAX_LINES + 1) .. " more - the whole list: /tl|r")
        else
            b.itemId = rows[i].id
            b.text:SetText(rows[i].text)
        end
        b:Show()
    end
    for i = shown + 1, #f.lines do
        f.lines[i]:Hide()
    end
    f:SetHeight(top + 12 + shown * 18)
end

local function InstanceRows(hits, hidden)
    local rows = {}
    for _, h in ipairs(hits) do
        local d = TL.ItemDB[h.id]
        local who = d and d[7]
        local rate = d and d[8]
        local o = TL:Owned(h.id)
        local state = o and (GREEN .. " (have it: " .. TL.OwnedWhere(o, true) .. ")|r") or ""
        local off = h.offspec and (OFF .. "  offspec:|r " .. TL:ListName(h.list, OFF)) or ""
        rows[#rows + 1] = { id = h.id, text = TL.TierText(h.entry.tier) .. " " .. TL:ColoredName(h.id) .. state .. GREY ..
            "  " .. (who or "") .. (rate and string.format(" %.0f%%", rate) or "") .. "|r" .. off }
    end
    if (hidden or 0) > 0 then
        -- above the "... and n more" line of a long list
        table.insert(rows, math.min(#rows + 1, MAX_LINES - 1), { text = GREY .. "+ " .. hidden ..
            " not shown: you have better (Options in /tl)|r" })
    end
    return rows
end

function Alerts.ShowInstancePopup(instanceName, hits, hidden)
    local f = GetPopup()
    f.tabs:Hide() -- the short dungeon pop-up has no slot tabs; Pin turns it into the overview with tabs
    Render(f, "|cff33ff99TierList|r - " .. #hits .. " of your items drop in " .. instanceName, InstanceRows(hits, hidden))
    f.left = 25
    f:SetAlpha(1)
    f:Show()
end

-- The instance the character is in (canonical name as in the item data), or nil.
local function CurrentInstance()
    if not Plain(IsInInstance()) then
        return nil
    end
    local name = Plain((GetInstanceInfo()))
    if not name then
        return nil
    end
    return (TL.InstanceAlias and TL.InstanceAlias[name:lower()]) or name
end

-- The list items of this character that drop in an instance: one row per item; a main-spec list beats an
-- offspec one, then the first (active) list. Main spec first, then by tier.
-- 0.25.0: a list where the character has better items does not count; second result = items left out that way.
local function InstanceHits(canon)
    local hits, seen, worse = {}, {}, {}
    for _, list in ipairs(TL:ListsForChar()) do
        local off = TL:IsOffspec(list)
        local index = TL.db.settings.hideWorse and TL:OwnedIndex(list)
        for id, e in pairs(list.items) do
            local h = seen[id]
            if (not h or (h.offspec and not off)) and TL:SourceZone(id) == canon and not TL:IsEquipped(id) then
                if index and TL:BetterOwned(list, id, index) then
                    worse[id] = true
                else
                    if not h then
                        h = { id = id }
                        seen[id] = h
                        hits[#hits + 1] = h
                    end
                    h.entry, h.list, h.offspec = e, list, off
                end
            end
        end
    end
    local hidden = 0
    for id in pairs(worse) do
        hidden = hidden + (seen[id] and 0 or 1)
    end
    table.sort(hits, function(a, b)
        if a.offspec ~= b.offspec then
            return not a.offspec
        end
        local ra, rb = TL.TIER_RANK[a.entry.tier] or 9, TL.TIER_RANK[b.entry.tier] or 9
        if ra ~= rb then
            return ra < rb
        end
        return a.id < b.id
    end)
    return hits, hidden
end
Alerts.InstanceHits = InstanceHits

-- Next upgrades of a list for a level: per slot the best item that is not worn and usable now (two for rings /
-- trinkets), and the best one that becomes usable within SOON_LEVELS levels if it beats that. A worn item
-- ends the slot: everything ranked below it is no upgrade.
function Overview.Upgrades(list, level)
    local now, soon = {}, {}
    for _, slot in ipairs(TL.SLOTS) do
        if #slot.inv > 0 then
            local want, got, nextUp = #slot.inv, 0, nil
            for _, row in ipairs(TL:SlotItems(list, slot.key)) do
                local id = row.id
                if TL:IsEquipped(id) then
                    got = got + 1
                else
                    local d = TL.ItemDB and TL.ItemDB[id]
                    local req = d and d[3] or 1
                    if req <= level then
                        now[#now + 1] = { id = id, e = row.e, slot = slot }
                        got = got + 1
                    elseif req <= level + SOON_LEVELS and not nextUp then
                        nextUp = { id = id, e = row.e, slot = slot, req = req }
                    end
                end
                if got >= want then
                    break
                end
            end
            if nextUp then
                soon[#soon + 1] = nextUp
            end
        end
    end
    table.sort(soon, function(a, b)
        if a.req ~= b.req then
            return a.req < b.req
        end
        return a.slot.index < b.slot.index
    end)
    return now, soon
end

local function UpgradeRows(list, level)
    local now, soon = Overview.Upgrades(list, level)
    local rows = {}
    local function row(u, prefix)
        local o = TL:Owned(u.id)
        local state = o and (GREEN .. " (" .. TL.OwnedWhere(o, true) .. " - put it on)|r") or ""
        rows[#rows + 1] = { id = u.id, text = prefix .. GREY .. u.slot.label .. ":|r " .. TL.TierText(u.e.tier) .. " " ..
            TL:ColoredName(u.id) .. state .. GREY .. "  " .. TL:SourceBase(u.id) .. "|r" }
    end
    for _, u in ipairs(now) do
        row(u, "")
    end
    if #now == 0 then
        rows[#rows + 1] = { text = GREY .. "Nothing on this list to get at level " .. level .. " - you wear the best of it.|r" }
    end
    if #soon > 0 then
        rows[#rows + 1] = { text = "|cffffd100Coming up:|r" }
        for _, u in ipairs(soon) do
            row(u, YELLOW .. "L" .. u.req .. "|r ")
        end
    end
    return rows
end

function Overview.IsOn()
    return TL.db and TL.db.window and TL.db.window.overview and true or false
end

function Overview.Refresh()
    if not Overview.IsOn() then
        return
    end
    local f = GetPopup()
    SetPinned(f, true)
    local list = TL:GetActiveList()
    if not (list and TL:UsesList(list)) then
        list = TL:ListsForChar()[1]
    end
    local level = TL:PlayerLevel() or 60
    local tab = TL.db.window.overviewTab or "NOW"
    if tab ~= "NOW" and not TL.SLOT_BY_KEY[tab] then
        tab = "NOW"
    end
    UpdateTabStrip(f, list, level, tab)
    if tab ~= "NOW" then
        local slot = TL.SLOT_BY_KEY[tab]
        if list then
            local rows = Overview.SlotRows(list, slot, level)
            Render(f, "|cff33ff99TierList|r - " .. slot.label .. GREY .. "  (" .. TL:ListName(list, GREY) .. GREY .. ")|r", rows)
        else
            Render(f, "|cff33ff99TierList|r - " .. slot.label, { { text = GREY .. "No list for this character yet - open /tl.|r" } })
        end
        f:Show()
        return
    end
    local canon = CurrentInstance()
    local hits, hidden
    if canon then
        hits, hidden = InstanceHits(canon)
    end
    if hits and #hits > 0 then
        Render(f, "|cff33ff99TierList|r - " .. #hits .. " of your items drop in " .. canon, InstanceRows(hits, hidden))
    elseif list then
        Render(f, "|cff33ff99TierList|r - " .. TL:ListName(list) .. ": level " .. level, UpgradeRows(list, level))
    else
        Render(f, "|cff33ff99TierList|r - overview", { { text = GREY .. "No list for this character yet - open /tl.|r" } })
    end
    f:Show()
end

-- Every item of one slot on the list, best first: level needed (red while too high), tier, name, whether the
-- character wears / has it, and where it comes from.
function Overview.SlotRows(list, slot, level)
    local rows = {}
    for _, row in ipairs(TL:SlotItems(list, slot.key)) do
        local id = row.id
        local d = TL.ItemDB and TL.ItemDB[id]
        local req = d and d[3]
        local o = TL:Owned(id)
        local state = ""
        if o then
            state = GREEN .. " (" .. (o.equipped and "worn" or TL.OwnedWhere(o, true)) .. ")|r"
        end
        local lvl = (req and req > 1) and (((req > level) and RED or GREY) .. "L" .. req .. "|r ") or ""
        rows[#rows + 1] = { id = id, text = lvl .. TL.TierText(row.e.tier) .. " " .. TL:ColoredName(id) .. state ..
            GREY .. "  " .. TL:SourceBase(id) .. "|r" }
    end
    if #rows == 0 then
        rows[1] = { text = GREY .. "No " .. slot.label .. " items on this list.|r" }
    end
    return rows
end

local queued
function Overview.Queue()
    if queued or not Overview.IsOn() then
        return
    end
    queued = true
    C_Timer.After(0.2, function()
        queued = false
        TL.Safe("overview", Overview.Refresh)
    end)
end

function Overview.Set(on)
    TL.db.window.overview = on and true or nil
    local f = GetPopup()
    if on then
        Overview.Refresh()
    else
        SetPinned(f, false)
        f:Hide()
    end
    if TL.UI and TL.UI.UpdateOverviewButton then
        TL.UI:UpdateOverviewButton()
    end
end

function Overview.Toggle()
    Overview.Set(not (Overview.IsOn() and popup and popup:IsShown()))
end

function TierList_ToggleOverview()
    if TL.db then
        Overview.Toggle()
    end
end

local lastInstance
local function CheckInstance()
    if Overview.IsOn() then
        lastInstance = CurrentInstance()
        Overview.Refresh()  -- switches between the instance's drops and the upgrades
        return
    end
    if not TL.db or not TL.db.settings.popup then
        return
    end
    local canon = CurrentInstance()
    if not canon then
        lastInstance = nil
        return
    end
    if canon == lastInstance then
        return
    end
    lastInstance = canon
    local hits, hidden = InstanceHits(canon)
    if #hits == 0 then
        return
    end
    Alerts.ShowInstancePopup(canon, hits, hidden)
end

TL:On("PLAYER_ENTERING_WORLD", function()
    C_Timer.After(2, function() TL.Safe("instance", CheckInstance) end)
end)
TL:On("ZONE_CHANGED_NEW_AREA", function()
    C_Timer.After(1, function() TL.Safe("instance", CheckInstance) end)
end)
-- the overview follows level, gear, bags and list changes (TL:Changed queues it too)
TL:On("PLAYER_LEVEL_UP", function() Overview.Queue() end)
TL:On("PLAYER_EQUIPMENT_CHANGED", function() Overview.Queue() end)
TL:On("BAG_UPDATE_DELAYED", function() Overview.Queue() end)

-- ---------------------------------------------------------------------------
-- Test
-- ---------------------------------------------------------------------------
function Alerts:Test()
    local list = TL:GetActiveList()
    if not list then
        TL.Print("no active list.")
        return
    end
    local pick
    for _, slot in ipairs(TL.SLOTS) do
        for _, row in ipairs(TL:SlotItems(list, slot.key)) do
            if not TL:IsEquipped(row.id) then
                pick = row
                break
            end
        end
        if pick then
            break
        end
    end
    if not pick then
        TL.Print("every item on " .. TL:ListName(list) .. " is already equipped.")
        return
    end
    local up, wornId = TL:UpgradeInfo(list, pick.id)
    Alerts.ShowBanner(pick.id, { list = list, entry = pick.e, upgrade = up, wornId = wornId, isActive = true }, "(test)")
end
