-- Shopping list for enchants (0.26.0): click an enchant at a slot header and it goes on the list. The window
-- shows every recipe and the materials of all of them added up, and stays open while you shop.
-- One list for the whole account: an alt can buy for your main.
local _, TL = ...
local Shop = {}
TL.Shop = Shop
local UI, Skin, Enchant = TL.UI, TL.Skin, TL.Enchant

local WIDTH, HEIGHT = 380, 470
local GREY, GREEN, YELLOW = "|cff9d9d9d", "|cff40ff40", "|cffffd100"

-- ---------------------------------------------------------------------------
-- The list: db.shop = { { name, variant, item, n, craft }, ... }
-- ---------------------------------------------------------------------------
local function Items()
    TL.db.shop = TL.db.shop or {}
    return TL.db.shop
end
Shop.Items = Items

local function Find(name, variant)
    for i, s in ipairs(Items()) do
        if s.name == name and s.variant == variant then
            return s, i
        end
    end
end

function Shop.Count(e)
    local s = Find(e[1], e.variant)
    return s and s.n or 0
end

function Shop.Changed()
    Shop.Refresh()
    if UI.UpdateShopButton then
        UI:UpdateShopButton()
    end
end

-- e = an enchant entry of a slot header; a second click adds a second one (two one-handers)
function Shop.Add(e)
    local s = Find(e[1], e.variant)
    if s then
        s.n = s.n + 1
    else
        table.insert(Items(), { name = e[1], variant = e.variant, item = Enchant.ItemOf(e), n = 1 })
    end
    Shop.Show()
    Shop.Changed()
end

function Shop.SetCount(s, n)
    if n < 1 then
        for i, x in ipairs(Items()) do
            if x == s then
                table.remove(Items(), i)
                break
            end
        end
    else
        s.n = n
    end
    Shop.Changed()
end

function Shop.Clear()
    wipe(Items())
    if TL.db.shopMail then
        TL.db.shopMail[TL.charKey] = nil
    end
    Shop.Changed()
end

-- A kit, spike or scope can be bought ready-made or crafted; the other ones only have one way.
local function CanChoose(s)
    local info, r = TL.EnchantDB[s.name], TL.EnchantRecipes[s.name]
    return info and info.kind == "I" and r and r[1] and not r.quest and s.item and true or false
end

-- what one of them costs: { { item id, count } ... }
local function Mats(s)
    local r = TL.EnchantRecipes[s.name]
    if not r or not r[1] or (CanChoose(s) and not s.craft) then
        return s.item and { { s.item, 1 } } or {}
    end
    return r
end

-- ---------------------------------------------------------------------------
-- Bought at the Auction House but still in the mailbox: counts as bought, else you would buy it twice.
-- db.shopMail[char][item id] = { n = in the mail, last = count in bags + bank when last looked }
-- ---------------------------------------------------------------------------
local function InBags(id)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local ok, n = pcall(fn, id, true)
    return ok and tonumber(TL.Plain(n)) or 0
end

local function InMail(id, have)
    local m = TL.db.shopMail and TL.db.shopMail[TL.charKey]
    local b = m and m[id]
    if not b then
        return 0
    end
    if have > b.last then
        b.n = b.n - (have - b.last)
    end
    b.last = have
    if b.n <= 0 then
        m[id] = nil
        return 0
    end
    return b.n
end

local buying
if C_AuctionHouse and C_AuctionHouse.ConfirmCommoditiesPurchase then
    hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", function(id, n)
        id, n = tonumber(TL.Plain(id)), tonumber(TL.Plain(n))
        buying = id and n and { id = id, n = n, had = InBags(id) } or nil
    end)
end
TL:On("COMMODITY_PURCHASE_FAILED", function() buying = nil end)
TL:On("COMMODITY_PURCHASE_SUCCEEDED", function()
    local b = buying
    buying = nil
    if not b or #Items() == 0 then
        return
    end
    local have = InBags(b.id)
    local n = b.n - math.max(0, have - b.had) + InMail(b.id, have)
    if n > 0 then
        TL.db.shopMail = TL.db.shopMail or {}
        local m = TL.db.shopMail[TL.charKey] or {}
        TL.db.shopMail[TL.charKey] = m
        m[b.id] = { n = n, last = have }
    end
    Shop.Refresh()
end)

-- ---------------------------------------------------------------------------
-- Materials of everything on the list
-- ---------------------------------------------------------------------------
function Shop.ItemName(id)
    local name = TL:ItemBasics(id)
    return name or TL.ReagentNames[id] or ("item " .. id)
end

-- { { id, need, have, mail, missing, price (one, or nil), vendor }, ... }, sum of the missing ones,
-- how many missing ones have no price, gold for the quest turn-ins
function Shop.Needs()
    local out, by, gold = {}, {}, 0
    for _, s in ipairs(Items()) do
        local r = TL.EnchantRecipes[s.name] or {}
        gold = gold + (r.gold or 0) * s.n
        for _, m in ipairs(Mats(s)) do
            local d = by[m[1]]
            if not d then
                d = { id = m[1], need = 0, vendor = r.vendor }
                by[m[1]] = d
                out[#out + 1] = d
            end
            d.need = d.need + m[2] * s.n
        end
    end
    local sum, noPrice = 0, 0
    for _, d in ipairs(out) do
        d.have = InBags(d.id)
        d.mail = InMail(d.id, d.have)
        d.missing = math.max(0, d.need - d.have - d.mail)
        d.price = not d.vendor and TL:AHPrice(d.id) or nil
        if d.missing > 0 then
            if d.price then
                sum = sum + d.price * d.missing
            else
                noPrice = noPrice + 1
            end
        end
    end
    -- what is still missing first
    local order = {}
    for i, d in ipairs(out) do
        order[d] = i + (d.missing == 0 and 1000 or 0)
    end
    table.sort(out, function(a, b) return order[a] < order[b] end)
    return out, sum, noPrice, gold
end

function Shop.SearchAll()
    local terms = {}
    for _, d in ipairs((Shop.Needs())) do
        if d.missing > 0 and not d.vendor then
            terms[#terms + 1] = { name = Shop.ItemName(d.id), n = d.missing }
        end
    end
    if #terms == 0 then
        TL.Print("nothing left to buy at the Auction House.")
        return
    end
    Enchant.SearchItems(terms)
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------
-- prices from 1g up without copper
local function Money(c)
    return TL.MoneyText(c >= 10000 and math.floor(c / 100 + 0.5) * 100 or c)
end

local function Icon(id)
    local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    if id and fn then
        local ok, icon = pcall(fn, id)
        return ok and icon or nil
    end
end

local function RecipeText(s)
    local r = TL.EnchantRecipes[s.name]
    if not r then
        return nil
    end
    if r.vendor then
        return "Sold by: " .. r.vendor .. " (needs reputation)"
    end
    local t = {}
    for _, m in ipairs(r) do
        t[#t + 1] = m[2] .. "x " .. Shop.ItemName(m[1])
    end
    if r.gold then
        t[#t + 1] = r.gold .. "g"
    end
    return table.concat(t, ", ") .. (r.quest and (". Trade in at: " .. r.quest) or "")
end

local function SmallButton(r, text, w, tip, tipText, fn)
    local b = UI.Btn(r, text, w, 18)
    b:SetScript("OnClick", function()
        if r.data and r.data.s then
            fn(r.data.s)
        end
    end)
    UI.Tip(b, tip, tipText)
    return b
end

local function CreateRow(parent)
    local r = CreateFrame("Button", nil, parent)
    r:RegisterForClicks("LeftButtonUp")
    Skin.Apply("Highlight", r, 0.05)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("TOPLEFT", 2, -3)
    r.del = SmallButton(r, "x", 20, "Take off the list", nil, function(s) Shop.SetCount(s, 0) end)
    r.del:SetPoint("TOPRIGHT", -2, -2)
    r.plus = SmallButton(r, "+", 20, "One more", nil, function(s) Shop.SetCount(s, s.n + 1) end)
    r.plus:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    r.minus = SmallButton(r, "-", 20, "One less", nil, function(s) Shop.SetCount(s, s.n - 1) end)
    r.minus:SetPoint("RIGHT", r.plus, "LEFT", -2, 0)
    r.mode = SmallButton(r, "Buy", 46, "Buy or craft", "Buy: the finished item is on the list. Craft: its materials are.",
        function(s)
            s.craft = not s.craft or nil
            Shop.Changed()
        end)
    r.mode:SetPoint("RIGHT", r.minus, "LEFT", -4, 0)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("TOPRIGHT", -4, -5)
    r.right:SetJustifyH("RIGHT")
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.sub:SetPoint("TOPLEFT", 24, -22)
    r.sub:SetJustifyH("LEFT")
    for _, fs in ipairs({ r.right, r.name, r.sub }) do
        Skin.Apply("Font", fs)
    end
    r:SetScript("OnEnter", function(self)
        local d = self.data
        local id = d and (d.mat and d.mat.id or d.s and d.s.item)
        if not id then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. id)
        if d.mat then
            GameTooltip:AddLine(d.mat.vendor and ("Sold by: " .. d.mat.vendor) or
                "Click: search the Auction House. Shift-click: link in chat.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        local m = self.data and self.data.mat
        if not m then
            return
        end
        if IsModifiedClick("CHATLINK") then
            UI.InsertChatLink(TL:ItemLink(m.id))
        elseif not m.vendor then
            Enchant.SearchItems({ { name = Shop.ItemName(m.id), n = m.missing > 0 and m.missing or nil } })
        end
    end)
    return r
end

StaticPopupDialogs["TIERLIST_SHOP_CLEAR"] = {
    text = "Take all enchants off the shopping list?",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function() Shop.Clear() end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
}

-- Not in UISpecialFrames: Escape closes the Auction House, the list stays.
function Shop.Create()
    if Shop.frame then
        return Shop.frame
    end
    local f = CreateFrame("Frame", "TierListShopFrame", UIParent, "BasicFrameTemplateWithInset")
    Shop.frame = f
    f:SetSize(WIDTH, HEIGHT)
    local pos = TL.db.window.shop
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        f:SetPoint("RIGHT", -60, 0)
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
        TL.db.window.shop = { p, rp, x, y }
    end)
    f:SetScript("OnHide", function() Shop.auto = nil end)
    Skin.Apply("Shell", f)
    local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then
        title:SetPoint("TOP", 0, -5)
        Skin.Apply("Font", title)
    end
    title:SetText("Enchant shopping list")

    local sf = CreateFrame("ScrollFrame", "TierListShopScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -30)
    sf:SetPoint("BOTTOMRIGHT", -32, 62)
    Skin.Apply("ScrollBar", sf.ScrollBar or _G.TierListShopScrollScrollBar)
    UI.SmoothScroll(sf)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(WIDTH - 46, 10)
    sf:SetScrollChild(content)
    Shop.content, Shop.rows = content, {}

    Shop.total = UI.Label(f, "", "GameFontHighlightSmall")
    Shop.total:SetPoint("BOTTOMLEFT", 14, 42)
    Shop.total:SetPoint("BOTTOMRIGHT", -14, 42)
    Shop.total:SetJustifyH("LEFT")
    Shop.total:SetWordWrap(false)
    local all = UI.Btn(f, "Search all", 110)
    all:SetPoint("BOTTOMLEFT", 12, 12)
    all:SetScript("OnClick", Shop.SearchAll)
    UI.Tip(all, "Search all", "Searches the Auction House for everything still missing. Needs Auctionator; " ..
        "without it, click the materials one by one.")
    local clear = UI.Btn(f, "Clear list", 90)
    clear:SetPoint("BOTTOMRIGHT", -12, 12)
    clear:SetScript("OnClick", function()
        if #Items() > 0 then
            StaticPopup_Show("TIERLIST_SHOP_CLEAR")
        end
    end)
    f:Hide()
    return f
end

local function SetRow(r, d, width)
    r.data = d
    local s, m = d.s, d.mat
    local choose = s and CanChoose(s) or false
    r.icon:SetShown(not d.title and not d.hint)
    for _, k in ipairs({ "del", "plus", "minus" }) do
        r[k]:SetShown(s ~= nil)
    end
    r.mode:SetShown(choose)
    r.right:SetShown(m ~= nil)
    r.sub:SetShown(s ~= nil)
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", (d.title or d.hint) and 2 or 24, -5)
    r.name:SetWordWrap(d.hint ~= nil)
    local h = 22
    if s then
        r.icon:SetTexture(Icon(s.item) or "Interface\\Icons\\Trade_Engraving")
        r.name:SetPoint("RIGHT", choose and r.mode or r.minus, "LEFT", -4, 0)
        r.name:SetText((s.n > 1 and (s.n .. "x ") or "") .. Enchant.COLOR ..
            Enchant.FullName({ s.name, variant = s.variant }):gsub("^Enchant ", "") .. "|r")
        r.mode:SetText(s.craft and "Craft" or "Buy")
        r.sub:SetWidth(width - 30)
        r.sub:SetText(GREY .. (RecipeText(s) or "no recipe known") .. "|r")
        h = 28 + math.max(12, r.sub:GetStringHeight() or 12)
    elseif m then
        local done = m.missing == 0
        r.icon:SetTexture(Icon(m.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.right:SetText((done and GREEN or "") .. (m.have + m.mail) .. "/" .. m.need .. (done and "|r" or "") ..
            (m.mail > 0 and (GREY .. " (" .. m.mail .. " in mail)|r") or "") ..
            ((not done and m.price) and ("  " .. YELLOW .. Money(m.price * m.missing) .. "|r") or "") ..
            (m.vendor and (GREY .. "  vendor|r") or ""))
        r.name:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
        local _, q = TL:ItemBasics(m.id)
        r.name:SetText(done and (GREY .. Shop.ItemName(m.id) .. "|r") or (TL:QualityHex(q) .. Shop.ItemName(m.id) .. "|r"))
    else
        r.name:SetPoint("RIGHT", -4, 0)
        r.name:SetText(d.title and (YELLOW .. d.title .. "|r") or (GREY .. d.hint .. "|r"))
        h = d.hint and 44 or 24
    end
    r:SetHeight(h)
end

function Shop.Refresh()
    local f = Shop.frame
    if not f or not f:IsShown() then
        return
    end
    local data = {}
    if #Items() == 0 then
        data[1] = { hint = "Nothing here yet. Open a ready-made list with /tl and click an enchant next to a slot name." }
        Shop.total:SetText("")
    else
        local needs, sum, noPrice, gold = Shop.Needs()
        data[1] = { title = "Materials (have / need)" }
        for _, m in ipairs(needs) do
            data[#data + 1] = { mat = m }
        end
        data[#data + 1] = { title = "Recipes" }
        for _, s in ipairs(Items()) do
            data[#data + 1] = { s = s }
        end
        local t = {}
        if sum > 0 then
            t[#t + 1] = "Still to buy: " .. YELLOW .. "~" .. Money(sum) .. "|r"
        end
        if noPrice > 0 then
            t[#t + 1] = GREY .. noPrice .. " without a price|r"
        end
        if gold > 0 then
            t[#t + 1] = "quests: " .. YELLOW .. gold .. "g|r"
        end
        Shop.total:SetText(#t > 0 and table.concat(t, ", ") or (GREEN .. "You have everything.|r"))
    end
    local y, width = 0, Shop.content:GetWidth()
    for i, d in ipairs(data) do
        local r = Shop.rows[i]
        if not r then
            r = CreateRow(Shop.content)
            Shop.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetWidth(width)
        SetRow(r, d, width)
        r:Show()
        y = y + r:GetHeight()
    end
    for i = #data + 1, #Shop.rows do
        Shop.rows[i]:Hide()
        Shop.rows[i].data = nil
    end
    Shop.content:SetHeight(math.max(y, 10))
end

function Shop.Show()
    Shop.Create():Show()
    Shop.Refresh()
end

function Shop.Toggle()
    if Shop.frame and Shop.frame:IsShown() then
        Shop.frame:Hide()
    else
        Shop.Show()
    end
end

-- bags, prices and item names change a lot at the Auction House: redraw at most every 0.2 s
local queued
function Shop.Queue()
    if queued or not (Shop.frame and Shop.frame:IsShown()) then
        return
    end
    queued = true
    C_Timer.After(0.2, function()
        queued = nil
        TL.Safe("shopping list", Shop.Refresh)
    end)
end
TL:On("BAG_UPDATE_DELAYED", Shop.Queue)
TL:On("GET_ITEM_INFO_RECEIVED", Shop.Queue)

-- the list opens with the Auction House while something is on it, and then closes with it
TL:On("AUCTION_HOUSE_SHOW", function()
    if TL.db.settings.shopAuto and #Items() > 0 and not (Shop.frame and Shop.frame:IsShown()) then
        Shop.Show()
        Shop.auto = true
    end
end)
TL:On("AUCTION_HOUSE_CLOSED", function()
    if Shop.auto and Shop.frame then
        Shop.frame:Hide()
    end
end)
