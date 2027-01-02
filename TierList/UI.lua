-- TierList window: one row per gear slot, items sorted S > A > B > C, plus search, import/export
-- and list management. No character model, just a list.
local _, TL = ...
local UI = {}
TL.UI = UI

local WIDTH, HEIGHT = 660, 600
local ROW_H, HEAD_H, HINT_H = 34, 24, 26
local GREY, GREEN, YELLOW = "|cff9d9d9d", "|cff40ff40", "|cffffd100"
local Skin = TL.Skin

UI.addTier = "S"
UI.scope = "list"
UI.query = ""
UI.rows = {}
UI.lastShown = {} -- class -> list id, for the class buttons

-- ---------------------------------------------------------------------------
-- Widget helpers
-- ---------------------------------------------------------------------------
local function SetTex(tex, ...)
    for i = 1, select("#", ...) do
        local path = select(i, ...)
        local ok, res = pcall(tex.SetTexture, tex, path)
        if ok and res ~= false then
            return
        end
    end
end

local function Btn(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, h or 22)
    b:SetText(text)
    Skin.Apply("Button", b)
    return b
end

local function Input(parent, w)
    local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    eb:SetSize(w, 20)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    Skin.Apply("EditBox", eb)
    return eb
end

-- A checkbox's label with a clear gap to the box. UICheckButtonTemplate puts its text 2 px inside the
-- button's right edge, and EllesmereUI draws the box 4 px inset, so it looked glued to the box (0.9.2).
local LABEL_GAP = 6
local function PlaceLabel(cb, label)
    label:ClearAllPoints()
    label:SetPoint("LEFT", cb, "RIGHT", LABEL_GAP, 0)
    return label
end
UI.PlaceLabel = PlaceLabel

local function Check(parent, text)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    Skin.Apply("Checkbox", cb)
    cb.label = cb.Text or cb.text
    if not cb.label then
        cb.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Skin.Apply("Font", cb.label)
    end
    PlaceLabel(cb, cb.label)
    cb.label:SetText(text or "")
    return cb
end

local function Placeholder(eb, text)
    local ph = eb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", eb, "LEFT", 2, 0)
    ph:SetPoint("RIGHT", eb, "RIGHT", -4, 0)
    ph:SetJustifyH("LEFT")
    ph:SetText(text)
    Skin.Apply("Font", ph)
    local function update()
        if eb:GetText() == "" and not eb:HasFocus() then
            ph:Show()
        else
            ph:Hide()
        end
    end
    eb:HookScript("OnTextChanged", update)
    eb:HookScript("OnEditFocusGained", update)
    eb:HookScript("OnEditFocusLost", update)
    update()
    eb.placeholder = ph
end

local function Label(parent, text, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    Skin.Apply("Font", fs)
    return fs
end

local function TierButton(parent, size)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size, size)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("CENTER", 0, 0)
    Skin.Apply("Font", b.text)
    Skin.Apply("Highlight", b, 0.15)
    function b:SetTier(t, dim, selected)
        local c = TL.TIER_RGB[t or ""] or { 0.35, 0.35, 0.35 }
        self:SetBackdropColor(c[1], c[2], c[3], dim and 0.25 or 0.9)
        if selected then
            self:SetBackdropBorderColor(1, 1, 1, 1)
        else
            self:SetBackdropBorderColor(0, 0, 0, 0.9)
        end
        self.text:SetText(t or "-")
        self.text:SetTextColor(1, 1, 1, dim and 0.6 or 1)
    end
    return b
end

local function IconButton(parent, size, ...)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    SetTex(t, ...)
    b.tex = t
    Skin.Apply("Highlight", b, 0.12)
    return b
end

local function Tip(frame, title, text)
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(title, 1, 1, 1)
        if text then
            GameTooltip:AddLine(text, nil, nil, nil, true)
        end
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- 0.18.3: smooth mouse-wheel scrolling. Blizzard's scroll frame jumps half the visible height per
-- wheel notch (about 6 rows of the list at once). Now each notch moves SCROLL_STEP pixels and the
-- list glides there; quick notches add up, so fast scrolling still gets far.
local SCROLL_STEP = ROW_H * 2 -- pixels per wheel notch
local SCROLL_SPEED = 14 -- how fast the list catches up (share of the way per second)

local function SmoothScroll(sf)
    local sb = sf.ScrollBar or (sf.GetName and sf:GetName() and _G[sf:GetName() .. "ScrollBar"])
    if sb then
        sb.scrollStep = SCROLL_STEP -- the arrow buttons step the same way
    end
    local target, last
    local function set(v)
        if sb and sb.SetValue then
            sb:SetValue(v) -- the template's way: the bar moves the frame and stays in step
        else
            sf:SetVerticalScroll(v)
        end
        last = sf:GetVerticalScroll()
    end
    local function stop(self)
        target, last = nil, nil
        self:SetScript("OnUpdate", nil)
    end
    local function glide(self, elapsed)
        local cur = self:GetVerticalScroll()
        -- moved by something else (scroll bar dragged, list rebuilt): let that win
        if not target or (last and math.abs(cur - last) > 1) then
            return stop(self)
        end
        target = math.min(target, self:GetVerticalScrollRange())
        local d = target - cur
        if math.abs(d) < 1.5 then
            set(target)
            return stop(self)
        end
        local move = d * math.min(1, (elapsed or 0) * SCROLL_SPEED)
        if math.abs(move) < 1 then
            move = d > 0 and 1 or -1 -- always at least a pixel, so it never stalls
        end
        set(cur + move)
    end
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = self:GetVerticalScrollRange()
        if max <= 0 then
            return
        end
        local from = target or self:GetVerticalScroll()
        target = math.max(0, math.min(max, from - delta * SCROLL_STEP))
        last = self:GetVerticalScroll()
        self:SetScript("OnUpdate", glide)
    end)
end

local function MultiLineBox(parent, w, h)
    local holder = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    holder:SetSize(w, h)
    Skin.Apply("Panel", holder, { inset = true })
    local sf = CreateFrame("ScrollFrame", nil, holder, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -26, 6)
    Skin.Apply("ScrollBar", sf.ScrollBar)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(GameFontHighlightSmall)
    eb:SetWidth(w - 36)
    eb:SetHeight(h - 12)
    eb:SetMaxLetters(0)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnTextChanged", function() sf:UpdateScrollChildRect() end)
    eb:SetScript("OnCursorChanged", function(_, _, y, _, ch)
        local top = -y
        local scroll = sf:GetVerticalScroll()
        local height = sf:GetHeight()
        if top < scroll then
            sf:SetVerticalScroll(top)
        elseif top + ch > scroll + height then
            sf:SetVerticalScroll(math.max(0, top + ch - height))
        end
    end)
    sf:SetScrollChild(eb)
    holder:EnableMouse(true)
    holder:SetScript("OnMouseDown", function() eb:SetFocus() end)
    holder.edit = eb
    holder.scroll = sf
    return holder
end

local function Dialog(name, w, h, title)
    local f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(w, h)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local t = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then
        t:SetPoint("TOP", 0, -5)
    end
    t:SetText(title)
    f.titleText = t
    Skin.Apply("Shell", f)
    if not f.TitleText then
        Skin.Apply("Font", t)
    end
    tinsert(UISpecialFrames, name)
    f:Hide()
    return f
end

-- the helpers for the other UI files (Talents.lua)
UI.Btn, UI.Label, UI.Tip, UI.Dialog = Btn, Label, Tip, Dialog

-- ---------------------------------------------------------------------------
-- Small popup menu
-- ---------------------------------------------------------------------------
local menu
-- text starts after the 14 px box / check with about 9 px air (was 1 px before 0.9.2)
local MENU_TEXT_X = 26
local function MenuButton(i)
    local b = menu.buttons[i]
    if b then
        return b
    end
    b = CreateFrame("Button", nil, menu)
    b:SetHeight(18)
    Skin.Apply("Highlight", b, 0.08)
    -- entry.current (e.g. the list shown in the window): accent tint behind the row, since the text
    -- itself may carry a class colour
    b.cur = b:CreateTexture(nil, "BACKGROUND")
    b.cur:SetAllPoints()
    b.cur:Hide()
    b.check = b:CreateTexture(nil, "ARTWORK")
    b.check:SetSize(14, 14)
    b.check:SetPoint("LEFT", 3, 0)
    SetTex(b.check, "Interface\\Buttons\\UI-CheckBox-Check")
    b.check:SetDesaturated(true) -- tinted with the accent colour in ShowMenu
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", MENU_TEXT_X, 0)
    b.text:SetJustifyH("LEFT")
    Skin.Apply("Font", b.text)
    -- entries with a toggle get their own small check box on the left: the box toggles (menu stays
    -- open), the rest of the row runs entry.func as usual
    local box = CreateFrame("Button", nil, b)
    box:SetSize(16, 16)
    box:SetPoint("LEFT", 2, 0)
    box.border = box:CreateTexture(nil, "BACKGROUND")
    box.border:SetSize(14, 14)
    box.border:SetPoint("CENTER")
    box.border:SetColorTexture(0.55, 0.55, 0.55, 0.9)
    box.fill = box:CreateTexture(nil, "BORDER")
    box.fill:SetSize(12, 12)
    box.fill:SetPoint("CENTER")
    box.fill:SetColorTexture(0.06, 0.06, 0.06, 1)
    box.check = box:CreateTexture(nil, "ARTWORK")
    box.check:SetSize(16, 16)
    box.check:SetPoint("CENTER")
    SetTex(box.check, "Interface\\Buttons\\UI-CheckBox-Check")
    box.check:SetDesaturated(true)
    box:SetScript("OnClick", function(self)
        local entry = b.entry
        if entry and entry.toggle then
            TL.Safe("menu", entry.toggle)
        end
    end)
    box:SetScript("OnEnter", function(self)
        local entry = b.entry
        if entry and entry.toggleTip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(entry.toggleTip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b.box = box
    -- entry.tip(tooltip): details on hover, so the row itself can stay short (List menu, 0.9.2)
    b:SetScript("OnEnter", function(self)
        local entry = self.entry
        if entry and entry.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            TL.Safe("menu tip", entry.tip, GameTooltip)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        local entry = self.entry
        if not entry or entry.isTitle or entry.disabled then
            return
        end
        if not entry.keepOpen then
            menu:Hide()
        end
        if entry.func then
            TL.Safe("menu", entry.func)
        end
    end)
    menu.buttons[i] = b
    return b
end

function UI:ShowMenu(anchor, entries)
    if not menu then
        menu = CreateFrame("Frame", "TierListMenu", UIParent, "BackdropTemplate")
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        Skin.Apply("Panel", menu)
        menu:EnableMouse(true)
        menu.buttons = {}
        menu:SetScript("OnEvent", function(self)
            if self:IsShown() and not self:IsMouseOver() then
                self:Hide()
            end
        end)
        menu:SetScript("OnHide", function(self)
            self.hiddenAt = GetTime()
        end)
        pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN")
        tinsert(UISpecialFrames, "TierListMenu")
    end
    -- a click on the same button that just closed the menu should not reopen it
    if menu.anchor == anchor and menu.hiddenAt and GetTime() - menu.hiddenAt < 0.15 then
        return
    end
    menu.anchor = anchor
    local width = 120
    for i, entry in ipairs(entries) do
        local b = MenuButton(i)
        b.entry = entry
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 18)
        b:SetPoint("RIGHT", menu, "RIGHT", -6, 0)
        b.text:SetText(entry.text or "")
        b.check:SetVertexColor(Skin.Accent())
        local cr, cg, cb = Skin.Accent()
        b.cur:SetColorTexture(cr, cg, cb, 0.22)
        b.cur:SetShown(entry.current and not entry.isTitle and true or false)
        if entry.isTitle then
            b.text:SetTextColor(Skin.Accent())
            b:Disable()
        else
            if entry.disabled then
                b:Disable()
                b.text:SetTextColor(0.5, 0.5, 0.5)
            else
                b:Enable()
                if entry.current then
                    b.text:SetTextColor(Skin.Accent())
                else
                    b.text:SetTextColor(1, 1, 1)
                end
            end
        end
        b.box:SetShown(entry.toggle ~= nil)
        if entry.toggle then
            b.check:Hide()
            b.box.check:SetVertexColor(Skin.Accent())
            b.box.check:SetShown(entry.checked and true or false)
        else
            b.check:SetShown(entry.checked and true or false)
        end
        b:Show()
        width = math.max(width, b.text:GetStringWidth() + MENU_TEXT_X + 16)
    end
    for i = #entries + 1, #menu.buttons do
        menu.buttons[i]:Hide()
    end
    menu:SetSize(width, 12 + #entries * 18)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    menu:Show()
end

-- ---------------------------------------------------------------------------
-- Links: shift-click puts items into our boxes
-- ---------------------------------------------------------------------------
local function TakeLink(text)
    if type(text) ~= "string" then
        return
    end
    if UI.addBox and UI.addBox:HasFocus() then
        UI.addBox:Insert(text)
    elseif UI.importBox and UI.importBox.edit:HasFocus() then
        UI.importBox.edit:Insert(text .. "\n")
    elseif UI.search and UI.search:HasFocus() then
        local name = text:match("|h%[(.-)%]|h")
        if name then
            UI.search:SetText(name)
        end
    end
end

function UI.HookLinks()
    if UI.linksHooked then
        return
    end
    UI.linksHooked = true
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        hooksecurefunc(ChatFrameUtil, "InsertLink", function(text) TL.Safe("links", TakeLink, text) end)
    elseif ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink", function(text) TL.Safe("links", TakeLink, text) end)
    end
end

local function InsertChatLink(link)
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        return ChatFrameUtil.InsertLink(link)
    elseif ChatEdit_InsertLink then
        return ChatEdit_InsertLink(link)
    end
end

-- Item on the cursor (dragged from bags or the character sheet)
UI.InsertChatLink = InsertChatLink
UI.SmoothScroll = SmoothScroll

local function CursorItem()
    local kind, id, link = GetCursorInfo()
    if kind == "item" then
        return tonumber(id) or TL.ItemIDFromLink(link)
    end
end

local function DropOnto(slotKey)
    local id = CursorItem()
    if not id then
        return
    end
    ClearCursor()
    local list = TL:GetActiveList()
    if not list then
        TL.Print("create a list first.")
        return
    end
    local override
    -- one-handers can be listed under Off Hand by dropping them on that slot
    if slotKey == "OFFHAND" and TL:EquipLoc(id) == "INVTYPE_WEAPON" then
        override = "OFFHAND"
    end
    local res = TL:AddItem(list, id, UI.addTier, override)
    TL.Print((res == "added" and "added " or "moved ") .. TL:ColoredName(id) .. " as " .. TL.TierText(UI.addTier) .. ".")
    TL:Changed()
end

-- ---------------------------------------------------------------------------
-- Main window
-- ---------------------------------------------------------------------------
function UI:Create()
    if self.frame then
        return self.frame
    end
    local f = CreateFrame("Frame", "TierListFrame", UIParent, "BasicFrameTemplateWithInset")
    self.frame = f
    f:SetSize(WIDTH, HEIGHT)
    local pos = TL.db.window.main
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        f:SetPoint("CENTER")
    end
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        TL.db.window.main = { p, rp, x, y }
    end)
    f:SetScript("OnShow", function() UI:Refresh() end)
    tinsert(UISpecialFrames, "TierListFrame")
    Skin.Apply("Shell", f)
    local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then
        title:SetPoint("TOP", 0, -5)
        Skin.Apply("Font", title)
    end
    title:SetText("TierList " .. GREY .. TL.VERSION .. "|r")

    -- Overview (0.14.0): the dungeon pop-up on demand, pinned - stays open while you level
    local ovBtn = Btn(f, "Overview", 84, 18)
    ovBtn:SetPoint("TOPLEFT", 8, -3)
    local lvl = f.GetFrameLevel and f:GetFrameLevel()
    if lvl then
        ovBtn:SetFrameLevel(lvl + 5) -- above the title bar art
    end
    ovBtn:SetScript("OnClick", function() TierList_ToggleOverview() end)
    Tip(ovBtn, "Overview", "A small panel that stays open until you switch it off (also after /reload): in a dungeon " ..
        "the items of your list that drop there, everywhere else your next upgrades for your level and the ones " ..
        "coming up. Also: middle-click the minimap button, /tl overview, or a key binding.")
    self.overviewBtn = ovBtn

    -- Shopping list for enchants (0.26.0, Shop.lua)
    local shopBtn = Btn(f, "Shopping list", 116, 18)
    shopBtn:SetPoint("LEFT", ovBtn, "RIGHT", 4, 0)
    if lvl then
        shopBtn:SetFrameLevel(lvl + 5)
    end
    shopBtn:SetScript("OnClick", function() TL.Shop.Toggle() end)
    Tip(shopBtn, "Shopping list", "The enchants you picked, with their recipes and all materials added up. Click an " ..
        "enchant next to a slot name to put it on the list. Also: /tl shop.")
    self.shopBtn = shopBtn
    self:UpdateShopButton()

    local lv = CreateFrame("Frame", nil, f)
    lv:SetAllPoints(f)
    self.listView = lv

    -- row 1 (0.22.0): a class icon each, the list's info, and the two menus. The List menu is gone: a click on a
    -- class shows its builds as buttons right below.
    self.classBtns = {}
    for i, class in ipairs(TL.CLASS_ORDER) do
        local b = CreateFrame("Button", nil, lv)
        b:SetSize(26, 26)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 30, -28)
        b.edge = b:CreateTexture(nil, "BACKGROUND")
        b.edge:SetAllPoints()
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        TL.SetClassIcon(b.icon, class)
        Skin.Apply("Highlight", b, 0.2)
        b.class = class
        b:SetScript("OnClick", function() UI:PickClass(class) end)
        Tip(b, TL.ClassText(class), "Show the lists for this class.")
        self.classBtns[i] = b
    end
    local optBtn = Btn(lv, "Options", 76)
    optBtn:SetPoint("TOPRIGHT", -16, -30)
    optBtn:SetScript("OnClick", function(self) UI:ShowOptionsMenu(self) end)
    local manageBtn = Btn(lv, "Lists", 60)
    manageBtn:SetPoint("RIGHT", optBtn, "LEFT", -4, 0)
    manageBtn:SetScript("OnClick", function(self) UI:ShowManageMenu(self) end)
    Tip(manageBtn, "Lists", "Make a new list, edit or delete the shown one, import and export.")
    self.manageBtn = manageBtn

    -- row 2: a button per build of the class, made and placed in UpdatePicker (wraps into more lines)
    self.buildBtns = {}

    -- row 3: phases, search, scope; it moves down when the builds need more lines
    local row3 = CreateFrame("Frame", nil, lv)
    row3:SetHeight(22)
    self.row3 = row3
    local scopeAll = Btn(lv, "All items", 84)
    scopeAll:SetPoint("RIGHT", row3, "RIGHT", 0, 0)
    local scopeList = Btn(lv, "This list", 84)
    scopeList:SetPoint("RIGHT", scopeAll, "LEFT", -4, 0)
    local search = CreateFrame("EditBox", nil, lv, "SearchBoxTemplate")
    search:SetSize(250, 20)
    search:SetAutoFocus(false)
    Skin.Apply("EditBox", search)
    if search.Instructions then
        -- one line, whatever the width of the box: the text used to break into a second one (0.22.0)
        search.Instructions:SetText("Search name, ID, boss, zone")
        search.Instructions:SetWordWrap(false)
        if search.Instructions.SetMaxLines then
            search.Instructions:SetMaxLines(1)
        end
    end
    search:HookScript("OnTextChanged", function(self)
        UI.query = self:GetText() or ""
        UI.showWorse = nil -- each search starts with the setting again
        UI:Refresh()
    end)
    self.search = search
    scopeList:SetScript("OnClick", function()
        UI.scope = "list"
        UI:Refresh()
    end)
    Tip(scopeList, "Search this list", "Filter the items of the shown list.")
    scopeAll:SetScript("OnClick", function()
        UI.scope = "all"
        UI:Refresh()
        search:SetFocus()
    end)
    Tip(scopeAll, "Search all items", "Search every WoW Forever item TierList knows, then add it with + (uses the tier picked at the bottom).")
    self.scopeList, self.scopeAll = scopeList, scopeAll
    -- Pre-Raid / Raid (0.20.0), level bands of a leveling list: only for a build that has them
    self.phaseBtns = {}
    for i = 1, 4 do
        local b = Btn(lv, "", 60)
        b:SetPoint("LEFT", i == 1 and row3 or self.phaseBtns[i - 1], i == 1 and "LEFT" or "RIGHT", i == 1 and 0 or 2, 0)
        b:SetScript("OnClick", function(self)
            local l = self.listId and TL:GetList(self.listId)
            if l then
                TL:SetPhase(l)
            end
        end)
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(self:GetText() or "Phase", 1, 1, 1)
            GameTooltip:AddLine(self.listId and "Switches this build between its lists. If your character uses the build, " ..
                "tooltips, alerts and the dungeon pop-up follow the phase you pick here."
                or (self.source or "This source") .. " has no such list for this build.", nil, nil, nil, true)
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        self.phaseBtns[i] = b
    end
    -- where the ready-made builds come from (0.24.0), right of the phases
    self.sourceBtns = {}
    for i, s in ipairs(TL.SOURCES) do
        local b = Btn(lv, s.label, 24 + 6 * #s.label)
        b.source = s.key
        b:SetScript("OnClick", function() TL:SetSource(s.key) end)
        Tip(b, s.label, (s.key == "wowhead" and "Lists from Wowhead's class guides, each written by a player of that class: ranked by experience, with more " ..
            "alternatives. " or "Lists from MythicSim: every item simulated, sorted by how much DPS or HPS it costs you. ") ..
            "Switches to the same build and phase from this source. If your character uses the build, tooltips, alerts and " ..
            "the dungeon pop-up follow.")
        self.sourceBtns[i] = b
    end
    -- list info between the class icons and the menus (0.18.2): two lines that never wrap - "80 items - Mage" and the
    -- head of the build ("Level 60 Arcane/Fire Mage"), cut with "..." when too long. The long build
    -- texts of the ready-made lists used to wrap over the buttons and the first slot rows.
    -- Hovering shows the whole build and the list details.
    local infoBox = CreateFrame("Frame", nil, lv)
    infoBox:SetPoint("LEFT", self.classBtns[#self.classBtns], "RIGHT", 10, 0)
    infoBox:SetPoint("RIGHT", manageBtn, "LEFT", -10, 0)
    infoBox:SetHeight(26)
    infoBox:EnableMouse(true)
    local function OneLine(fs)
        fs:SetJustifyH("RIGHT")
        fs:SetWordWrap(false)
        if fs.SetMaxLines then
            fs:SetMaxLines(1)
        end
        return fs
    end
    local info = OneLine(Label(infoBox, "", "GameFontDisableSmall"))
    local info2 = OneLine(Label(infoBox, "", "GameFontDisableSmall"))
    info2:SetPoint("BOTTOMLEFT", 0, 0)
    info2:SetPoint("BOTTOMRIGHT", 0, 0)
    infoBox:SetScript("OnEnter", function(self)
        local l = TL:GetActiveList()
        if l then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            UI.ListTip(l)(GameTooltip)
            GameTooltip:Show()
        end
    end)
    infoBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.info, self.info2, self.infoBox = info, info2, infoBox

    -- list area
    local sf = CreateFrame("ScrollFrame", "TierListScroll", lv, "UIPanelScrollFrameTemplate")
    sf:SetPoint("BOTTOMRIGHT", -32, 48) -- the top edge follows the build rows, see UpdatePicker
    Skin.Apply("ScrollBar", sf.ScrollBar or _G.TierListScrollScrollBar)
    SmoothScroll(sf)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(WIDTH - 44, 10)
    sf:SetScrollChild(content)
    self.scroll, self.content = sf, content
    content:EnableMouse(true)
    content:SetScript("OnReceiveDrag", function() DropOnto(nil) end)
    content:SetScript("OnMouseUp", function() DropOnto(nil) end)

    -- bottom: add bar
    local addBox = Input(lv, 270)
    addBox:SetPoint("BOTTOMLEFT", 22, 16)
    Placeholder(addBox, "Item link, ID or name (Shift-click / drag an item)")
    addBox:SetScript("OnEnterPressed", function(self)
        if TL:AddFromText(self:GetText(), UI.addTier) then
            self:SetText("")
        end
    end)
    addBox:SetScript("OnReceiveDrag", function(self)
        local id = CursorItem()
        if id then
            ClearCursor()
            self:SetText(tostring(id))
            TL:AddFromText(tostring(id), UI.addTier)
            self:SetText("")
        end
    end)
    self.addBox = addBox
    local tierLabel = Label(lv, "Tier", "GameFontNormalSmall")
    tierLabel:SetPoint("LEFT", addBox, "RIGHT", 10, 0)
    self.tierPick = {}
    local prev = tierLabel
    for _, t in ipairs(TL.TIERS) do
        local b = TierButton(lv, 22)
        b:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        b:SetScript("OnClick", function()
            UI.addTier = t
            UI:UpdateTierPick()
        end)
        Tip(b, "Add as " .. t, "New items go into this tier. Also used by + in the search and by drag and drop.")
        self.tierPick[t] = b
        prev = b
    end
    local addBtn = Btn(lv, "Add", 56)
    addBtn:SetPoint("LEFT", prev, "RIGHT", 8, 0)
    addBtn:SetScript("OnClick", function()
        if TL:AddFromText(addBox:GetText(), UI.addTier) then
            addBox:SetText("")
        end
        addBox:ClearFocus()
    end)
    -- does the shown list count for this character? (0.9.1: showing a list no longer decides that)
    local use = CreateFrame("CheckButton", nil, lv, "UICheckButtonTemplate")
    use:SetSize(22, 22)
    use:SetPoint("LEFT", addBtn, "RIGHT", 12, 0)
    Skin.Apply("Checkbox", use)
    use.label = PlaceLabel(use, use.Text or use.text or use:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    Skin.Apply("Font", use.label)
    use:SetScript("OnClick", function(self)
        local list = TL:GetActiveList()
        if list then
            TL:SetListUsed(list, self:GetChecked())
        end
    end)
    use:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Use this list for " .. TL:CharLabel(TL.charKey), 1, 1, 1)
        GameTooltip:AddLine("Ticked: its items show in tooltips, the NEED banner and the dungeon pop-up for this character. " ..
            "Unticked: you can still look at it and edit it. Builds your character uses have a check mark on their button.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    use:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.useCheck = use
    Tip(addBox, "Add an item", "Type a name, ID or item link, or Shift-click / drag an item here. Right-click a row in the list for tier, move, copy and remove.")
    self:UpdateTierPick()
    f:Hide()
    return f
end

local CHECK_ICON = "|TInterface\\Buttons\\UI-CheckBox-Check:16:16:0:0|t"
local BUILD_TOP, BUILD_LINE = 60, 25

-- Class icons, build buttons and phase buttons for the shown list (0.22.0)
function UI:UpdatePicker(list)
    local class = list and list.class or self.class or TL.playerClass
    self.class = class
    if list and list.class then
        self.lastShown[class] = list.id
    end
    -- a list of the other source was opened from somewhere else (another character, a menu, /tl use): follow it
    local set = TL:SetOf(list)
    if set and set.source then
        TL.db.window.source = set.source
    end
    local r, g, bl = Skin.Accent()
    for _, b in ipairs(self.classBtns) do
        local on = b.class == class
        b.icon:SetAlpha(on and 1 or 0.55)
        b.edge:SetColorTexture(on and r or 0, on and g or 0, on and bl or 0, 1)
    end
    local x, line = 0, 0
    local width = WIDTH - 30
    local builds = TL:Builds(class)
    for i, build in ipairs(builds) do
        local b = self.buildBtns[i]
        if not b then
            b = Btn(self.listView, "", 60)
            b:SetScript("OnClick", function(self)
                if self.build then
                    TL:ShowBuild(self.build)
                end
            end)
            b:HookScript("OnEnter", function(self)
                if self.build then
                    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
                    UI.ListTip(TL:BuildPhase(self.build))(GameTooltip)
                    GameTooltip:Show()
                end
            end)
            b:HookScript("OnLeave", function() GameTooltip:Hide() end)
            self.buildBtns[i] = b
        end
        b.build = build
        local used = TL:BuildUsed(build) ~= nil
        b:SetText((used and (CHECK_ICON .. " ") or "") .. build.label)
        local fs = b.GetFontString and b:GetFontString()
        local tw = fs and fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or (6 * #build.label + (used and 20 or 0))
        local w = math.min(math.max(math.ceil(tw) + 20, 54), width)
        if x > 0 and x + w > width then
            x, line = 0, line + 1
        end
        b:SetWidth(w)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", self.listView, "TOPLEFT", 14 + x, -BUILD_TOP - line * BUILD_LINE)
        x = x + w + 4
        if list and TL:BuildHas(build, list) then
            b:LockHighlight()
        else
            b:UnlockHighlight()
        end
        b:Show()
    end
    for i = #builds + 1, #self.buildBtns do
        self.buildBtns[i]:Hide()
        self.buildBtns[i].build = nil
    end
    local top = BUILD_TOP + (line + 1) * BUILD_LINE + 3
    -- 0.23.0: the build's talents in a line of their own; its tree takes the place of the gear list
    local tree
    top, tree = TL.Talents.Update(list, top)
    self.scroll:SetShown(not tree)
    self.search:SetShown(not tree)
    self.scopeList:SetShown(not tree)
    self.scopeAll:SetShown(not tree)
    self.row3:ClearAllPoints()
    self.row3:SetPoint("TOPLEFT", self.listView, "TOPLEFT", 14, -top)
    self.row3:SetPoint("TOPRIGHT", self.listView, "TOPRIGHT", -16, -top)
    self.scroll:SetPoint("TOPLEFT", self.listView, "TOPLEFT", 12, -top - 28)

    local phases = TL:PhaseLists(list) or {}
    -- 0.24.1: MythicSim has no raid lists for healers. Both buttons stay where they are, the missing one is grey;
    -- they used to vanish when switching the source.
    local sourceLabel
    if set and set.source then
        local have = {}
        for _, p in ipairs(TL:SetPhases(set)) do
            have[p.label] = p
        end
        phases = { have["Pre-Raid"] or { label = "Pre-Raid" }, have["Raid"] or { label = "Raid" } }
        for _, s in ipairs(TL.SOURCES) do
            sourceLabel = s.key == set.source and s.label or sourceLabel
        end
    end
    local last
    for i, b in ipairs(self.phaseBtns) do
        local p = phases[i]
        b:SetShown(p ~= nil and not tree)
        b.listId = p and p.list and p.list.id
        b.source = sourceLabel
        if p then
            b:SetAlpha(p.list and 1 or 0.4)
            b:SetText(p.label)
            b:SetWidth(24 + 6 * #p.label)
            if p.list and p.list == list then
                b:LockHighlight()
            else
                b:UnlockHighlight()
            end
            last = b
        end
    end
    -- leveling lists are TierList's own, there is nothing to switch
    for i, b in ipairs(self.sourceBtns) do
        -- (TL.Wowhead is missing after an update with /reload: new files need a restart of the game)
        b:SetShown(TL.Wowhead ~= nil and not tree and not (set and set.leveling))
        b:ClearAllPoints()
        b:SetPoint("LEFT", last or self.row3, last and "RIGHT" or "LEFT", last and (i == 1 and 14 or 2) or 0, 0)
        if b.source == TL:Source() then
            b:LockHighlight()
        else
            b:UnlockHighlight()
        end
        if b:IsShown() then
            last = b
        end
    end
    self.search:ClearAllPoints()
    self.search:SetPoint("LEFT", last or self.row3, last and "RIGHT" or "LEFT", last and 14 or 6, 0)
    self.search:SetPoint("RIGHT", self.scopeList, "LEFT", -8, 0)
end

-- A click on a class icon: the list of that class you looked at last, else the build your character uses, else the
-- one of its talent tree, else the first
function UI:PickClass(class)
    local last = self.lastShown[class] and TL:GetList(self.lastShown[class])
    local build = TL:DefaultBuild(class)
    if last and last.class == class then
        TL:SetActiveList(TL:InSource(last, TL:Source()).id) -- the source picked last stays
    elseif build then
        TL:SetActiveList(TL:BuildPhase(build).id)
    else
        TL.Print("no lists for " .. TL.ClassText(class) .. ". Make one with Lists > New list.")
    end
end

function UI:UpdateTierPick()
    for t, b in pairs(self.tierPick or {}) do
        b:SetTier(t, t ~= self.addTier, t == self.addTier)
    end
end

function UI:Show()
    self:Create():Show()
end

function UI:Toggle()
    local f = self:Create()
    if f:IsShown() then
        f:Hide()
    else
        f:Show()
    end
end

-- ---------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------
local function RowOnEnter(self)
    local d = self.data
    if not d or not d.id then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. d.id)
    local detail = TL:SourceDetail(d.id)
    if detail and detail ~= "" then
        GameTooltip:AddLine(detail, 0.75, 0.75, 0.75, true)
    end
    -- the guide's note on this item (EP, enchant, ...): only here, item tooltips stay short (0.11.0)
    local note = TL:EntryNote(d.list, d.id, d.e)
    if note then
        GameTooltip:AddLine(note, 0.5, 0.75, 1, true)
    end
    if d.better then
        GameTooltip:AddLine("You have better: " .. TL:ColoredName(d.better), 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function RowOnClick(self, button)
    local d = self.data
    if not d then
        return
    end
    if d.type == "header" then
        if d.hint then
            if d.worse then
                UI.showWorse = not UI.showWorse or nil
                UI:Refresh()
            end
            return
        end
        if button == "LeftButton" and not CursorItem() then
            local key = d.listId .. ":" .. d.slot.key
            TL.db.collapsed[key] = not TL.db.collapsed[key] or nil
            UI:Refresh()
        else
            DropOnto(d.slot.key)
        end
        return
    end
    if not d.id then
        return
    end
    if CursorItem() then
        DropOnto(nil)
        return
    end
    if button == "RightButton" then
        UI:ShowItemMenu(self, d)
        return
    end
    local link = TL:ItemLink(d.id)
    if IsModifiedClick("CHATLINK") then
        InsertChatLink(link)
    elseif IsModifiedClick("DRESSUP") and DressUpItemLink then
        DressUpItemLink(link)
    end
end

-- One enchant at a slot header; pick(list, slotKey) returns the entry it shows (best or cheaper).
local function EnchantButton(r, pick)
    local b = CreateFrame("Button", nil, r)
    b:SetHeight(HEAD_H - 4)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(14, 14)
    b.icon:SetPoint("LEFT", 0, 0)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
    b.text:SetWordWrap(false)
    Skin.Apply("Font", b.text)
    local function entry()
        local d = r.data
        return d and d.list and d.slot and pick(d.list, d.slot.key), d
    end
    b:SetScript("OnEnter", function(self)
        local e, d = entry()
        if e then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            TL.Safe("enchant tooltip", TL.Enchant.Tooltip, GameTooltip, d.list, d.slot.key, e)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(_, button)
        local e = entry()
        if not e then
            return
        end
        if IsModifiedClick("CHATLINK") then
            InsertChatLink(TL.Enchant.Link(e))
        elseif button == "RightButton" then
            TL.Enchant.Search(e[1])
        else
            TL.Shop.Add(e)
        end
    end)
    return b
end

local function CreateRow(content)
    local r = CreateFrame("Button", nil, content)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Skin.Apply("Highlight", r, 0.05)
    r:SetScript("OnEnter", RowOnEnter)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", RowOnClick)
    r:SetScript("OnReceiveDrag", function(self)
        DropOnto(self.data and self.data.type == "header" and self.data.slot.key or nil)
    end)

    -- header parts
    r.toggle = r:CreateTexture(nil, "ARTWORK")
    r.toggle:SetSize(14, 14)
    r.toggle:SetPoint("LEFT", 4, 0)
    r.headText = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.headText:SetPoint("LEFT", r.toggle, "RIGHT", 6, 0)
    r.headText:SetJustifyH("LEFT")
    -- enchants of the slot on ready-made lists: the guide's best (0.9.3) and, after a coin and "cheaper:",
    -- its cheaper option (0.9.4). Hover = the enchant, click = shopping list (0.26.0), right-click = AH search, shift-click = link.
    r.ench = EnchantButton(r, TL.Enchant.Best)
    r.ench:SetPoint("LEFT", r.headText, "RIGHT", 14, 0)
    r.cheap = EnchantButton(r, TL.Enchant.Cheap)
    r.cheap:SetPoint("LEFT", r.ench, "RIGHT", 12, 0)
    r.wornText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.wornText:SetPoint("RIGHT", -6, 0)
    r.wornText:SetPoint("LEFT", r.headText, "RIGHT", 10, 0)
    r.wornText:SetJustifyH("RIGHT")
    r.wornText:SetWordWrap(false)
    r.hintText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.hintText:SetPoint("LEFT", 6, 0)
    r.hintText:SetPoint("RIGHT", -6, 0)
    r.hintText:SetJustifyH("LEFT")
    r.rule = r:CreateTexture(nil, "BACKGROUND")
    r.rule:SetHeight(1)
    r.rule:SetPoint("BOTTOMLEFT", 0, 0)
    r.rule:SetPoint("BOTTOMRIGHT", 0, 0)

    -- item parts
    r.place = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.place:SetPoint("LEFT", 2, 0)
    r.place:SetWidth(26)
    r.place:SetJustifyH("RIGHT")
    r.tierBtn = TierButton(r, 24)
    r.tierBtn:SetPoint("LEFT", 32, 0)
    r.tierBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.tierBtn:SetScript("OnClick", function(self, button)
        local d = self:GetParent().data
        UI:TierClick(d, button)
    end)
    r.tierBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Tier", 1, 1, 1)
        GameTooltip:AddLine("Left-click: lower tier (S > A > B > C > S)\nRight-click: higher tier", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    r.tierBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the icon sits in its own frame so a skin's icon border hides together with it on header rows
    r.iconFrame = CreateFrame("Frame", nil, r)
    r.iconFrame:SetSize(26, 26)
    r.iconFrame:SetPoint("LEFT", r.tierBtn, "RIGHT", 6, 0)
    r.icon = r.iconFrame:CreateTexture(nil, "ARTWORK")
    r.icon:SetAllPoints()
    Skin.Apply("Icon", r.icon, r.iconFrame)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 7, 1)
    r.name:SetPoint("RIGHT", r, "RIGHT", -150, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.source = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.source:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 7, 0)
    r.source:SetPoint("RIGHT", r, "RIGHT", -64, 0)
    r.source:SetJustifyH("LEFT")
    r.source:SetWordWrap(false)
    r.state = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.state:SetPoint("TOPRIGHT", r, "TOPRIGHT", -64, -4)
    r.state:SetJustifyH("RIGHT")

    r.up = IconButton(r, 16, "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up", "Interface\\Buttons\\Arrow-Up-Up")
    r.up:SetPoint("RIGHT", -42, 0)
    r.up:SetScript("OnClick", function(self) UI:Move(self:GetParent().data, -1) end)
    r.down = IconButton(r, 16, "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up", "Interface\\Buttons\\Arrow-Down-Up")
    r.down:SetPoint("RIGHT", -22, 0)
    r.down:SetScript("OnClick", function(self) UI:Move(self:GetParent().data, 1) end)
    r.del = IconButton(r, 16, "Interface\\Buttons\\UI-GroupLoot-Pass-Up", "Interface\\Buttons\\UI-StopButton")
    r.del:SetPoint("RIGHT", -2, 0)
    r.del:SetScript("OnClick", function(self) UI:Remove(self:GetParent().data) end)
    Tip(r.del, "Remove", "Removes the item from this list. /tl undo brings it back.")
    r.add = IconButton(r, 18, "Interface\\Buttons\\UI-PlusButton-Up")
    r.add:SetPoint("RIGHT", -2, 0)
    r.add:SetScript("OnClick", function(self) UI:AddFromSearch(self:GetParent().data) end)
    Tip(r.add, "Add to list", "Adds the item to the active list with the tier picked at the bottom.")
    for _, k in ipairs({ "headText", "wornText", "hintText", "place", "name", "source", "state" }) do
        Skin.Apply("Font", r[k])
    end
    return r
end

local HEADER_PARTS = { "toggle", "headText", "ench", "cheap", "wornText", "hintText", "rule" }

local function ItemIcon(id)
    local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    if id and fn then
        local ok, icon = pcall(fn, id)
        return ok and icon or nil
    end
end
local ITEM_PARTS = { "place", "tierBtn", "iconFrame", "name", "source", "state", "up", "down", "del", "add" }

local function ShowParts(r, parts, show)
    for _, k in ipairs(parts) do
        r[k]:SetShown(show)
    end
end

local function WornText(list, slot)
    local parts = {}
    for _, inv in ipairs(slot.inv) do
        local id = TL.equipped and TL.equipped[inv]
        if id then
            local e = TL:Entry(list, id)
            parts[#parts + 1] = TL:ColoredName(id) .. " " .. (e and TL.TierText(e.tier) or GREY .. "(not listed)|r")
        end
    end
    if #parts == 0 then
        return ""
    end
    return GREY .. "worn:|r " .. table.concat(parts, GREY .. ", |r")
end

function UI:SetHeader(r, d)
    ShowParts(r, ITEM_PARTS, false)
    ShowParts(r, HEADER_PARTS, true)
    r:SetHeight(HEAD_H)
    if d.hint then
        r.toggle:Hide()
        r.rule:Hide()
        r.headText:Hide()
        r.ench:Hide()
        r.cheap:Hide()
        r.wornText:Hide()
        r.hintText:SetText(d.text)
        return
    end
    r.hintText:Hide()
    local ar, ag, ab = Skin.Accent()
    r.headText:SetTextColor(ar, ag, ab)
    r.rule:SetColorTexture(ar, ag, ab, 0.35)
    SetTex(r.toggle, d.collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
    local count = d.count > 0 and (GREY .. " (" .. d.count .. ")|r") or (GREY .. "  - drop an item here|r")
    r.headText:SetText(d.slot.label .. count)
    r.wornText:SetText(WornText(d.list, d.slot))
    -- the guide's enchant for this slot sits between the slot name and "worn:"
    local best = d.list and TL.Enchant.Best(d.list, d.slot.key)
    r.wornText:ClearAllPoints()
    r.wornText:SetPoint("RIGHT", -6, 0)
    local cheap = best and TL.Enchant.Cheap(d.list, d.slot.key)
    if best then
        r.ench.text:SetText(TL.Enchant.COLOR .. TL.Enchant.Label(best) .. "|r")
        r.ench.icon:SetTexture(ItemIcon(TL.Enchant.ItemOf(best)) or "Interface\\Icons\\Trade_Engraving")
        r.ench:SetWidth(18 + r.ench.text:GetStringWidth())
        r.ench:Show()
    else
        r.ench:Hide()
    end
    if cheap then
        -- coin + "cheaper:" so it reads as the budget pick, not a second enchant on the same slot
        r.cheap.text:SetText(GREY .. "cheaper:|r " .. TL.Enchant.CHEAP_COLOR .. TL.Enchant.Label(cheap) .. "|r")
        r.cheap.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
        r.cheap:SetWidth(18 + r.cheap.text:GetStringWidth())
        r.cheap:Show()
    else
        r.cheap:Hide()
    end
    r.wornText:SetPoint("LEFT", cheap and r.cheap or best and r.ench or r.headText, "RIGHT", 10, 0)
end

function UI:SetItem(r, d)
    ShowParts(r, HEADER_PARTS, false)
    ShowParts(r, ITEM_PARTS, true)
    r:SetHeight(ROW_H)
    local id = d.id
    local name, quality, icon, _, reqLevel, ilvl, subType = TL:ItemBasics(id)
    r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    r.name:SetText(TL:QualityHex(quality) .. (name or ("item " .. id)) .. "|r")
    local e = d.e
    if e then
        r.tierBtn:SetTier(e.tier, false, false)
    else
        r.tierBtn:SetTier(nil, true, false)
    end
    local owned = TL:Owned(id)
    local stateText = ""
    -- 0.25.0: greyed out while the character has better ones
    local dim = d.better and not (owned and owned.equipped) and 0.45 or 1
    r.icon:SetAlpha(dim)
    r.name:SetAlpha(dim)
    r.source:SetAlpha(dim)
    if owned and owned.equipped then
        stateText = GREEN .. "equipped|r"
    elseif owned then
        stateText = YELLOW .. "in " .. TL.OwnedWhere(owned, true) .. "|r"
    elseif d.better then
        stateText = GREY .. "have better|r"
    elseif d.search and e then
        stateText = GREY .. "in list|r"
    end
    r.state:SetText(stateText)
    if d.search then
        r.place:SetText("")
        local slotKey = TL:DefaultSlotKey(id)
        local slot = TL.SLOT_BY_KEY[slotKey]
        local bits = { slot and slot.label or "" }
        if subType and subType ~= "" and subType ~= "Miscellaneous" then
            bits[#bits + 1] = subType
        end
        if ilvl then
            bits[#bits + 1] = "ilvl " .. ilvl
        end
        if reqLevel and reqLevel > 1 then
            bits[#bits + 1] = "req " .. reqLevel
        end
        r.source:SetText(table.concat(bits, " - ") .. GREY .. "  |  " .. TL:SourceShort(id) .. "|r")
        r.up:Hide()
        r.down:Hide()
        r.del:Hide()
        r.add:Show()
    elseif not e then
        -- worn, but not on the list: nothing to move or remove, + adds it
        r.place:SetText("")
        r.source:SetText("not on this list" .. GREY .. "  |  " .. TL:SourceShort(id) .. "|r")
        r.up:Hide()
        r.down:Hide()
        r.del:Hide()
        r.add:Show()
    else
        r.place:SetText("#" .. (d.place or "?"))
        r.source:SetText(TL:SourceShort(id))
        r.add:Hide()
        r.up:SetShown(not d.first)
        r.down:SetShown(not d.last)
    end
end

-- 0.25.1: what the character has for a slot, next to the search hits: listed pieces (worn, bags, bank) in list
-- order, and before them worn ones the list does not know. `items` = every row of the slot, `shown` = the hits.
local function WithOwn(list, slot, items, shown)
    if list.class and list.class ~= TL.playerClass then
        return shown
    end
    local out, hit = {}, {}
    for _, row in ipairs(shown) do
        hit[row.id] = true
    end
    for _, inv in ipairs(slot.inv) do
        local id = TL.equipped and TL.equipped[inv]
        if id and not TL:Entry(list, id) then
            out[#out + 1] = { id = id, own = true }
        end
    end
    for _, row in ipairs(items) do
        if hit[row.id] then
            out[#out + 1] = row
        elseif TL:Owned(row.id) then
            row.own = true
            out[#out + 1] = row
        end
    end
    return out
end

function UI:BuildRows()
    local rows = {}
    local list = TL:GetActiveList()
    local q = TL.Trim(self.query):lower()
    local index = TL:OwnedIndex(list)
    if self.scope == "all" then
        if q == "" then
            rows[1] = { type = "header", hint = true, text = "Type a name or item ID above to search every item TierList knows." }
            return rows
        end
        for _, id in ipairs(TL:SearchAll(q, 120)) do
            rows[#rows + 1] = { type = "item", id = id, e = list and TL:Entry(list, id), search = true,
                better = list and TL:BetterOwned(list, id, index) }
        end
        if #rows == 0 then
            rows[1] = { type = "header", hint = true, text = "Nothing found. Item IDs always work: type the number." }
        end
        return rows
    end
    if not list then
        rows[1] = { type = "header", hint = true, text = "No list yet. Pick a build above, or make your own with Lists > New list." }
        return rows
    end
    local worse = 0 -- search hits the character has better items for
    for _, slot in ipairs(TL.SLOTS) do
        local items = TL:SlotItems(list, slot.key)
        local shown = {}
        local hits = 0 -- hidden ones too
        for i, row in ipairs(items) do
            row.place = i
            row.better = TL:BetterOwned(list, row.id, index)
            if q == "" then
                shown[#shown + 1] = row
            else
                local name = (TL:ItemBasics(row.id) or ""):lower()
                local src = TL:SourceShort(row.id):lower()
                if name:find(q, 1, true) or src:find(q, 1, true) or tostring(row.id) == q
                    or slot.label:lower():find(q, 1, true) then
                    local hide = row.better and TL.db.settings.hideWorse and not TL:IsEquipped(row.id)
                    worse = worse + (hide and 1 or 0)
                    hits = hits + 1
                    if not hide or self.showWorse then
                        shown[#shown + 1] = row
                    end
                end
            end
        end
        if hits > 0 then
            shown = WithOwn(list, slot, items, shown)
        end
        local showHeader = (#shown > 0) or (q == "" and slot.key ~= "OTHER")
        if showHeader then
            local key = list.id .. ":" .. slot.key
            local collapsed = q == "" and TL.db.collapsed[key]
            rows[#rows + 1] = { type = "header", slot = slot, count = #items, collapsed = collapsed, list = list, listId = list.id }
            if not collapsed then
                for i, row in ipairs(shown) do
                    rows[#rows + 1] = {
                        type = "item", id = row.id, e = row.e, place = row.place, list = list, better = row.better, own = row.own,
                        first = (row.place == 1), last = (row.place == #items),
                    }
                end
            end
        end
    end
    if worse > 0 then
        local what = worse == 1 and "1 item" or (worse .. " items")
        table.insert(rows, 1, { type = "header", hint = true, worse = worse, text = self.showWorse
            and ("|cffffd100Click here to hide " .. what .. " again|r" .. GREY .. " - you have better.|r")
            or (GREY .. what .. " hidden, you have better. |r|cffffd100Click here to show " .. (worse == 1 and "it" or "them") .. ".|r") })
    elseif q ~= "" and #rows == 0 then
        rows[1] = { type = "header", hint = true, text = "Nothing in this list matches. Try \"All items\"." }
    end
    return rows
end

function UI:Refresh()
    self:UpdateOverviewButton()
    local f = self.frame
    if not f or not f:IsShown() then
        return
    end
    local list = TL:GetActiveList()
    self:UpdatePicker(list)
    if self.useCheck then
        local used = TL:UsesList(list)
        self.useCheck:SetChecked(used)
        self.useCheck:SetShown(list ~= nil)
        self.useCheck.label:SetText((used and "" or GREY) .. "Use for " .. TL:CharLabel(TL.charKey) .. (used and "" or "|r"))
    end
    if self.scope == "all" then
        self.scopeAll:LockHighlight()
        self.scopeList:UnlockHighlight()
    else
        self.scopeList:LockHighlight()
        self.scopeAll:UnlockHighlight()
    end
    if list then
        local cls = list.class and TL.ClassText(list.class) or "any class"
        local short = TL.ShortBuild(list.build)
        self.info:SetText(TL:CountItems(list) .. " items - " .. cls)
        self.info2:SetText(short)
        -- one line sits in the middle of the search row, two lines fill it top and bottom
        self.info:ClearAllPoints()
        if short ~= "" then
            self.info:SetPoint("TOPLEFT", self.infoBox, "TOPLEFT", 0, 0)
            self.info:SetPoint("TOPRIGHT", self.infoBox, "TOPRIGHT", 0, 0)
        else
            self.info:SetPoint("LEFT", self.infoBox, "LEFT", 0, 0)
            self.info:SetPoint("RIGHT", self.infoBox, "RIGHT", 0, 0)
        end
    else
        self.info:SetText("")
        self.info2:SetText("")
    end
    local data = self:BuildRows()
    local y = 0
    local width = self.content:GetWidth()
    for i, d in ipairs(data) do
        local r = self.rows[i]
        if not r then
            r = CreateRow(self.content)
            self.rows[i] = r
        end
        r.data = d
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -y)
        r:SetWidth(width)
        if d.type == "header" then
            self:SetHeader(r, d)
            if d.hint then
                r:SetHeight(HINT_H)
            end
        else
            self:SetItem(r, d)
        end
        r:Show()
        y = y + r:GetHeight()
    end
    for i = #data + 1, #self.rows do
        self.rows[i]:Hide()
        self.rows[i].data = nil
    end
    self.content:SetHeight(math.max(y, 10))
end

-- ---------------------------------------------------------------------------
-- Row actions
-- ---------------------------------------------------------------------------
local NEXT_TIER = { S = "A", A = "B", B = "C", C = "S" }
local PREV_TIER = { S = "C", A = "S", B = "A", C = "B" }

function UI:TierClick(d, button)
    if not d or not d.id then
        return
    end
    local list = TL:GetActiveList()
    if not list then
        return
    end
    local e = list.items[d.id]
    if not e then
        TL:AddItem(list, d.id, self.addTier)
    else
        TL:AddItem(list, d.id, (button == "RightButton" and PREV_TIER or NEXT_TIER)[e.tier] or "S")
    end
    TL:Changed()
end

function UI:Move(d, delta)
    local list = TL:GetActiveList()
    if list and d and d.id then
        TL:MoveItem(list, d.id, delta)
        TL:Changed()
    end
end

function UI:Remove(d)
    local list = TL:GetActiveList()
    if list and d and d.id then
        TL:RemoveItem(list, d.id)
        TL.Print("removed " .. TL:ColoredName(d.id) .. " from " .. TL:ListName(list) .. ". |cffffd100/tl undo|r brings it back.")
        TL:Changed()
    end
end

function UI:AddFromSearch(d)
    local list = TL:GetActiveList()
    if not list then
        TL.Print("create a list first (New).")
        return
    end
    if d and d.id then
        TL:AddItem(list, d.id, self.addTier)
        TL.Print("added " .. TL:ColoredName(d.id) .. " as " .. TL.TierText(self.addTier) .. " to " .. TL:ListName(list) .. ".")
        TL:Changed()
    end
end

function UI:ShowItemMenu(anchor, d)
    local list = TL:GetActiveList()
    if not list then
        return
    end
    local id = d.id
    local e = list.items[id]
    local entries = { { text = TL:ColoredName(id), isTitle = true } }
    for _, t in ipairs(TL.TIERS) do
        entries[#entries + 1] = {
            text = (e and "Tier " or "Add as ") .. TL.TierText(t), checked = e and e.tier == t,
            func = function()
                TL:AddItem(list, id, t)
                TL:Changed()
            end,
        }
    end
    if e then
        entries[#entries + 1] = { text = "Move up", func = function() UI:Move(d, -1) end }
        entries[#entries + 1] = { text = "Move down", func = function() UI:Move(d, 1) end }
        local loc = TL:EquipLoc(id)
        if loc == "INVTYPE_WEAPON" then
            local cur = TL:SlotKeyFor(id, e)
            local other = cur == "OFFHAND" and "MAINHAND" or "OFFHAND"
            entries[#entries + 1] = {
                text = "Show under " .. TL.SLOT_BY_KEY[other].label,
                func = function()
                    TL:SetItemSlot(list, id, other)
                    TL:Changed()
                end,
            }
        end
        for _, other in ipairs(TL:SortedLists()) do
            -- 0.21.0: not every list there is - own lists, lists a character uses and guides of this class
            if other.id ~= list.id and (not other.seedId or next(other.chars)
                or (other.class == list.class and not TL.IsGuide(other))) then
                entries[#entries + 1] = {
                    text = "Copy to " .. TL:ListName(other) .. (other.items[id] and (" (is " .. TL.TierText(other.items[id].tier) .. ")") or ""),
                    func = function()
                        TL:AddItem(other, id, e.tier, e.slot)
                        TL.Print("copied " .. TL:ColoredName(id) .. " to " .. TL:ListName(other) .. " as " .. TL.TierText(e.tier) .. ".")
                    end,
                }
            end
        end
        entries[#entries + 1] = { text = "|cffff5555Remove|r", func = function() UI:Remove(d) end }
    end
    self:ShowMenu(anchor, entries)
end

-- Hover tooltip of a list (build button, info text, minimap menu): everything the short name leaves out.
function UI.ListTip(l)
    return function(tt)
        local me = TL:CharLabel(TL.charKey)
        tt:SetText(TL:ListName(l, "|cffffffff"), 1, 1, 1)
        tt:AddLine((l.class and (TL.ClassText(l.class) .. " list") or "List for any class") ..
            ", " .. TL:CountItems(l) .. " items", 1, 1, 1)
        if l.build and l.build ~= "" then
            tt:AddLine(l.build, 0.8, 0.8, 0.8, true)
        end
        local str, class, from = TL.Talents.Of(l)
        if str then
            local _, points = TL.Talents.Parse(str, class)
            tt:AddLine("Talents: " .. TL.Talents.Text(class, points) .. (from and (" (" .. from .. "'s build)") or ""), 1, 1, 1)
        end
        if l.spec then
            local role = ""
            if TL:UsesList(l) then
                role = TL:IsOffspec(l) and " |cff59a6ff- offspec for " .. me .. " now (Greed)|r"
                    or " |cff40ff40- main spec for " .. me .. " now|r"
            end
            tt:AddLine("Spec: " .. TL.Spec.Label(l.spec) .. role, 1, 1, 1, true)
        end
        local keys = {}
        for key in pairs(l.chars) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a, b) return TL:CharLabel(a) < TL:CharLabel(b) end)
        local names = {}
        for i, key in ipairs(keys) do
            names[i] = TL:CharName(key)
        end
        tt:AddLine("Used by: " .. (#names > 0 and table.concat(names, ", ") or (GREY .. "nobody|r")), 1, 1, 1, true)
        if l.note and l.note ~= "" then
            tt:AddLine(l.note, 0.6, 0.6, 0.6, true)
        end
        if l == TL:GetActiveList() then
            tt:AddLine("Shown in the window", Skin.Accent())
        end
        if not TL:UsesList(l) then
            tt:AddLine("To use it for " .. me .. ": show it and tick \"Use for " .. me .. "\" at the bottom.", 0.6, 0.6, 0.6, true)
        end
    end
end

-- New / edit / import / export (0.22.0, four buttons before)
function UI:ShowManageMenu(anchor)
    local list = TL:GetActiveList()
    self:ShowMenu(anchor, {
        { text = "New list...", func = function() UI:ShowEdit(nil) end },
        { text = "Edit or delete " .. (list and TL:ListName(list) or "list") .. "...", disabled = not list,
          func = function() UI:ShowEdit(list) end },
        { text = "Import...", func = function() UI:ShowImport() end },
        { text = "Export...", disabled = not list, func = function() UI:ShowExport() end },
    })
end

function UI:ShowOptionsMenu(anchor)
    local s = TL.db.settings
    local function toggle(key)
        return function()
            s[key] = not s[key]
            UI:ShowOptionsMenu(anchor)
        end
    end
    self:ShowMenu(anchor, {
        { text = "Options", isTitle = true },
        { text = "Loot alerts (banner)", checked = s.alerts, func = toggle("alerts"), keepOpen = true },
        { text = "Sound on upgrades", checked = s.sound, func = toggle("sound"), keepOpen = true },
        { text = "Chat messages", checked = s.chat, func = toggle("chat"), keepOpen = true },
        { text = "Tooltip lines", checked = s.tooltip, func = toggle("tooltip"), keepOpen = true },
        { text = "Dungeon pop-up", checked = s.popup, func = toggle("popup"), keepOpen = true },
        { text = "Hide items worse than yours", checked = s.hideWorse, keepOpen = true,
          func = function()
              s.hideWorse = not s.hideWorse
              TL:Changed()
              UI:ShowOptionsMenu(anchor)
          end },
        { text = "Overview (stays open)", checked = TL.Alerts.Overview.IsOn(), keepOpen = true,
          func = function()
              TierList_ToggleOverview()
              UI:ShowOptionsMenu(anchor)
          end },
        { text = "Shopping list opens at the Auction House", checked = s.shopAuto, func = toggle("shopAuto"), keepOpen = true },
        { text = "Minimap button", checked = TL.MinimapButton and TL.MinimapButton:IsShown(), keepOpen = true,
          func = function()
              TL.MinimapButton:Toggle()
              UI:ShowOptionsMenu(anchor)
          end },
        { text = "Show a test alert", func = function() TL.Alerts:Test() end },
    })
end

-- Overview button text follows the state (0.14.0)
function UI:UpdateOverviewButton()
    if self.overviewBtn then
        self.overviewBtn:SetText(TL.Alerts.Overview.IsOn() and "Overview: on" or "Overview")
    end
end

function UI:UpdateShopButton()
    if self.shopBtn then
        local n = #TL.Shop.Items()
        self.shopBtn:SetText("Shopping list" .. (n > 0 and (" (" .. n .. ")") or ""))
    end
end

-- Right-click menu of the minimap button: switch list, main switches, hide the button.
function UI:ShowQuickMenu(anchor)
    local s = TL.db.settings
    local active = TL:GetActiveList()
    local entries = {
        { text = "TierList", isTitle = true },
        { text = "Open / close window", func = function() TierList_Toggle() end },
        { text = "Overview (stays open)", checked = TL.Alerts.Overview.IsOn(), func = function() TierList_ToggleOverview() end },
        { text = "Enchant shopping list", func = function() TL.Shop.Toggle() end },
        { text = "Lists", isTitle = true },
    }
    for _, l in ipairs(TL:ListsForChar()) do
        entries[#entries + 1] = {
            text = TL:ListName(l) .. GREY .. "  (" .. TL:CountItems(l) .. ")|r",
            tip = UI.ListTip(l),
            checked = (l == active),
            func = function()
                TL:SetActiveList(l.id)
                TL.Print("active list: " .. TL:ListName(l))
            end,
        }
    end
    entries[#entries + 1] = { text = "Options", isTitle = true }
    entries[#entries + 1] = {
        text = "Loot alerts (banner)", checked = s.alerts, keepOpen = true,
        func = function()
            s.alerts = not s.alerts
            UI:ShowQuickMenu(anchor)
        end,
    }
    entries[#entries + 1] = {
        text = "Sound on upgrades", checked = s.sound, keepOpen = true,
        func = function()
            s.sound = not s.sound
            UI:ShowQuickMenu(anchor)
        end,
    }
    entries[#entries + 1] = { text = GREY .. "Hide minimap button|r", func = function() TL.MinimapButton:Toggle() end }
    self:ShowMenu(anchor, entries)
end

-- ---------------------------------------------------------------------------
-- New / edit list dialog
-- ---------------------------------------------------------------------------
StaticPopupDialogs["TIERLIST_DELETE"] = {
    text = "Delete the list \"%s\"?",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(_, data)
        TL:DeleteList(data)
        if UI.edit then
            UI.edit:Hide()
        end
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}

function UI:ShowEdit(list)
    local f = self.edit
    if not f then
        f = Dialog("TierListEditDialog", 380, 440, "List")
        self.edit = f
        local y = -34
        local nameLabel = Label(f, "Name")
        nameLabel:SetPoint("TOPLEFT", 18, y)
        f.name = Input(f, 230)
        f.name:SetPoint("TOPLEFT", 120, y + 3)
        y = y - 30
        local buildLabel = Label(f, "Build / note")
        buildLabel:SetPoint("TOPLEFT", 18, y)
        f.build = Input(f, 230)
        f.build:SetPoint("TOPLEFT", 120, y + 3)
        y = y - 30
        local classLabel = Label(f, "Class")
        classLabel:SetPoint("TOPLEFT", 18, y)
        f.classBtn = Btn(f, "Any class", 140)
        f.classBtn:SetPoint("TOPLEFT", 114, y + 5)
        f.classBtn:SetScript("OnClick", function(self)
            local entries = { { text = "Any class", checked = f.class == nil, func = function()
                f.class = nil
                f.classTouched = true
                f.classBtn:SetText("Any class")
            end } }
            for _, c in ipairs(TL.CLASS_ORDER) do
                entries[#entries + 1] = { text = TL.ClassText(c), checked = f.class == c, func = function()
                    f.class = c
                    f.classTouched = true
                    f.classBtn:SetText(TL.ClassText(c))
                end }
            end
            UI:ShowMenu(self, entries)
        end)
        y = y - 30
        -- main spec / offspec: a tree makes the list main spec only while you are specced into it
        local specLabel = Label(f, "Spec")
        specLabel:SetPoint("TOPLEFT", 18, y)
        f.specBtn = Btn(f, "Any spec", 160)
        f.specBtn:SetPoint("TOPLEFT", 114, y + 5)
        f.specBtn:SetScript("OnClick", function(self)
            local function pick(key)
                return function()
                    f.spec = key
                    UI:UpdateEditSpec()
                end
            end
            local entries = {
                { text = "Any spec (always main spec)", checked = f.spec == nil or f.spec == "any", func = pick(nil) },
                { text = "Always offspec (never NEED)", checked = f.spec == "off", func = pick("off") },
            }
            local class = f.class or TL.playerClass
            entries[#entries + 1] = { text = "Main spec while specced:", isTitle = true }
            for _, k in ipairs(TL.Spec.Options(class)) do
                entries[#entries + 1] = { text = TL.Spec.Label(k), checked = f.spec == k, func = pick(k) }
            end
            UI:ShowMenu(self, entries)
        end)
        f.specHint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        f.specHint:SetPoint("TOPLEFT", 18, y - 20)
        f.specHint:SetPoint("RIGHT", -14, 0)
        f.specHint:SetJustifyH("LEFT")
        Skin.Apply("Font", f.specHint)
        y = y - 52
        local charLabel = Label(f, "Used by these characters")
        charLabel:SetPoint("TOPLEFT", 18, y)
        f.charY = y - 18
        f.checks = {}
        f.save = Btn(f, "Save", 90)
        f.save:SetPoint("BOTTOMRIGHT", -14, 14)
        f.cancel = Btn(f, "Cancel", 90)
        f.cancel:SetPoint("RIGHT", f.save, "LEFT", -6, 0)
        f.cancel:SetScript("OnClick", function() f:Hide() end)
        f.delete = Btn(f, "Delete list", 100)
        f.delete:SetPoint("BOTTOMLEFT", 14, 14)
        f.delete:SetScript("OnClick", function()
            if f.list then
                StaticPopup_Show("TIERLIST_DELETE", f.list.name, nil, f.list.id)
            end
        end)
        f.save:SetScript("OnClick", function() UI:SaveEdit() end)
        f.name:SetScript("OnEnterPressed", function() UI:SaveEdit() end)
        -- a new list takes the class its name names ("Feral Bear Druid"), until a class is picked by hand
        f.name:HookScript("OnTextChanged", function(self)
            if not f.list and not f.classTouched then
                f.class = TL.ClassFromName(self:GetText()) or TL.playerClass
                f.classBtn:SetText(f.class and TL.ClassText(f.class) or "Any class")
            end
        end)
    end
    f.list = list
    f.titleText:SetText(list and ("Edit list: " .. TL:ListName(list)) or "New list")
    f.name:SetText(list and list.name or "")
    f.build:SetText(list and list.build or "")
    f.class = list and list.class or (not list and TL.playerClass) or nil
    f.classTouched = false
    f.classBtn:SetText(f.class and TL.ClassText(f.class) or "Any class")
    f.spec = list and list.spec or nil
    self:UpdateEditSpec()
    f.delete:SetShown(list ~= nil)
    -- one checkbox per known character
    local keys = {}
    for key in pairs(TL.db.chars) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b) return TL:CharLabel(a) < TL:CharLabel(b) end)
    for _, cb in ipairs(f.checks) do
        cb:Hide()
    end
    for i, key in ipairs(keys) do
        if i > 12 then
            break
        end
        local cb = f.checks[i]
        if not cb then
            cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
            cb:SetSize(22, 22)
            Skin.Apply("Checkbox", cb)
            local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
            cb:SetPoint("TOPLEFT", 18 + col * 170, f.charY - row * 22)
            cb.label = PlaceLabel(cb, cb.Text or cb.text or cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
            f.checks[i] = cb
        end
        cb.key = key
        local c = TL.db.chars[key]
        cb.label:SetText(TL:CharName(key) .. (c and c.class and (GREY .. " (" .. (TL.CLASS_NAMES[c.class] or c.class) .. ")|r") or ""))
        if list then
            cb:SetChecked(list.chars[key] and true or false)
        else
            cb:SetChecked(key == TL.charKey)
        end
        cb:Show()
    end
    f:Show()
    f.name:SetFocus()
end

-- Spec button text + a line saying what it means right now.
function UI:UpdateEditSpec()
    local f = self.edit
    local s = f.spec
    f.specBtn:SetText(TL.Spec.Label(s))
    local cur = TL.Spec.Current()
    local text
    if s == "off" then
        text = "Items show \"Offspec - Greed\", never NEED."
    elseif not s or s == "any" then
        text = "Always main spec (NEED on upgrades)."
    elseif not cur then
        text = "Your talent tree is not known yet: counts as main spec."
    elseif TL.Spec.TreeOf(s) == cur then
        text = "You are " .. TL.Spec.Label(cur) .. " now: main spec."
    else
        text = "You are " .. TL.Spec.Label(cur) .. " now: offspec (Greed)."
    end
    f.specHint:SetText(text)
end

function UI:SaveEdit()
    local f = self.edit
    local name = TL.Trim(f.name:GetText())
    if name == "" then
        TL.Print("the list needs a name.")
        return
    end
    local list = f.list
    if not list then
        if not f.classTouched then
            f.class = TL.ClassFromName(name) or f.class -- same rule as while typing
        end
        list = TL:CreateList(name, f.class, TL.Trim(f.build:GetText()))
    end
    list.name = name
    list.build = TL.Trim(f.build:GetText())
    list.class = f.class
    list.spec = f.spec ~= "any" and f.spec or nil
    list.specSeeded = true
    list.modified = time()
    -- the boxes only say which characters use the list; what the window shows stays as it is
    for _, cb in ipairs(f.checks) do
        if cb:IsShown() and cb.key then
            list.chars[cb.key] = cb:GetChecked() and true or nil
            if cb:GetChecked() then
                TL:OnlyPhase(list, cb.key)
            end
        end
    end
    if not f.list or not TL:GetActiveList() then
        TL:SetActiveList(list.id) -- a new list is shown right away
    end
    f:Hide()
    TL:Changed()
end

-- ---------------------------------------------------------------------------
-- Import dialog
-- ---------------------------------------------------------------------------
function UI:ShowImport()
    local f = self.import
    if not f then
        f = Dialog("TierListImportDialog", 560, 500, "Import")
        self.import = f
        local help = Label(f, "Paste a TierList string, a wowsims export (JSON or .siml), a Sixty Upgrades \"Export Set\" JSON (wishlist = one tier lower), Wowhead links, item IDs or " ..
            "item names, one per line. Lines may start with S:, A:, B: or C: (or a line \"A\" switches the tier for the lines below). " ..
            "Shift-click items into the box works too.", "GameFontHighlightSmall")
        help:SetPoint("TOPLEFT", 16, -30)
        help:SetPoint("RIGHT", -16, 0)
        help:SetWordWrap(true)
        f.box = MultiLineBox(f, 528, 220)
        f.box:SetPoint("TOPLEFT", 16, -78)
        self.importBox = f.box
        local y = -308
        local tl = Label(f, "Tier for unmarked lines", "GameFontNormalSmall")
        tl:SetPoint("TOPLEFT", 18, y)
        f.tier = "S"
        f.tierBtns = {}
        local prev = tl
        for _, t in ipairs(TL.TIERS) do
            local b = TierButton(f, 20)
            b:SetPoint("LEFT", prev, "RIGHT", 4, 0)
            b:SetScript("OnClick", function()
                f.tier = t
                for tt, bb in pairs(f.tierBtns) do
                    bb:SetTier(tt, tt ~= t, tt == t)
                end
            end)
            f.tierBtns[t] = b
            prev = b
        end
        for tt, bb in pairs(f.tierBtns) do
            bb:SetTier(tt, tt ~= f.tier, tt == f.tier)
        end
        y = y - 28
        f.intoActive = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        f.intoActive:SetSize(22, 22)
        Skin.Apply("Checkbox", f.intoActive)
        f.intoActive:SetPoint("TOPLEFT", 14, y + 4)
        f.intoActiveText = PlaceLabel(f.intoActive, f.intoActive.Text or f.intoActive.text or Label(f.intoActive, "", "GameFontHighlightSmall"))
        f.asNew = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        f.asNew:SetSize(22, 22)
        Skin.Apply("Checkbox", f.asNew)
        f.asNew:SetPoint("TOPLEFT", 14, y - 18)
        local asNewText = PlaceLabel(f.asNew, f.asNew.Text or f.asNew.text or Label(f.asNew, "", "GameFontHighlightSmall"))
        asNewText:SetText("as a new list named")
        f.newName = Input(f, 200)
        f.newName:SetPoint("LEFT", f.asNew, "RIGHT", 140, 0)
        f.intoActive:SetScript("OnClick", function() f.intoActive:SetChecked(true); f.asNew:SetChecked(false) end)
        f.asNew:SetScript("OnClick", function() f.asNew:SetChecked(true); f.intoActive:SetChecked(false) end)
        f.newName:HookScript("OnEditFocusGained", function() f.asNew:SetChecked(true); f.intoActive:SetChecked(false) end)
        f.replace = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        f.replace:SetSize(22, 22)
        Skin.Apply("Checkbox", f.replace)
        f.replace:SetPoint("TOPLEFT", 14, y - 40)
        local replaceText = PlaceLabel(f.replace, f.replace.Text or f.replace.text or Label(f.replace, "", "GameFontHighlightSmall"))
        replaceText:SetText("empty that list first (replace instead of adding)")
        f.result = Label(f, "", "GameFontHighlightSmall")
        f.result:SetPoint("TOPLEFT", 18, y - 70)
        f.result:SetPoint("RIGHT", -16, 0)
        f.result:SetWordWrap(true)
        f.go = Btn(f, "Import", 100)
        f.go:SetPoint("BOTTOMRIGHT", -14, 14)
        f.go:SetScript("OnClick", function() UI:DoImport(false) end)
        f.preview = Btn(f, "Check", 90)
        f.preview:SetPoint("RIGHT", f.go, "LEFT", -6, 0)
        f.preview:SetScript("OnClick", function() UI:DoImport(true) end)
        Tip(f.preview, "Check", "Shows what would be imported without changing anything.")
        f.clear = Btn(f, "Clear", 80)
        f.clear:SetPoint("BOTTOMLEFT", 14, 14)
        f.clear:SetScript("OnClick", function()
            f.box.edit:SetText("")
            f.result:SetText("")
        end)
    end
    local list = TL:GetActiveList()
    f.intoActiveText:SetText("into the active list" .. (list and (" (" .. TL:ListName(list) .. ")") or " (none yet)"))
    f.intoActive:SetChecked(list ~= nil)
    f.asNew:SetChecked(list == nil)
    f.replace:SetChecked(false)
    f.result:SetText("")
    f:Show()
    f.box.edit:SetFocus()
end

function UI:DoImport(dryRun)
    local f = self.import
    local text = f.box.edit:GetText()
    if TL.Trim(text) == "" then
        f.result:SetText("|cffff5555Paste something first.|r")
        return
    end
    local res = TL.Import.Parse(text, f.tier)
    local counts = {}
    for _, it in ipairs(res.items) do
        counts[it.tier] = (counts[it.tier] or 0) + 1
    end
    local tierBits = {}
    for _, t in ipairs(TL.TIERS) do
        if counts[t] then
            tierBits[#tierBits + 1] = TL.TierText(t) .. " " .. counts[t]
        end
    end
    local msg = "Found " .. #res.items .. " items (" .. res.format .. ")" .. (#tierBits > 0 and (": " .. table.concat(tierBits, ", ")) or "") .. "."
    if #res.unknown > 0 then
        local shown = {}
        for i = 1, math.min(4, #res.unknown) do
            shown[i] = "\"" .. res.unknown[i]:sub(1, 50) .. "\""
        end
        msg = msg .. "\n|cffff9933Not recognised (" .. #res.unknown .. "):|r " .. table.concat(shown, ", ") .. (#res.unknown > 4 and " ..." or "")
    end
    if dryRun or #res.items == 0 then
        f.result:SetText(msg)
        if res.meta and res.meta.name and TL.Trim(f.newName:GetText()) == "" then
            f.newName:SetText(res.meta.name)
        end
        return
    end
    local list
    if f.asNew:GetChecked() or not TL:GetActiveList() then
        local name = TL.Trim(f.newName:GetText())
        if name == "" then
            name = (res.meta and res.meta.name) or "Imported"
        end
        list = TL:CreateList(name, res.meta and res.meta.class or TL.playerClass, res.meta and res.meta.build or "")
        if not list.class or list.class == TL.playerClass then
            list.chars[TL.charKey] = true -- an imported list of your own class counts for you right away
        end
        TL:SetActiveList(list.id)
    else
        list = TL:GetActiveList()
    end
    local c = TL.Import.Apply(res, list, f.replace:GetChecked())
    f.result:SetText(msg .. "\n" .. GREEN .. "Imported into " .. TL:ListName(list) .. GREEN .. ": " .. (c.added or 0) .. " new, " ..
        (c.changed or 0) .. " changed tier, " .. (c.same or 0) .. " already there.|r")
    TL:Changed()
end

-- ---------------------------------------------------------------------------
-- Export dialog
-- ---------------------------------------------------------------------------
function UI:ShowExport()
    local list = TL:GetActiveList()
    if not list then
        TL.Print("no active list to export.")
        return
    end
    local f = self.export
    if not f then
        f = Dialog("TierListExportDialog", 560, 400, "Export")
        self.export = f
        f.help = Label(f, "", "GameFontHighlightSmall")
        f.help:SetPoint("TOPLEFT", 16, -30)
        f.help:SetPoint("RIGHT", -16, 0)
        f.help:SetWordWrap(true)
        f.box = MultiLineBox(f, 528, 280)
        f.box:SetPoint("TOPLEFT", 16, -62)
        f.shareBtn = Btn(f, "Share string", 110)
        f.shareBtn:SetPoint("BOTTOMLEFT", 14, 14)
        f.textBtn = Btn(f, "Plain text", 100)
        f.textBtn:SetPoint("LEFT", f.shareBtn, "RIGHT", 6, 0)
        f.close = Btn(f, "Close", 90)
        f.close:SetPoint("BOTTOMRIGHT", -14, 14)
        f.close:SetScript("OnClick", function() f:Hide() end)
        f.shareBtn:SetScript("OnClick", function() UI:FillExport("share") end)
        f.textBtn:SetScript("OnClick", function() UI:FillExport("text") end)
        f.box.edit:SetScript("OnEscapePressed", function() f:Hide() end)
    end
    f:Show()
    self:FillExport("share")
end

function UI:FillExport(mode)
    local f = self.export
    local list = TL:GetActiveList()
    if not f or not list then
        return
    end
    f.titleText:SetText("Export: " .. TL:ListName(list))
    local text
    if mode == "text" then
        text = TL.Import.PlainText(list)
        f.help:SetText("Readable list with tiers and item IDs. It can be imported again as it is. Press Ctrl+C to copy.")
        f.textBtn:LockHighlight()
        f.shareBtn:UnlockHighlight()
    else
        text = TL.Import.ShareString(list)
        f.help:SetText("One line with the whole list. Press Ctrl+C to copy; friends paste it into /tl import.")
        f.shareBtn:LockHighlight()
        f.textBtn:UnlockHighlight()
    end
    f.box.edit:SetText(text)
    f.box.edit:SetFocus()
    f.box.edit:HighlightText()
end

-- EllesmereUI accent/theme changed: recolour headers.
Skin.OnLooksChanged(function()
    if UI.frame and UI.frame:IsShown() then
        UI:Refresh()
    end
end)
