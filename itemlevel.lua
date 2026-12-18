local _, ArmoryUtils = ...
local ITEM_LEVEL_ABBR = ITEM_LEVEL_ABBR or "ilvl"
local AUGlowAlpha = 0.75
local AUClassIDs = {
    [2] = true,
    [3] = true,
    [4] = true,
    [6] = true,
    [8] = true
}

local AUSubClassIDs15 = {
    [5] = true,
    [6] = true
}

local AUArmorSlots = {
    [1] = true,
    [3] = true,
    [5] = true,
    [6] = true,
    [7] = true,
    [8] = true,
    [9] = true,
    [10] = true
}

local AUClassArmor = {
    ["WARRIOR"] = 4,
    ["PALADIN"] = 4,
    ["DEATHKNIGHT"] = 4,
    ["HUNTER"] = 3,
    ["SHAMAN"] = 3,
    ["EVOKER"] = 3,
    ["ROGUE"] = 2,
    ["DRUID"] = 2,
    ["MONK"] = 2,
    ["DEMONHUNTER"] = 2,
    ["PRIEST"] = 1,
    ["MAGE"] = 1,
    ["WARLOCK"] = 1
}

local AUClassArmorBelow40 = {
    ["WARRIOR"] = 3,
    ["PALADIN"] = 3,
    ["HUNTER"] = 2,
    ["SHAMAN"] = 2
}

local function GetExpectedArmor(unit, classFile)
    local expected = AUClassArmor[classFile]
    if expected == nil then return nil end
    if ArmoryUtils:GetWoWBuild() == "RETAIL" and not ArmoryUtils:IsForever() then return expected end
    local below40 = AUClassArmorBelow40[classFile]
    if below40 == nil then return expected end
    local level = UnitLevel(unit)
    if level == nil or ArmoryUtils:IsSecret(level) then return nil end
    if level > 0 and level < 40 then return below40 end
    return expected
end

local function GetArmorName(subClassID)
    local getInfo = C_Item and C_Item.GetItemSubClassInfo or GetItemSubClassInfo
    if getInfo == nil then return tostring(subClassID) end
    return getInfo(4, subClassID) or tostring(subClassID)
end

local function GetWrongArmorText(unit, slotId, link)
    if not AUArmorSlots[slotId] then return nil end
    if not ArmoryUtils:DBGV("WRONGARMORTYPE", true) then return nil end
    local _, classFile = UnitClass(unit)
    if classFile == nil or ArmoryUtils:IsSecret(classFile) then return nil end
    local expected = GetExpectedArmor(unit, classFile)
    if expected == nil then return nil end
    local getInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if getInstant == nil then return nil end
    local _, _, _, _, _, classID, subClassID = getInstant(link)
    if classID ~= 4 or subClassID == nil or subClassID < 1 or subClassID >= expected then return nil end
    return format(ArmoryUtils:Trans("LID_WRONGARMORTYPETT"), GetArmorName(subClassID), GetArmorName(expected))
end

local STAT_STR = "ITEM_MOD_STRENGTH_SHORT"
local STAT_AGI = "ITEM_MOD_AGILITY_SHORT"
local STAT_INT = "ITEM_MOD_INTELLECT_SHORT"
local AUPrimaryStatOrder = {STAT_STR, STAT_AGI, STAT_INT}
local AUPrimaryStatKeys = {}
if LE_UNIT_STAT_STRENGTH and LE_UNIT_STAT_AGILITY and LE_UNIT_STAT_INTELLECT then
    AUPrimaryStatKeys[LE_UNIT_STAT_STRENGTH] = STAT_STR
    AUPrimaryStatKeys[LE_UNIT_STAT_AGILITY] = STAT_AGI
    AUPrimaryStatKeys[LE_UNIT_STAT_INTELLECT] = STAT_INT
end

local function GetSpecStatKey()
    if C_SpecializationInfo == nil or C_SpecializationInfo.GetSpecialization == nil or C_SpecializationInfo.GetSpecializationInfo == nil then return nil end
    local spec = C_SpecializationInfo.GetSpecialization()
    if spec == nil then return nil end
    local primaryStat = select(6, C_SpecializationInfo.GetSpecializationInfo(spec, false, false, nil, UnitSex("player")))
    if primaryStat == nil then return nil end
    return AUPrimaryStatKeys[primaryStat]
end

local function GetWrongStatText(unit, slotId, link)
    if unit ~= "player" then return nil end
    if ArmoryUtils:GetWoWBuild() ~= "RETAIL" or ArmoryUtils:IsForever() or slotId == 4 or slotId == 19 then return nil end
    if not ArmoryUtils:DBGV("WRONGPRIMARYSTAT", true) then return nil end
    if type(link) ~= "string" or C_Item == nil or C_Item.GetItemStats == nil then return nil end
    local specKey = GetSpecStatKey()
    if specKey == nil then return nil end
    local stats = C_Item.GetItemStats(link)
    if stats == nil or stats[specKey] then return nil end
    local itemKey = nil
    for _, key in ipairs(AUPrimaryStatOrder) do
        if stats[key] then
            itemKey = key
            break
        end
    end

    if itemKey == nil then return nil end
    return format(ArmoryUtils:Trans("LID_WRONGPRIMARYSTATTT"), _G[itemKey] or itemKey, _G[specKey] or specKey)
end

local slotbry = 0
local AUCharSlots = {"AmmoSlot", "HeadSlot", "NeckSlot", "ShoulderSlot", "ShirtSlot", "ChestSlot", "WaistSlot", "LegsSlot", "FeetSlot", "WristSlot", "HandsSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot", "BackSlot", "MainHandSlot", "SecondaryHandSlot", "RangedSlot", "TabardSlot",}
local AUCharSlotsLeft = {}
for i, x in pairs({"HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "ShirtSlot", "TabardSlot", "WristSlot", "SecondaryHandSlot"}) do
    AUCharSlotsLeft["Character" .. x] = true
    AUCharSlotsLeft["Inspect" .. x] = true
end

local AUCharSlotsRight = {}
for i, x in pairs({"HandsSlot", "WaistSlot", "LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot", "MainHandSlot"}) do
    AUCharSlotsRight["Character" .. x] = true
    AUCharSlotsRight["Inspect" .. x] = true
end

local lastInspectGUID = nil
local fontSizeGems = 12
local fontSizeEnchants = 8
local PDThink = CreateFrame("FRAME")
local AUILVL = nil
local emptySockets = {}
for name, v in pairs(_G) do
    if name and type(name) == "string" and string.find(name, "EMPTY_SOCKET_", 1, true) and not tContains(emptySockets, v) then tinsert(emptySockets, v) end
end

local lastInspect = 0
local ilvlTexts = {}
function ArmoryUtils:AddIlvlText(text)
    tinsert(ilvlTexts, text)
end

local sideTexts = {}
function ArmoryUtils:AddSideText(text)
    tinsert(sideTexts, text)
end

function ArmoryUtils:UpdateFonts()
    if AUTAB["ILVLFONTSIZE"] == nil then AUTAB["ILVLFONTSIZE"] = 11 end
    if AUTAB["SIDEFONTSIZE"] == nil then AUTAB["SIDEFONTSIZE"] = 11 end
    local fs1 = AUTAB["ILVLFONTSIZE"]
    for i, text in pairs(ilvlTexts) do
        local font, _, flags = text:GetFont()
        text:SetFont(font, fs1, flags)
    end

    local fs2 = AUTAB["SIDEFONTSIZE"]
    for i, text in pairs(sideTexts) do
        local font, _, flags = text:GetFont()
        text:SetFont(font, fs2, flags)
    end
end

function ArmoryUtils:AddIlvl(prefix, SLOT, i)
    prefix = prefix or ""
    if SLOT and SLOT.auinfo == nil then
        local name = ""
        if SLOT.GetName then name = ArmoryUtils:GetName(SLOT) or "UID" end
        SLOT.auinfo = CreateFrame("FRAME", name .. ".auinfo", SLOT)
        SLOT.auinfo:SetSize(SLOT:GetSize())
        SLOT.auinfo:SetPoint("CENTER", SLOT, "CENTER", 0, 0)
        SLOT.auinfo:SetFrameLevel(200)
        SLOT.auinfo:EnableMouse(false)
        SLOT.autext = SLOT.auinfo:CreateFontString("SLOT.autext", "OVERLAY")
        if SLOT.autext.SetDrawLayer then SLOT.autext:SetDrawLayer("OVERLAY", 7) end
        SLOT.autext:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        SLOT.autext:SetShadowOffset(1, -1)
        SLOT.autexth = SLOT.auinfo:CreateFontString("SLOT.autexth", "OVERLAY")
        SLOT.autexth:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        SLOT.autexth:SetShadowOffset(1, -1)
        SLOT.autexte = SLOT.auinfo:CreateFontString("SLOT.autexte", "OVERLAY")
        SLOT.autexte:SetFont(STANDARD_TEXT_FONT, fontSizeEnchants, "OUTLINE")
        SLOT.autexte:SetShadowOffset(1, -1)
        SLOT.autextg = SLOT.auinfo:CreateFontString("SLOT.autextg", "OVERLAY")
        SLOT.autextg:SetFont(STANDARD_TEXT_FONT, fontSizeGems, "OUTLINE")
        SLOT.autextg:SetShadowOffset(1, -1)
        SLOT.autextu = SLOT.auinfo:CreateFontString("SLOT.autextu", "OVERLAY")
        SLOT.autextu:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        SLOT.autextu:SetShadowOffset(1, -1)
        SLOT.auborder = SLOT.auinfo:CreateTexture("SLOT.auborder", "OVERLAY")
        SLOT.auborder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        SLOT.auborder:SetBlendMode("ADD")
        SLOT.auborder:SetAlpha(1)
        ArmoryUtils:AddIlvlText(SLOT.autext)
        ArmoryUtils:AddSideText(SLOT.autexte)
        ArmoryUtils:AddSideText(SLOT.autextg)
        local px = 8
        slotbry = 3
        SLOT.autextu:SetPoint("CENTER", SLOT.auinfo, "CENTER", 0, 0)
        if AUCharSlotsLeft[name] then
            if i == 17 or i == 18 then
                SLOT.autexte:SetPoint("BOTTOMLEFT", SLOT.auinfo, "BOTTOMRIGHT", px, slotbry)
            else
                SLOT.autexte:SetPoint("TOPLEFT", SLOT.auinfo, "TOPRIGHT", px, -slotbry)
                SLOT.autextg:SetPoint("BOTTOMLEFT", SLOT.auinfo, "BOTTOMRIGHT", px, slotbry)
                SLOT.auside = "LEFT"
            end
        elseif AUCharSlotsRight[name] then
            if i == 17 or i == 18 then
                SLOT.autexte:SetPoint("BOTTOMRIGHT", SLOT.auinfo, "BOTTOMLEFT", -px, slotbry)
            else
                SLOT.autexte:SetPoint("TOPRIGHT", SLOT.auinfo, "TOPLEFT", -px, -slotbry)
                SLOT.autextg:SetPoint("BOTTOMRIGHT", SLOT.auinfo, "BOTTOMLEFT", -px, slotbry)
                SLOT.auside = "RIGHT"
            end
        else
            SLOT.autexte:SetPoint("CENTER", SLOT.auinfo, "CENTER", 0, 0)
            SLOT.autextg:SetPoint("CENTER", SLOT.auinfo, "CENTER", 0, 0)
        end

        SLOT.autext:SetPoint("TOP", SLOT.auinfo, "TOP", 0, 0)
        SLOT.autexth:SetPoint("BOTTOM", SLOT.auinfo, "BOTTOM", 0, 0)
        local NormalTexture = SLOT.NormalTexture or _G[name .. "NormalTexture"]
        if NormalTexture then
            local sw, sh = NormalTexture:GetSize()
            SLOT.auborder:SetWidth(sw)
            SLOT.auborder:SetHeight(sh)
        end

        SLOT.auborder:SetPoint("CENTER")
        SLOT.auarmor = SLOT.auinfo:CreateTexture("SLOT.auarmor", "OVERLAY")
        SLOT.auarmor:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
        SLOT.auarmor:SetVertexColor(1, 0.2, 0.2, 1)
        SLOT.auarmor:SetSize(14, 14)
        SLOT.auarmor:SetPoint("TOPRIGHT", SLOT.auinfo, "TOPRIGHT", 3, 3)
        SLOT.auarmor:Hide()
    end
end

function ArmoryUtils:GetAUILVL()
    return AUILVL
end

function ArmoryUtils:PDUpdateDurability()
    if ArmoryUtils:DBGV("ITEMLEVELSYSTEM", true) then
        for i, slot in pairs(AUCharSlots) do
            i = i - 1
            local SLOT = _G["Character" .. slot]
            if SLOT and GetInventoryItemLink and SLOT.GetID and SLOT:GetID() then
                local slotId = SLOT:GetID()
                local Link = GetInventoryItemLink("player", slotId) or GetInventoryItemID("player", slotId)
                if Link ~= nil then
                    local current, maximum = GetInventoryItemDurability(i)
                    if not ArmoryUtils:IsAddOnLoaded("DejaCharacterStats") and current and maximum then
                        local per = current / maximum
                        if current == maximum then
                            SLOT.autexth:SetTextColor(0, 1, 0, 1)
                        elseif per == 0.0 then
                            SLOT.autexth:SetTextColor(0, 0, 0, 1)
                        elseif per < 0.1 then
                            SLOT.autexth:SetTextColor(1, 0, 0, 1)
                        elseif per < 0.3 then
                            SLOT.autexth:SetTextColor(1, 0.65, 0, 1)
                        elseif per < 1 then
                            SLOT.autexth:SetTextColor(1, 1, 0, 1)
                        end

                        if current ~= maximum then
                            SLOT.autexth:SetText(string.format("%0.0f", current / maximum * 100) .. "%")
                        else
                            SLOT.autexth:SetText("")
                        end
                    else
                        SLOT.autexth:SetText("")
                    end
                else
                    SLOT.autexth:SetText("")
                end
            end
        end
    end
end

local enchantSlots = {}
enchantSlots["RETAIL"] = {}
enchantSlots["RETAIL"][1] = true
enchantSlots["RETAIL"][3] = true
enchantSlots["RETAIL"][5] = true
enchantSlots["RETAIL"][7] = true
enchantSlots["RETAIL"][8] = true
enchantSlots["RETAIL"][11] = true
enchantSlots["RETAIL"][12] = true
enchantSlots["RETAIL"][16] = true
enchantSlots["RETAIL"][17] = true
enchantSlots["CAMELOT"] = {}
enchantSlots["CAMELOT"][2] = true
enchantSlots["CAMELOT"][5] = true
enchantSlots["CAMELOT"][8] = true
enchantSlots["CAMELOT"][9] = true
enchantSlots["CAMELOT"][10] = true
enchantSlots["CAMELOT"][15] = true
enchantSlots["CAMELOT"][16] = true
enchantSlots["CAMELOT"][17] = true
local function GetEnchantSlots()
    if ArmoryUtils:IsForever() then return enchantSlots["CAMELOT"] end
    return enchantSlots[ArmoryUtils:GetWoWBuild()]
end

local WAND_SUBCLASS = Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Wand or 19
local function HasNoRangedSlot()
    if ArmoryUtils:IsForever() then return false end
    local build = ArmoryUtils:GetWoWBuild()
    return build == "RETAIL" or build == "MISTS"
end

local function HasOffhandItem(unit)
    if GetInventoryItemLink and GetInventoryItemLink(unit, 17) ~= nil then return true end
    if GetInventoryItemID and GetInventoryItemID(unit, 17) ~= nil then return true end
    return false
end

local function ShouldDoubleMainHand(unit, itemEquipLoc, subClassID)
    if itemEquipLoc == nil or HasOffhandItem(unit) then return false end
    if itemEquipLoc == "INVTYPE_2HWEAPON" then return true end
    if HasNoRangedSlot() then
        if itemEquipLoc == "INVTYPE_RANGED" then return true end
        if itemEquipLoc == "INVTYPE_RANGEDRIGHT" and subClassID ~= nil and subClassID ~= WAND_SUBCLASS then return true end
    end
    return false
end

function ArmoryUtils:IsOffhandAWeapon(unit, slotId)
    local itemID = GetInventoryItemID(unit, slotId)
    if not itemID then return false end
    local _, _, _, _, _, _, _, _, invType = C_Item.GetItemInfo(itemID)
    return invType and invType == "INVTYPE_WEAPON"
end

local function ShortenEnchant(text)
    if text == nil then return text end
    local short = string.match(text, "%-%s+(.+)$")
    if short and short ~= "" then return short end
    return text
end

local function GetEnchantMaxWidth(prefix, SLOT)
    if SLOT.auside == nil then return nil end
    local leftRef = _G[prefix .. "HeadSlot"]
    local rightRef = _G[prefix .. "HandsSlot"]
    if leftRef == nil or rightRef == nil then return nil end
    local leftEdge, rightEdge = leftRef:GetRight(), rightRef:GetLeft()
    if leftEdge == nil or rightEdge == nil then return nil end
    local mid = (leftEdge + rightEdge) / 2
    if SLOT.auside == "LEFT" then
        local textLeft = SLOT.autexte:GetLeft()
        if textLeft == nil then return nil end
        return mid - textLeft - 4
    end

    local textRight = SLOT.autexte:GetRight()
    if textRight == nil then return nil end
    return textRight - mid - 4
end

local function SetTruncatedText(fs, textPrefix, text, textSuffix, maxWidth)
    fs:SetText(textPrefix .. text .. textSuffix)
    if maxWidth == nil or text == "" or fs:GetStringWidth() <= maxWidth then return end
    local chars = {}
    for c in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
        tinsert(chars, c)
    end

    local lo, hi = 0, #chars - 1
    while lo < hi do
        local m = math.ceil((lo + hi) / 2)
        fs:SetText(textPrefix .. strtrim(table.concat(chars, "", 1, m)) .. ".." .. textSuffix)
        if fs:GetStringWidth() <= maxWidth then
            lo = m
        else
            hi = m - 1
        end
    end

    fs:SetText(textPrefix .. strtrim(table.concat(chars, "", 1, lo)) .. ".." .. textSuffix)
end

local fixedInspect = true
local characterIlvlHooked = false
function ArmoryUtils:UpdateChar(frame, unit, prefix, func)
    if unit == nil then return end
    if prefix == "Inspect" then
        if not CanInspect(InspectFrame.unit) then return end
        if not fixedInspect then
            fixedInspect = true
            -- Some Addons Clear Inspect when the InspectFrame is open! it will make it blank
            ClearInspectPlayer = function() end
            local originalNotifyInspect = NotifyInspect
            NotifyInspect = function(inspectUnit)
                if InspectFrame and InspectFrame:IsShown() then -- only allow when its closed
                    return
                end

                originalNotifyInspect(inspectUnit)
            end
        end
    end

    if ArmoryUtils:DBGV("ITEMLEVELSYSTEM", true) then
        local count = 0
        local sum = 0
        for i, slot in pairs(AUCharSlots) do
            i = i - 1
            local SLOT = _G[prefix .. slot]
            if SLOT and GetInventoryItemLink and SLOT.GetID and SLOT:GetID() then
                local slotId = SLOT:GetID()
                local Link = GetInventoryItemLink(unit, slotId) or GetInventoryItemID(unit, slotId)
                if Link ~= nil then
                    SLOT.auarmortext = GetWrongArmorText(unit, slotId, Link)
                    SLOT.austattext = GetWrongStatText(unit, slotId, Link)
                    SLOT.auarmor:SetShown(SLOT.auarmortext ~= nil or SLOT.austattext ~= nil)
                    local _, _, rarity, _, _, _, _, _, itemEquipLoc, _, _, _, subClassID = ArmoryUtils:GetItemInfo(Link)
                    if subClassID == nil and ArmoryUtils.GetItemInfoInstant then
                        subClassID = select(7, ArmoryUtils:GetItemInfoInstant(Link))
                    end
                    local ilvl = nil
                    if unit == "player" then
                        local itemLoc = ItemLocation:CreateFromEquipmentSlot(slotId)
                        if itemLoc and itemLoc:IsValid() then ilvl = C_Item.GetCurrentItemLevel(itemLoc) end
                    else
                        ilvl, _, _ = ArmoryUtils:GetDetailedItemLevelInfo(Link)
                    end

                    local color = ITEM_QUALITY_COLORS[rarity]
                    if C_TooltipInfo then
                        local tooltipData = C_TooltipInfo.GetInventoryItem(unit, slotId)
                        local foundEnchant = false
                        if tooltipData ~= nil then
                            local gems = {}
                            for gid = 1, 4 do
                                local gemLink = select(2, ArmoryUtils:GetItemGem(Link, gid))
                                if gemLink then tinsert(gems, gemLink) end
                            end

                            for x, line in pairs(tooltipData.lines) do
                                local text = line.leftText
                                local enchantString = string.match(text, ENCHANTED_TOOLTIP_LINE:gsub("%%s", "(.*)"))
                                if enchantString ~= nil then
                                    foundEnchant = true
                                    if string.find(enchantString, "|A:") then
                                        local itemEnchant, itemEnchantAtlas = string.match(enchantString, "(.*)|A:(.*):20:20|a")
                                        itemEnchant = ShortenEnchant(itemEnchant)
                                        if ArmoryUtils:DBGV("ENCHANTONLYICON", true) then
                                            SLOT.autexte:SetText("|cFF00FF00|A:" .. itemEnchantAtlas .. ":16:16:0:0|a")
                                        elseif ArmoryUtils:DBGV("ITEMLEVELSYSTEMSIDEWAYS", true) then
                                            SetTruncatedText(SLOT.autexte, "|cFF00FF00|A:" .. itemEnchantAtlas .. ":16:16:0:0|a ", itemEnchant or "", "|r", GetEnchantMaxWidth(prefix, SLOT))
                                        else
                                            SLOT.autexte:SetText("|cFF00FF00|A:" .. itemEnchantAtlas .. ":24:24:0:0|a")
                                        end
                                    else
                                        local itemEnchant = ShortenEnchant(enchantString)
                                        SetTruncatedText(SLOT.autexte, "|cFF00FF00", itemEnchant, "|r", GetEnchantMaxWidth(prefix, SLOT))
                                    end
                                end

                                for index, name in pairs(emptySockets) do
                                    if string.find(text, name) then
                                        local gemString = string.match(text, name:gsub("%%s", "(.*)"))
                                        tinsert(gems, gemString)
                                    end
                                end
                            end

                            if #gems > 0 then
                                local text = ""
                                for x, gem in pairs(gems) do
                                    if x > 1 then text = text .. "  " end
                                    local gemName, _, _, _, _, _, _, _, _, gemIcon, _, gemClassID = ArmoryUtils:GetItemInfo(gem)
                                    if gemName == nil then
                                        text = text .. "|T" .. "Interface/ItemsocketingFrame/UI-EmptySocket-Prismatic" .. ":" .. fontSizeGems .. ":" .. fontSizeGems .. ":0:0|t"
                                    else
                                        text = text .. "|T" .. gemIcon .. ":" .. fontSizeGems .. ":" .. fontSizeGems .. ":0:0|t|A:" .. "Professions-ChatIcon-Quality-Tier" .. gemClassID .. ":" .. fontSizeGems .. ":" .. fontSizeGems .. ":0:0|a"
                                    end
                                end

                                SLOT.autextg:SetText(text)
                            else
                                SLOT.autextg:SetText("")
                            end
                        end

                        if not foundEnchant then
                            local slots = GetEnchantSlots()
                            if slots then
                                if SLOT:GetID() and (SLOT:GetID() ~= 17 or ArmoryUtils:IsForever() or ArmoryUtils:IsOffhandAWeapon(unit, 17)) and slots[SLOT:GetID()] then
                                    SLOT.autexte:SetText("|T130775:0:0:0:0|t")
                                else
                                    SLOT.autexte:SetText("")
                                end
                            else
                                SLOT.autexte:SetText("")
                            end
                        end
                    else
                        SLOT.autexte:SetText("")
                        SLOT.autextg:SetText("")
                    end

                    if color then
                        if C_Item and C_Item.GetItemUpgradeInfo then
                            local upgrade = C_Item.GetItemUpgradeInfo(Link)
                            if upgrade and upgrade.maxLevel > 0 and (upgrade.currentLevel ~= upgrade.maxLevel or not ArmoryUtils:DBGV("HIDEMAXUPGRADE", false)) then
                                SLOT.autextu:SetText(string.format("%s%s/%s", color.hex, upgrade.currentLevel, upgrade.maxLevel))
                            else
                                SLOT.autextu:SetText("")
                            end
                        end

                        if ilvl then
                            if slot == "AmmoSlot" then
                                local COUNT = _G["Character" .. slot .. "Count"]
                                if COUNT.hooked == nil then
                                    COUNT.hooked = true
                                    COUNT:SetFont(STANDARD_TEXT_FONT, 9, "THINOUTLINE")
                                    SLOT.maxDisplayCount = 999999
                                    COUNT:SetText(COUNT:GetText())
                                end
                            end

                            if slotId ~= 0 and slotId ~= 4 and slotId ~= 19 and not (slotId == 18 and HasNoRangedSlot()) and ilvl and ilvl > 1 then
                                count = count + 1
                                sum = sum + ilvl
                                if slotId == 16 and ShouldDoubleMainHand(unit, itemEquipLoc, subClassID) then
                                    sum = sum + ilvl
                                end
                            end
                            if ArmoryUtils:DBGV("ITEMLEVEL" .. unit, true) then
                                if not ArmoryUtils:IsAddOnLoaded("DejaCharacterStats") and ArmoryUtils:DBGV("ITEMLEVELNUMBER", true) and ilvl and ilvl > 1 then SLOT.autext:SetText(color.hex .. ilvl) end
                                local alpha = AUGlowAlpha
                                if color.r == 1 and color.g == 1 and color.b == 1 then alpha = alpha - 0.2 end
                                if rarity and rarity > 1 and ArmoryUtils:DBGV("ITEMLEVELBORDER", true) then
                                    SLOT.auborder:SetVertexColor(color.r, color.g, color.b, alpha)
                                else
                                    SLOT.auborder:SetVertexColor(1, 1, 1, 0)
                                end
                            else
                                SLOT.autext:SetText("")
                                SLOT.autexte:SetText("")
                                SLOT.autextg:SetText("")
                                SLOT.auborder:SetVertexColor(1, 1, 1, 0)
                            end
                        end
                    end
                else
                    SLOT.autext:SetText("")
                    SLOT.autexte:SetText("")
                    SLOT.autextg:SetText("")
                    SLOT.auborder:SetVertexColor(1, 1, 1, 0)
                    SLOT.auarmortext = nil
                    SLOT.austattext = nil
                    SLOT.auarmor:Hide()
                end
            end
        end

        local statsPaneValue = nil
        local statsPaneActive = CharacterFrame == nil or CharacterFrame.GetStatsPane == nil or CharacterFrame:GetStatsPane() == CharacterStatsPane
        if prefix == "Character" and statsPaneActive and CharacterStatsPane and CharacterStatsPane.ItemLevelFrame and CharacterStatsPane.ItemLevelFrame.Value then
            statsPaneValue = CharacterStatsPane.ItemLevelFrame.Value
            if frame.ilvl then frame.ilvl:SetText("") end
        end

        local hideFloatingItemLevel = prefix == "Character" and ArmoryUtils:IsForever()
        if hideFloatingItemLevel and frame.ilvl then frame.ilvl:SetText("") end

        if not hideFloatingItemLevel and statsPaneValue == nil and frame.ilvl == nil and ArmoryUtils:GetName(frame) then
            local mainFrame = _G[prefix .. "Frame"] or frame
            local anchor = _G[prefix .. "NameFrame"]
            local offset = 22
            if anchor == nil and mainFrame.TitleContainer then
                anchor = mainFrame.TitleContainer
                offset = 11
            end

            if anchor == nil then
                anchor = mainFrame
                offset = 4
            end

            local holder = CreateFrame("FRAME", nil, anchor)
            holder:SetSize(1, 1)
            holder:SetFrameLevel(anchor:GetFrameLevel() + 10)
            holder:SetPoint("BOTTOM", anchor, "TOP", 0, offset)
            frame.ilvl = holder:CreateFontString("ArmoryUtils.ilvl", "OVERLAY")
            frame.ilvl:SetFont(STANDARD_TEXT_FONT, 10, "THINOUTLINE")
            frame.ilvl:SetPoint("BOTTOM", holder, "BOTTOM", 0, 0)
            frame.ilvl:SetText("")
        end

        if count > 0 then
            local avgIlvl = nil
            if unit == "player" and GetAverageItemLevel then
                local _, equipped = GetAverageItemLevel()
                if not ArmoryUtils:IsSecret(equipped) and type(equipped) == "number" and equipped > 0 then
                    avgIlvl = equipped
                end
            end

            if avgIlvl == nil then
                local max = HasNoRangedSlot() and 16 or 17
                avgIlvl = sum / max
            end

            AUILVL = string.format("%0.2f", avgIlvl)
            if ArmoryUtils:GetAUILVL() then
                if statsPaneValue then
                    if characterIlvlHooked == false then
                        characterIlvlHooked = true
                        local setText = false
                        hooksecurefunc(statsPaneValue, "SetText", function(sel)
                            if setText then return end
                            setText = true
                            sel:SetText(ArmoryUtils:GetAUILVL())
                            setText = false
                        end)
                    end

                    statsPaneValue:SetText(ArmoryUtils:GetAUILVL())
                elseif frame.ilvl and not hideFloatingItemLevel then
                    frame.ilvl:SetText("|cFFFFFF00" .. ITEM_LEVEL_ABBR .. ": |r" .. ArmoryUtils:GetAUILVL())
                end
            end

            if unit ~= "player" then lastInspectGUID = nil end
        elseif statsPaneValue then
            if ArmoryUtils:GetAUILVL() then statsPaneValue:SetText(ArmoryUtils:GetAUILVL()) end
        elseif frame.ilvl and not hideFloatingItemLevel then
            frame.ilvl:SetText("|cFFFFFF00" .. ITEM_LEVEL_ABBR .. ": " .. "|cFFFF0000?")
        end
    end
end

function ArmoryUtils:PDUpdateItemInfos()
    ArmoryUtils:UpdateChar(PaperDollFrame, "player", "Character", ArmoryUtils.PDUpdateItemInfos)
end

local tab = {}
for i = 1, 20 do
    tinsert(tab, "ContainerFrame" .. i)
end

local bagSetups = {}
local bagUpdatePending = false
local bankOverlays = setmetatable({}, {
    __mode = "k"
})

local bankHooks = {}
local EqSets = {
    ["map"] = {},
    ["dirty"] = true,
    ["size"] = 14,
    ["gap"] = 1,
    ["pad"] = 1,
    ["positions"] = {
        ["TOPRIGHT"] = {
            ["point"] = "TOPRIGHT",
            ["dirX"] = -1,
            ["dirY"] = -1,
            ["padX"] = -1,
            ["padY"] = -1
        },
        ["TOPLEFT"] = {
            ["point"] = "TOPLEFT",
            ["dirX"] = 1,
            ["dirY"] = -1,
            ["padX"] = 1,
            ["padY"] = -1
        },
        ["BOTTOMRIGHT"] = {
            ["point"] = "BOTTOMRIGHT",
            ["dirX"] = -1,
            ["dirY"] = 1,
            ["padX"] = -1,
            ["padY"] = 1
        },
        ["BOTTOMLEFT"] = {
            ["point"] = "BOTTOMLEFT",
            ["dirX"] = 1,
            ["dirY"] = 1,
            ["padX"] = 1,
            ["padY"] = 1
        }
    },
    ["baganatorCorners"] = {
        ["top_right"] = "TOPRIGHT",
        ["top_left"] = "TOPLEFT",
        ["bottom_right"] = "BOTTOMRIGHT",
        ["bottom_left"] = "BOTTOMLEFT"
    },
    ["baganatorID"] = "armoryutils_equipment_sets",
    ["baganatorRegistered"] = false
}

function ArmoryUtils:HasEquipmentManager()
    if C_EquipmentSet == nil then return false end
    if C_EquipmentSet.GetEquipmentSetIDs == nil or C_EquipmentSet.GetEquipmentSetInfo == nil or C_EquipmentSet.GetItemLocations == nil then return false end
    if C_EquipmentSet.CanUseEquipmentSets then
        local ok, canUse = pcall(C_EquipmentSet.CanUseEquipmentSets)
        if ok then return canUse == true end
    end

    return true
end

function EqSets.GetMainBankSlot(invSlot)
    if type(invSlot) ~= "number" then return nil end
    if BankButtonIDToInvSlotID then
        local first = BankButtonIDToInvSlotID(1)
        if type(first) == "number" and invSlot >= first then return invSlot - first + 1 end
    end

    if BANK_CONTAINER_INVENTORY_OFFSET and invSlot > BANK_CONTAINER_INVENTORY_OFFSET then return invSlot - BANK_CONTAINER_INVENTORY_OFFSET end
    return invSlot
end

function EqSets.UnpackBagSlot(location)
    if type(location) ~= "number" or location <= 1 then return nil, nil end
    if EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION and location >= EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION then return nil, nil end
    if EquipmentManager_GetLocationData then
        local ok, data = pcall(EquipmentManager_GetLocationData, location)
        if not ok or type(data) ~= "table" or data.isVoidStorage then return nil, nil end
        if data.isBags and data.bag ~= nil and data.slot ~= nil then return data.bag, data.slot end
        if data.isBank and data.slot ~= nil then
            if data.bag ~= nil then return data.bag, data.slot end
            return BANK_CONTAINER or -1, EqSets.GetMainBankSlot(data.slot)
        end

        if not data.isPlayer and data.bag ~= nil and data.slot ~= nil then return data.bag, data.slot end
        return nil, nil
    elseif EquipmentManager_UnpackLocation then
        local ok, _, r2, r3, r4, r5, r6 = pcall(EquipmentManager_UnpackLocation, location)
        if not ok then return nil, nil end
        local bank, bags = r2, r3
        local voidStorage, slot, bag = false, nil, nil
        if type(r4) == "boolean" then
            voidStorage, slot, bag = r4, r5, r6
        else
            slot, bag = r4, r5
        end

        if voidStorage then return nil, nil end
        if bags and bag ~= nil and slot ~= nil then return bag, slot end
        if bank and slot ~= nil then
            if bag ~= nil then return bag, slot end
            return BANK_CONTAINER or -1, EqSets.GetMainBankSlot(slot)
        end
    end

    return nil, nil
end

function EqSets.Invalidate()
    EqSets.dirty = true
end

function EqSets.AddSetToMap(map, setID)
    local okInfo, _, iconFileID = pcall(C_EquipmentSet.GetEquipmentSetInfo, setID)
    if not okInfo then return end
    local icon = iconFileID
    if icon == nil or ArmoryUtils:IsSecret(icon) or icon == 0 or icon == "" then icon = 134400 end
    local okLocs, locations = pcall(C_EquipmentSet.GetItemLocations, setID)
    if not okLocs or type(locations) ~= "table" then return end
    local seenForSet = {}
    for _, location in pairs(locations) do
        local bagID, slotID = EqSets.UnpackBagSlot(location)
        if bagID ~= nil and slotID ~= nil then
            local seenKey = bagID * 1000 + slotID
            if not seenForSet[seenKey] then
                seenForSet[seenKey] = true
                local bagMap = map[bagID]
                if bagMap == nil then
                    bagMap = {}
                    map[bagID] = bagMap
                end

                local list = bagMap[slotID]
                if list == nil then
                    list = {}
                    bagMap[slotID] = list
                end

                tinsert(list, icon)
            end
        end
    end
end

function EqSets.EnsureMap()
    if not EqSets.dirty then return EqSets.map end
    EqSets.dirty = false
    local map = {}
    EqSets.map = map
    if not ArmoryUtils:HasEquipmentManager() then return map end
    if not ArmoryUtils:DBGV("SHOWEQUIPMENTSETS", false) then return map end
    local okIDs, setIDs = pcall(C_EquipmentSet.GetEquipmentSetIDs)
    if not okIDs or type(setIDs) ~= "table" then return map end
    for _, setID in ipairs(setIDs) do
        EqSets.AddSetToMap(map, setID)
    end

    return map
end

function EqSets.HideIcons(parent)
    if parent == nil or parent.auseticons == nil then return end
    for i = 1, #parent.auseticons do
        local entry = parent.auseticons[i]
        entry.bg:Hide()
        entry.icon:Hide()
    end
end

function EqSets.GetBadge(parent, index)
    parent.auseticons = parent.auseticons or {}
    local entry = parent.auseticons[index]
    if entry == nil then
        local bg = parent:CreateTexture(nil, "OVERLAY", nil, 2)
        if bg.SetColorTexture then
            bg:SetColorTexture(0, 0, 0, 0.9)
        else
            bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            bg:SetVertexColor(0, 0, 0, 0.9)
        end

        bg:SetSize(EqSets.size, EqSets.size)
        local icon = parent:CreateTexture(nil, "OVERLAY", nil, 3)
        icon:SetPoint("TOPLEFT", bg, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        entry = {
            ["bg"] = bg,
            ["icon"] = icon
        }

        parent.auseticons[index] = entry
    end

    return entry
end

function EqSets.RenderIcons(parent, icons, posKey, usePad, containerWidth)
    local cfg = EqSets.positions[posKey] or EqSets.positions["TOPRIGHT"]
    local width = containerWidth or (parent.GetWidth and parent:GetWidth()) or 37
    if not width or width <= 0 then width = 37 end
    local step = EqSets.size + EqSets.gap
    local pad = usePad and EqSets.pad or 0
    local perRow = math.max(1, math.floor((width - pad * 2 + EqSets.gap) / step))
    local padX = usePad and cfg.padX or 0
    local padY = usePad and cfg.padY or 0
    for idx = 1, #icons do
        local entry = EqSets.GetBadge(parent, idx)
        local col = (idx - 1) % perRow
        local row = math.floor((idx - 1) / perRow)
        local x = padX + cfg.dirX * col * step
        local y = padY + cfg.dirY * row * step
        entry.bg:ClearAllPoints()
        entry.bg:SetPoint(cfg.point, parent, cfg.point, x, y)
        entry.icon:SetTexture(icons[idx])
        entry.bg:Show()
        entry.icon:Show()
    end

    for idx = #icons + 1, #parent.auseticons do
        local entry = parent.auseticons[idx]
        entry.bg:Hide()
        entry.icon:Hide()
    end

    local usedCols = math.min(#icons, perRow)
    local usedRows = math.ceil(#icons / perRow)
    return usedCols * step - EqSets.gap, usedRows * step - EqSets.gap
end

function EqSets.Apply(parent, bagID, slotID, slotLink)
    if parent == nil then return end
    if bagID == nil or slotID == nil or not ArmoryUtils:HasEquipmentManager() or not ArmoryUtils:DBGV("SHOWEQUIPMENTSETS", false) then
        EqSets.HideIcons(parent)
        return
    end

    if slotLink == nil then slotLink = ArmoryUtils:GetContainerItemLink(bagID, slotID) end
    if not slotLink or ArmoryUtils:IsSecret(slotLink) then
        EqSets.HideIcons(parent)
        return
    end

    local map = EqSets.EnsureMap()
    local icons = map[bagID] and map[bagID][slotID]
    if icons == nil or #icons == 0 then
        EqSets.HideIcons(parent)
        return
    end

    local posKey = ArmoryUtils:DBGV("EQUIPMENTSETPOSITION", "TOPRIGHT")
    EqSets.RenderIcons(parent, icons, posKey, true)
end

function EqSets.GetBaganatorIcons(details)
    if type(details) ~= "table" then return nil end
    if type(details.setInfo) == "table" and #details.setInfo > 0 then
        local icons = {}
        for _, setEntry in ipairs(details.setInfo) do
            if type(setEntry) == "table" then
                local icon = setEntry.iconTexture
                if icon == nil or ArmoryUtils:IsSecret(icon) or icon == 0 or icon == "" then icon = 134400 end
                tinsert(icons, icon)
            end
        end

        if #icons > 0 then return icons end
    end

    local loc = details.itemLocation
    if type(loc) == "table" then
        local bagID, slotID = loc.bagID, loc.slotIndex
        if (bagID == nil or slotID == nil) and loc.GetBagAndSlot then
            local ok, b, s = pcall(loc.GetBagAndSlot, loc)
            if ok then bagID, slotID = b, s end
        end

        if bagID ~= nil and slotID ~= nil then
            local map = EqSets.EnsureMap()
            local icons = map[bagID] and map[bagID][slotID]
            if icons and #icons > 0 then return icons end
        end
    end

    return nil
end

function EqSets.UpdateBaganatorWidget(cornerFrame, details)
    if cornerFrame == nil then return false end
    if not ArmoryUtils:HasEquipmentManager() or not ArmoryUtils:DBGV("SHOWEQUIPMENTSETS", false) then
        EqSets.HideIcons(cornerFrame)
        return false
    end

    local icons = EqSets.GetBaganatorIcons(details)
    if icons == nil or #icons == 0 then
        EqSets.HideIcons(cornerFrame)
        return false
    end

    local corner = Baganator and Baganator.API and Baganator.API.GetCurrentCornerForWidget and Baganator.API.GetCurrentCornerForWidget(EqSets.baganatorID)
    local posKey = (corner and EqSets.baganatorCorners[corner]) or ArmoryUtils:DBGV("EQUIPMENTSETPOSITION", "TOPRIGHT")
    local holder = cornerFrame.GetParent and cornerFrame:GetParent()
    local holderWidth = holder and holder.GetWidth and holder:GetWidth() or 37
    local w, h = EqSets.RenderIcons(cornerFrame, icons, posKey, false, holderWidth)
    cornerFrame:SetSize(w, h)
    return true
end

function EqSets.InitBaganatorWidget(itemButton)
    local cornerFrame = CreateFrame("FRAME", nil, itemButton)
    cornerFrame:SetSize(EqSets.size, EqSets.size)
    cornerFrame:EnableMouse(false)
    cornerFrame.padding = 0.5
    return cornerFrame
end

function EqSets.RefreshBaganator()
    if not EqSets.baganatorRegistered then return end
    if Baganator and Baganator.API and Baganator.API.RequestItemButtonsRefresh then
        local reason = Baganator.Constants and Baganator.Constants.RefreshReason and Baganator.Constants.RefreshReason.ItemWidgets
        if reason then
            pcall(Baganator.API.RequestItemButtonsRefresh, {reason})
        else
            pcall(Baganator.API.RequestItemButtonsRefresh)
        end
    end
end

function EqSets.RegisterBaganator()
    if EqSets.baganatorRegistered then return true end
    if not ArmoryUtils:HasEquipmentManager() then return false end
    if not (Baganator and Baganator.API and Baganator.API.RegisterCornerWidget) then return false end
    local label = "ArmoryUtils: " .. ArmoryUtils:Trans("LID_EQUIPMENTSETS")
    local ok = pcall(Baganator.API.RegisterCornerWidget, label, EqSets.baganatorID, EqSets.UpdateBaganatorWidget, EqSets.InitBaganatorWidget, {
        ["corner"] = "top_right",
        ["priority"] = 1
    }, true)

    if ok then EqSets.baganatorRegistered = true end
    return EqSets.baganatorRegistered
end

function ArmoryUtils:UpdateEquipmentSets()
    EqSets.Invalidate()
    ArmoryUtils:UpdateBagsIlvl()
    EqSets.RefreshBaganator()
end

local function GetBankPanels()
    local panels = {}
    local seen = {}
    local candidates = {BankPanel, BankFrame and BankFrame.BankPanel, AccountBankPanel, BankFrame and BankFrame.AccountBankPanel}
    for i = 1, 4 do
        local panel = candidates[i]
        if panel and not seen[panel] then
            seen[panel] = true
            tinsert(panels, panel)
        end
    end

    return panels
end

local function IsAnyBankShown()
    if BankFrame and BankFrame:IsShown() then return true end
    for _, panel in ipairs(GetBankPanels()) do
        if panel:IsShown() then return true end
    end

    return false
end

local function IsAnyBagOrBankShown()
    if IsAnyBankShown() then return true end
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then return true end
    for _, bagName in pairs(tab) do
        local bag = _G[bagName]
        if bag and bag:IsShown() then return true end
    end

    return false
end

local function GetBankButtonBagSlot(button)
    if not button then return nil, nil end
    local bagID = button.GetBankTabID and button:GetBankTabID() or (button.GetBagID and button:GetBagID())
    local slotID = button.GetContainerSlotID and button:GetContainerSlotID() or (button.GetID and button:GetID())
    return bagID, slotID
end

local function GetBankOverlay(button)
    local overlay = bankOverlays[button]
    if overlay == nil then
        overlay = CreateFrame("FRAME", nil, button)
        overlay:SetAllPoints(button)
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 10)
        overlay:EnableMouse(false)
        overlay.autext = overlay:CreateFontString(nil, "OVERLAY")
        if overlay.autext.SetDrawLayer then overlay.autext:SetDrawLayer("OVERLAY", 7) end
        local fs = (type(AUTAB) == "table" and AUTAB["ILVLFONTSIZE"]) or 11
        overlay.autext:SetFont(STANDARD_TEXT_FONT, fs, "OUTLINE")
        overlay.autext:SetShadowOffset(1, -1)
        overlay.autext:SetPoint("TOP", overlay, "TOP", 0, 0)
        overlay.auborder = overlay:CreateTexture(nil, "OVERLAY")
        overlay.auborder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        overlay.auborder:SetBlendMode("ADD")
        overlay.auborder:SetAlpha(1)
        overlay.auborder:SetVertexColor(1, 1, 1, 0)
        overlay.auborder:SetPoint("CENTER")
        ArmoryUtils:AddIlvlText(overlay.autext)
        bankOverlays[button] = overlay
    end

    overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 10)
    if not overlay.auSized then
        local name = ArmoryUtils:GetName(button)
        local NormalTexture = button.NormalTexture or (name and _G[name .. "NormalTexture"])
        local sw, sh
        if NormalTexture and NormalTexture.GetSize then sw, sh = NormalTexture:GetSize() end
        if not sw or sw <= 0 or not sh or sh <= 0 then
            local bw, bh = button:GetSize()
            if bw and bw > 0 and bh and bh > 0 then
                sw = bw * 1.65
                sh = bh * 1.65
            end
        end

        if sw and sw > 0 and sh and sh > 0 then
            overlay.auborder:SetWidth(sw)
            overlay.auborder:SetHeight(sh)
            overlay.auSized = true
        else
            overlay.auborder:SetWidth(62)
            overlay.auborder:SetHeight(62)
        end
    end

    return overlay
end

local function ApplyContainerItemIlvl(autext, auborder, bagID, slotID, slotLink)
    if slotLink == nil and bagID ~= nil and slotID ~= nil then slotLink = ArmoryUtils:GetContainerItemLink(bagID, slotID) end
    if slotLink and not ArmoryUtils:IsSecret(slotLink) then
        local _, _, rarity, _, _, _, _, _, _, _, _, classID, subclassID = ArmoryUtils:GetItemInfo(slotLink)
        if classID == nil and ArmoryUtils.GetItemInfoInstant then _, _, _, _, _, classID, subclassID = ArmoryUtils:GetItemInfoInstant(slotLink) end
        if rarity == nil and bagID ~= nil and slotID ~= nil then
            local info = ArmoryUtils:GetContainerItemInfo(bagID, slotID)
            if type(info) == "table" and not ArmoryUtils:IsSecret(info.quality) then rarity = info.quality end
        end

        local ilvl = ArmoryUtils:GetDetailedItemLevelInfo(slotLink)
        if (ilvl == nil or ArmoryUtils:IsSecret(ilvl)) and bagID ~= nil and slotID ~= nil and ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item and C_Item.DoesItemExist and C_Item.GetCurrentItemLevel then
            local loc = ItemLocation:CreateFromBagAndSlot(bagID, slotID)
            if loc and C_Item.DoesItemExist(loc) then ilvl = C_Item.GetCurrentItemLevel(loc) end
        end

        if ArmoryUtils:IsSecret(ilvl) then ilvl = nil end
        if ArmoryUtils:IsSecret(rarity) then rarity = nil end
        if ArmoryUtils:IsSecret(classID) then classID = nil end
        if ArmoryUtils:IsSecret(subclassID) then subclassID = nil end
        local color = rarity and ITEM_QUALITY_COLORS[rarity]
        if ilvl and color and ArmoryUtils:DBGV("ITEMLEVEL", true) then
            if not ArmoryUtils:IsAddOnLoaded("DejaCharacterStats") and ArmoryUtils:DBGV("ITEMLEVELNUMBER", true) and (AUClassIDs[classID] or (classID == 15 and AUSubClassIDs15[subclassID])) and ilvl > 1 then
                autext:SetText(color.hex .. ilvl)
            else
                autext:SetText("")
            end

            local alpha = AUGlowAlpha
            if color.r == 1 and color.g == 1 and color.b == 1 then alpha = alpha - 0.2 end
            if rarity and rarity > 1 and ArmoryUtils:DBGV("ITEMLEVELBORDER", true) then
                auborder:SetVertexColor(color.r, color.g, color.b, alpha)
            else
                auborder:SetVertexColor(1, 1, 1, 0)
            end
        else
            autext:SetText("")
            auborder:SetVertexColor(1, 1, 1, 0)
        end
    else
        autext:SetText("")
        auborder:SetVertexColor(1, 1, 1, 0)
    end
end

local function HookBankPanel(panel)
    if not panel or bankHooks[panel] then return end
    bankHooks[panel] = true
    if panel.HookScript then
        panel:HookScript("OnShow", function(sel)
            EqSets.Invalidate()
            ArmoryUtils:UpdateBankPanel(sel, true)
        end)
    end

    if panel.GenerateItemSlotsForSelectedTab then
        hooksecurefunc(panel, "GenerateItemSlotsForSelectedTab", function(sel)
            EqSets.Invalidate()
            ArmoryUtils:UpdateBankPanel(sel, true)
        end)
    end

    if panel.RefreshAllItemsForSelectedTab then
        hooksecurefunc(panel, "RefreshAllItemsForSelectedTab", function(sel)
            EqSets.Invalidate()
            ArmoryUtils:UpdateBankPanel(sel, true)
        end)
    end

    if panel.RefreshBankPanel then
        hooksecurefunc(panel, "RefreshBankPanel", function(sel)
            EqSets.Invalidate()
            ArmoryUtils:UpdateBankPanel(sel, true)
        end)
    end
end

function ArmoryUtils:UpdateBankButton(button, bagID, slotID)
    if not button then return end
    local slotLink = nil
    if bagID ~= nil and slotID ~= nil then slotLink = ArmoryUtils:GetContainerItemLink(bagID, slotID) end
    local overlay = bankOverlays[button]
    if overlay == nil then
        if not slotLink or ArmoryUtils:IsSecret(slotLink) then return end
        overlay = GetBankOverlay(button)
    else
        overlay:SetFrameLevel((button:GetFrameLevel() or 0) + 10)
    end

    ApplyContainerItemIlvl(overlay.autext, overlay.auborder, bagID, slotID, slotLink)
    EqSets.Apply(overlay, bagID, slotID, slotLink)
end

function ArmoryUtils:UpdateBankPanel(panel, force)
    if not panel or not panel.EnumerateValidItems then return end
    if not force and panel.IsShown and not panel:IsShown() then return end
    local canUseBank = true
    if C_Bank and C_Bank.CanUseBank and panel.GetActiveBankType then
        local bankType = panel:GetActiveBankType()
        if bankType ~= nil then canUseBank = C_Bank.CanUseBank(bankType) end
    end

    for a, b in panel:EnumerateValidItems() do
        local itemButton = type(b) == "table" and b or a
        if type(itemButton) == "table" then
            if canUseBank then
                local bagID, slotID = GetBankButtonBagSlot(itemButton)
                ArmoryUtils:UpdateBankButton(itemButton, bagID, slotID)
            else
                ArmoryUtils:UpdateBankButton(itemButton, nil, nil)
            end
        end
    end
end

function ArmoryUtils:UpdateBankIlvl()
    EqSets.Invalidate()
    for _, panel in ipairs(GetBankPanels()) do
        ArmoryUtils:UpdateBankPanel(panel, false)
    end

    if BankFrame and BankFrame:IsShown() and _G["BankFrameItem1"] then
        local bankBagID = BANK_CONTAINER or -1
        local numSlots = NUM_BANKGENERIC_SLOTS or ArmoryUtils:GetContainerNumSlots(bankBagID) or 28
        for i = 1, numSlots do
            local btn = _G["BankFrameItem" .. i]
            if btn and not btn.isBag then ArmoryUtils:UpdateBankButton(btn, bankBagID, i) end
        end
    end

    if ReagentBankFrame and ReagentBankFrame:IsShown() and _G["ReagentBankFrameItem1"] then
        local reagentBagID = REAGENTBANK_CONTAINER or -3
        local numSlots = ArmoryUtils:GetContainerNumSlots(reagentBagID) or 98
        for i = 1, numSlots do
            local btn = _G["ReagentBankFrameItem" .. i]
            if btn and not btn.isBag then ArmoryUtils:UpdateBankButton(btn, reagentBagID, i) end
        end
    end
end

function ArmoryUtils:InitBankHooks()
    for _, panel in ipairs(GetBankPanels()) do
        HookBankPanel(panel)
    end

    if not bankHooks.mixin then
        if BankPanelItemButtonMixin and BankPanelItemButtonMixin.Refresh then
            bankHooks.mixin = true
            hooksecurefunc(BankPanelItemButtonMixin, "Refresh", function(sel)
                local bagID, slotID = GetBankButtonBagSlot(sel)
                ArmoryUtils:UpdateBankButton(sel, bagID, slotID)
            end)
        elseif AccountBankPanelItemButtonMixin and AccountBankPanelItemButtonMixin.Refresh then
            bankHooks.mixin = true
            hooksecurefunc(AccountBankPanelItemButtonMixin, "Refresh", function(sel)
                local bagID, slotID = GetBankButtonBagSlot(sel)
                ArmoryUtils:UpdateBankButton(sel, bagID, slotID)
            end)
        end
    end

    if not bankHooks.bankFrame and BankFrame then
        bankHooks.bankFrame = true
        BankFrame:HookScript("OnShow", function()
            ArmoryUtils:InitBankHooks()
            ArmoryUtils:UpdateBankIlvl()
        end)
    end

    if not bankHooks.reagentFrame and ReagentBankFrame then
        bankHooks.reagentFrame = true
        ReagentBankFrame:HookScript("OnShow", function() ArmoryUtils:UpdateBankIlvl() end)
    end

    if not bankHooks.legacyUpdate and BankFrameItemButton_Update then
        bankHooks.legacyUpdate = true
        hooksecurefunc("BankFrameItemButton_Update", function(button)
            if button and not button.isBag and button.GetID then
                local slotID = button:GetID()
                local parent = button:GetParent()
                local bagID = nil
                if ReagentBankFrame and parent == ReagentBankFrame then
                    bagID = REAGENTBANK_CONTAINER or -3
                elseif slotID and _G["BankFrameItem" .. slotID] == button then
                    bagID = BANK_CONTAINER or -1
                end

                if bagID then ArmoryUtils:UpdateBankButton(button, bagID, slotID) end
            end
        end)
    end
end

function ArmoryUtils:UpdateBagsIlvl(event)
    EqSets.Invalidate()
    if ContainerFrameCombinedBags then
        if bagSetups[ContainerFrameCombinedBags] == nil then
            bagSetups[ContainerFrameCombinedBags] = true
            ContainerFrameCombinedBags:HookScript("OnShow", function(sel)
                EqSets.Invalidate()
                ArmoryUtils:UpdateBag(ContainerFrameCombinedBags)
            end)
        end

        ArmoryUtils:UpdateBag(ContainerFrameCombinedBags)
    end

    for x, bagName in pairs(tab) do
        local bag = _G[bagName]
        if bag then
            if bagSetups[bag] == nil then
                bagSetups[bag] = true
                bag:HookScript("OnShow", function(sel)
                    EqSets.Invalidate()
                    ArmoryUtils:UpdateBag(bag, x - 1)
                end)
            end

            ArmoryUtils:UpdateBag(bag, x - 1)
        end
    end

    ArmoryUtils:UpdateBankIlvl()
end

function ArmoryUtils:UpdateBagItem(bagID, size, SLOT, i)
    if SLOT then
        local slotID = i
        ArmoryUtils:AddIlvl(nil, SLOT, slotID)
        if SLOT.auinfo and SLOT.GetSize then
            local bw, bh = SLOT:GetSize()
            if bw and bw > 0 and bh and bh > 0 and (SLOT.auinfo:GetWidth() ~= bw or SLOT.auinfo:GetHeight() ~= bh) then SLOT.auinfo:SetSize(bw, bh) end
        end

        local slotLink = nil
        if bagID ~= nil and slotID ~= nil then slotLink = ArmoryUtils:GetContainerItemLink(bagID, slotID) end
        ApplyContainerItemIlvl(SLOT.autext, SLOT.auborder, bagID, slotID, slotLink)
        EqSets.Apply(SLOT.auinfo, bagID, slotID, slotLink)
    end
end

function ArmoryUtils:UpdateEquipmentFlyout()
    local flyout = EquipmentFlyoutFrame
    if not flyout or not flyout.button or not flyout.buttons then return end
    local settings = flyout.button:GetParent().flyoutSettings
    for _, button in ipairs(flyout.buttons) do
        if button:IsShown() then
            ArmoryUtils:AddIlvl(nil, button, button.id)
            button.auinfo:SetFrameLevel(button:GetFrameLevel() + 10)
            button.autext:SetText("")
            button.auborder:SetVertexColor(1, 1, 1, 0)
            local link
            local location = button.location
            if settings and settings.useItemLocation then
                if location and location:IsValid() and C_Item and C_Item.GetItemLink then link = C_Item.GetItemLink(location) end
            elseif type(location) == "number" and location >= 0 and (not EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION or location < EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION) then
                local bags, slot, bag
                if EquipmentManager_GetLocationData then
                    local data = EquipmentManager_GetLocationData(location)
                    bags, slot, bag = data.isBags, data.slot, data.bag
                elseif EquipmentManager_UnpackLocation then
                    local data = {EquipmentManager_UnpackLocation(location)}
                    bags = data[3]
                    if type(data[4]) == "boolean" then
                        if not data[4] then slot, bag = data[5], data[6] end
                    else
                        slot, bag = data[4], data[5]
                    end
                end
                if slot then
                    if bags then
                        link = ArmoryUtils:GetContainerItemLink(bag, slot)
                    else
                        link = GetInventoryItemLink("player", slot)
                    end
                end
            end
            if link and ArmoryUtils:DBGV("ITEMLEVEL", true) then
                local _, _, rarity = ArmoryUtils:GetItemInfo(link)
                local level = ArmoryUtils:GetDetailedItemLevelInfo(link)
                local color = rarity and ITEM_QUALITY_COLORS[rarity]
                if color then
                    if level and level > 1 and ArmoryUtils:DBGV("ITEMLEVELNUMBER", true) and not ArmoryUtils:IsAddOnLoaded("DejaCharacterStats") then button.autext:SetText(color.hex .. level) end
                    if rarity > 1 and ArmoryUtils:DBGV("ITEMLEVELBORDER", true) then
                        button.auborder:SetVertexColor(color.r, color.g, color.b, AUGlowAlpha)
                    end
                end
            end
        end
    end
end

function ArmoryUtils:UpdateBag(bag, id)
    local name = ArmoryUtils:GetName(bag)
    local bagID = bag:GetID()
    if GetCVarBool("combinedBags") then
        if id and id < 5 then return end
        bagID = bag:GetBagID()
    end

    local size = ArmoryUtils:GetContainerNumSlots(bagID)
    if bag.Items then
        for i, itemButton in bag:EnumerateValidItems() do
            if itemButton then ArmoryUtils:UpdateBagItem(itemButton:GetBagID(), size, itemButton, itemButton:GetID()) end
        end
    else
        for i = 1, size do
            local SLOT = _G[name .. "Item" .. i]
            if GetCVarBool("combinedBags") then SLOT = _G[name .. "Item" .. i] end
            ArmoryUtils:UpdateBagItem(bagID, size, SLOT, SLOT:GetID())
        end
    end
end

function ArmoryUtils:CheckInspectSlot(slot)
    if HasNoRangedSlot() then return slot ~= "AmmoSlot" and slot ~= "ShirtSlot" and slot ~= "TabardSlot" and slot ~= "RangedSlot" end
    return slot ~= "AmmoSlot" and slot ~= "ShirtSlot" and slot ~= "TabardSlot"
end

function ArmoryUtils:IFUpdateItemInfos()
    if InspectFrame and InspectFrame.unit then
        ArmoryUtils:UpdateChar(InspectPaperDollFrame, InspectFrame.unit, "Inspect", ArmoryUtils.IFUpdateItemInfos)
    else
        C_Timer.After(0.1, function() ArmoryUtils:IFUpdateItemInfos() end)
    end
end

function ArmoryUtils:WaitForInspectFrame()
    if InspectPaperDollFrame == nil then
        ArmoryUtils:After(0.16, function() ArmoryUtils:WaitForInspectFrame() end, "ArmoryUtils.IFUpdateItemInfos 2")
        return
    end

    IFThink = CreateFrame("FRAME")
    for i, slot in pairs(AUCharSlots) do
        ArmoryUtils:AddIlvl("Inspect", _G["Inspect" .. slot], i)
    end

    local inspect = false
    ArmoryUtils:RegisterEvent(IFThink, "INSPECT_READY")
    ArmoryUtils:OnEvent(IFThink, function(sel, event, guid, ...)
        if inspect then return end
        inspect = true
        pcall(function() ArmoryUtils:IFUpdateItemInfos() end)
        inspect = false
    end, "IFThink")
end

local itemLevelScrollBaseX = 10
local itemLevelScrollBaseY = -8
local itemLevelShiftingScroll = false

local function IsEllesmereStatsStyled()
    if not ArmoryUtils:IsAddOnLoaded("EllesmereUIBlizzardSkin") then return false end
    local eui = _G.EllesmereUI
    if not eui then return false end
    if type(eui.BlizzWindowSkinsKilled) == "function" and eui.BlizzWindowSkinsKilled() then return false end
    local db = _G.EllesmereUIDB
    if type(db) == "table" then
        if db.themedCharacterSheet == false then return false end
        if type(db.blizzWindowSkinStyles) == "table" and db.blizzWindowSkinStyles.charsheet == "blizzard" then return false end
    end

    return true
end

local function CaptureRegionState(region)
    if not region then return nil end
    local points = {}
    if region.GetNumPoints and region.GetPoint then
        for i = 1, region:GetNumPoints() do
            points[i] = {region:GetPoint(i)}
        end
    end

    local font, size, flags
    if region.GetFont then font, size, flags = region:GetFont() end
    local r, g, b, a
    if region.GetTextColor then r, g, b, a = region:GetTextColor() end
    return {
        points = points,
        font = font,
        size = size,
        flags = flags,
        r = r,
        g = g,
        b = b,
        a = a
    }
end

local function RestoreRegionState(region, state)
    if not region or not state then return end
    if region.ClearAllPoints and region.SetPoint and #state.points > 0 then
        region:ClearAllPoints()
        for _, p in ipairs(state.points) do
            region:SetPoint(unpack(p, 1, 5))
        end
    end

    if state.font and region.SetFont then region:SetFont(state.font, state.size or 12, state.flags or "") end
    if state.r and region.SetTextColor then region:SetTextColor(state.r, state.g, state.b, state.a or 1) end
end

local function ApplyItemLevelCategoryStyle(category, isEllesmere)
    if not category then return end
    local header = category.Header
    local rows = {category.Possible, category.Equipped}
    if isEllesmere then
        local eui = _G.EllesmereUI
        local fontPath = (eui and type(eui.GetFontPath) == "function" and eui.GetFontPath("blizzardSkin")) or STANDARD_TEXT_FONT
        local es = category.GetEffectiveScale and category:GetEffectiveScale() or 1
        if not es or es <= 0 then es = 1 end
        local perfect = eui and eui.PP and eui.PP.perfect or 1
        local px = perfect / es
        local r, g, b = 0.65, 0.45, 1.0
        for _, texInfo in ipairs(category.auNativeHeaderTextures) do
            texInfo.region:SetAlpha(0)
        end

        if header.Background then header.Background:SetAlpha(0) end
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", category, "TOPLEFT", 0, 0)
        header:SetPoint("TOPRIGHT", category, "TOPRIGHT", 0, 0)
        header:SetHeight(22)
        if header.Title then
            header.Title:ClearAllPoints()
            header.Title:SetPoint("CENTER", header, "CENTER", 0, 0)
            header.Title:SetFont(fontPath, 11, "")
            header.Title:SetTextColor(r, g, b, 1)
        end

        header.auLeftBar:SetColorTexture(r, g, b, 0.8)
        header.auLeftBar:SetHeight(px)
        header.auLeftBar:Show()
        header.auRightBar:SetColorTexture(r, g, b, 0.8)
        header.auRightBar:SetHeight(px)
        header.auRightBar:Show()
        for idx, row in ipairs(rows) do
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", category, "TOPLEFT", 0, -(22 + (idx - 1) * 20))
            row:SetPoint("TOPRIGHT", category, "TOPRIGHT", 0, -(22 + (idx - 1) * 20))
            row:SetHeight(20)
            if row.Background then row.Background:Hide() end
            if row.Label then
                row.Label:ClearAllPoints()
                row.Label:SetPoint("LEFT", row, "LEFT", 8, 0)
                row.Label:SetFont(fontPath, 11, "")
                row.Label:SetTextColor(0.7, 0.7, 0.7, 0.8)
            end

            if row.Value then
                row.Value:ClearAllPoints()
                row.Value:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                row.Value:SetFont(fontPath, 11, "")
                row.Value:SetTextColor(r, g, b, 1)
            end

            row.auDivider:SetColorTexture(1, 1, 1, 0.06)
            row.auDivider:SetHeight(px)
            row.auDivider:Show()
        end
    else
        for _, texInfo in ipairs(category.auNativeHeaderTextures) do
            texInfo.region:SetAlpha(texInfo.alpha)
        end

        header.auLeftBar:Hide()
        header.auRightBar:Hide()
        header:ClearAllPoints()
        header:SetPoint("TOP", category, "TOP", 0, 0)
        header:SetHeight(category.auNativeHeaderHeight)
        RestoreRegionState(header.Title, category.auNativeTitleState)
        category.Possible:ClearAllPoints()
        category.Possible:SetPoint("TOP", header, "BOTTOM", 0, 0)
        category.Possible:SetHeight(category.auNativeRowHeight)
        category.Equipped:ClearAllPoints()
        category.Equipped:SetPoint("TOP", category.Possible, "BOTTOM", 0, 0)
        category.Equipped:SetHeight(category.auNativeRowHeight)
        if category.Possible.Background then category.Possible.Background:Show() end
        if category.Equipped.Background then category.Equipped.Background:Hide() end
        for _, row in ipairs(rows) do
            row.auDivider:Hide()
            RestoreRegionState(row.Label, row.auNativeLabelState)
            RestoreRegionState(row.Value, row.auNativeValueState)
        end
    end
end

function ArmoryUtils:LayoutItemLevelCategory()
    local pane = CharacterStatsPaneScrollBox
    local category = ArmoryUtils.itemLevelCategory
    if not pane or not pane.ScrollBox or not category then return end
    local enabled = ArmoryUtils:DBGV("SHOWITEMLEVELCATEGORY", true)
    local isEllesmere = IsEllesmereStatsStyled()
    local height = isEllesmere and 62 or 86
    local rightInset = isEllesmere and -itemLevelScrollBaseX or -30
    ApplyItemLevelCategoryStyle(category, isEllesmere)
    if enabled then
        category:ClearAllPoints()
        category:SetPoint("TOPLEFT", pane, "TOPLEFT", itemLevelScrollBaseX, itemLevelScrollBaseY)
        category:SetPoint("TOPRIGHT", pane, "TOPRIGHT", rightInset, itemLevelScrollBaseY)
        category:SetHeight(height)
        category:Show()
    else
        category:Hide()
    end

    if not (pane.ScrollBox.IsProtected and pane.ScrollBox:IsProtected() and InCombatLockdown()) then
        local targetY = enabled and (itemLevelScrollBaseY - height) or itemLevelScrollBaseY
        itemLevelShiftingScroll = true
        pane.ScrollBox:SetPoint("TOPLEFT", pane, "TOPLEFT", itemLevelScrollBaseX, targetY)
        itemLevelShiftingScroll = false
    end
end

function ArmoryUtils:UpdateItemLevelCategory()
    local category = ArmoryUtils.itemLevelCategory
    if not category then return end
    local possible, equipped
    if GetAverageItemLevel then possible, equipped = GetAverageItemLevel() end
    if ArmoryUtils:IsSecret(possible) then possible = nil end
    if ArmoryUtils:IsSecret(equipped) then equipped = nil end
    if type(equipped) ~= "number" then equipped = tonumber(ArmoryUtils:GetAUILVL()) end
    category.Header.Title:SetText(ArmoryUtils:Trans("LID_ITEMLEVELCATEGORY"))
    category.Equipped.Label:SetText(format(STAT_FORMAT, ArmoryUtils:Trans("LID_ITEMLEVELEQUIPPED")))
    category.Equipped.Value:SetText(type(equipped) == "number" and tostring(math.floor(equipped)) or "-")
    category.Possible.Label:SetText(format(STAT_FORMAT, ArmoryUtils:Trans("LID_ITEMLEVELOVERALL")))
    category.Possible.Value:SetText(type(possible) == "number" and tostring(math.floor(possible)) or "-")
    category.Equipped.tooltip = "|cffffffff" .. format(STAT_FORMAT, ArmoryUtils:Trans("LID_ITEMLEVELEQUIPPED")) .. " " .. (type(equipped) == "number" and string.format("%.2f", equipped) or "-") .. "|r"
    category.Equipped.tooltip2 = ArmoryUtils:Trans("LID_ITEMLEVELEQUIPPEDTT")
    category.Possible.tooltip = "|cffffffff" .. format(STAT_FORMAT, ArmoryUtils:Trans("LID_ITEMLEVELOVERALL")) .. " " .. (type(possible) == "number" and string.format("%.2f", possible) or "-") .. "|r"
    category.Possible.tooltip2 = ArmoryUtils:Trans("LID_ITEMLEVELOVERALLTT")
end

function ArmoryUtils:InitItemLevelCategory()
    local pane = CharacterStatsPaneScrollBox
    if not ArmoryUtils:IsForever() or not pane or not pane.ScrollBox or ArmoryUtils.itemLevelCategory then return end
    if pane.ScrollBox.GetNumPoints and pane.ScrollBox.GetPoint then
        for i = 1, pane.ScrollBox:GetNumPoints() do
            local p, rel, _, x, y = pane.ScrollBox:GetPoint(i)
            if p == "TOPLEFT" and (rel == nil or rel == pane) and type(x) == "number" and type(y) == "number" and not ArmoryUtils:IsSecret(x) and not ArmoryUtils:IsSecret(y) then
                itemLevelScrollBaseX = x
                itemLevelScrollBaseY = y
                break
            end
        end
    end

    local category = CreateFrame("Frame", nil, pane)
    ArmoryUtils.itemLevelCategory = category
    category.Header = CreateFrame("Frame", nil, category, "CharacterStatFrameCategoryTemplate")
    category.auNativeHeaderHeight = category.Header.GetHeight and category.Header:GetHeight() or 40
    category.auNativeTitleState = CaptureRegionState(category.Header.Title)
    category.auNativeHeaderTextures = {}
    if category.Header.GetRegions then
        for _, region in ipairs({category.Header:GetRegions()}) do
            if region and region.IsObjectType and region:IsObjectType("Texture") then
                tinsert(category.auNativeHeaderTextures, {
                    region = region,
                    alpha = region.GetAlpha and region:GetAlpha() or 1
                })
            end
        end
    end

    category.Header.auLeftBar = category.Header:CreateTexture(nil, "ARTWORK")
    category.Header.auLeftBar:SetPoint("LEFT", category.Header, "LEFT", 8, 0)
    category.Header.auLeftBar:SetPoint("RIGHT", category.Header.Title, "LEFT", -6, 0)
    category.Header.auLeftBar:Hide()
    category.Header.auRightBar = category.Header:CreateTexture(nil, "ARTWORK")
    category.Header.auRightBar:SetPoint("LEFT", category.Header.Title, "RIGHT", 6, 0)
    category.Header.auRightBar:SetPoint("RIGHT", category.Header, "RIGHT", -8, 0)
    category.Header.auRightBar:Hide()
    category.Possible = CreateFrame("Frame", nil, category, "CharacterStatFrameScrollBoxLabelElementTemplate")
    category.Equipped = CreateFrame("Frame", nil, category, "CharacterStatFrameScrollBoxLabelElementTemplate")
    category.auNativeRowHeight = category.Possible.GetHeight and category.Possible:GetHeight() or 22
    for _, row in ipairs({category.Possible, category.Equipped}) do
        row:EnableMouse(true)
        row.auNativeLabelState = CaptureRegionState(row.Label)
        row.auNativeValueState = CaptureRegionState(row.Value)
        row.auDivider = row:CreateTexture(nil, "ARTWORK")
        row.auDivider:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 0)
        row.auDivider:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 0)
        row.auDivider:Hide()
    end

    hooksecurefunc(pane.ScrollBox, "SetPoint", function(sel, point, relativeTo, relativePoint, x, y)
        if itemLevelShiftingScroll or point ~= "TOPLEFT" then return end
        local nx, ny = x, y
        if type(relativeTo) == "number" then
            nx, ny = relativeTo, relativePoint
        elseif relativeTo ~= nil and relativeTo ~= pane then
            return
        end

        if type(nx) == "number" and type(ny) == "number" and not ArmoryUtils:IsSecret(nx) and not ArmoryUtils:IsSecret(ny) then
            itemLevelScrollBaseX = nx
            itemLevelScrollBaseY = ny
            ArmoryUtils:LayoutItemLevelCategory()
        end
    end)

    pane:HookScript("OnShow", function()
        ArmoryUtils:LayoutItemLevelCategory()
        ArmoryUtils:UpdateItemLevelCategory()
    end)

    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_AVG_ITEM_LEVEL_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED"}) do
        ArmoryUtils:RegisterEvent(events, event)
    end

    events:SetScript("OnEvent", function()
        if pane:IsShown() then ArmoryUtils:UpdateItemLevelCategory() end
    end)

    ArmoryUtils:LayoutItemLevelCategory()
    ArmoryUtils:UpdateItemLevelCategory()
end
function ArmoryUtils:InitItemLevel()
    ArmoryUtils:InitItemLevelCategory()
    if ArmoryUtils:DBGV("ITEMLEVELSYSTEM", true) and PaperDollFrame then
        for i, slot in pairs(AUCharSlots) do
            ArmoryUtils:AddIlvl("Character", _G["Character" .. slot], i)
        end

        if PaperDollFrame then PaperDollFrame:HookScript("OnShow", function() ArmoryUtils:After(0.33, function() ArmoryUtils:PDUpdateItemInfos() end, "PaperDollFrameOnShow") end) end
        if EquipmentFlyout_UpdateItems then
            hooksecurefunc("EquipmentFlyout_UpdateItems", function() ArmoryUtils:UpdateEquipmentFlyout() end)
            local flyoutEvents = CreateFrame("FRAME")
            ArmoryUtils:RegisterEvent(flyoutEvents, "GET_ITEM_INFO_RECEIVED")
            ArmoryUtils:OnEvent(flyoutEvents, function()
                if EquipmentFlyoutFrame and EquipmentFlyoutFrame:IsShown() then ArmoryUtils:UpdateEquipmentFlyout() end
            end, "EquipmentFlyoutItemInfo")
        end
        local pdUpdatePending = false
        local function PDUpdateSoon(delay, from)
            if pdUpdatePending then return end
            pdUpdatePending = true
            ArmoryUtils:After(delay, function()
                pdUpdatePending = false
                ArmoryUtils:PDUpdateItemInfos()
            end, from)
        end

        ArmoryUtils:RegisterEvent(PDThink, "PLAYER_EQUIPMENT_CHANGED")
        ArmoryUtils:RegisterEvent(PDThink, "UPDATE_INVENTORY_DURABILITY")
        ArmoryUtils:RegisterEvent(PDThink, "UNIT_INVENTORY_CHANGED", "player")
        ArmoryUtils:RegisterEvent(PDThink, "ENCHANT_SPELL_COMPLETED")
        ArmoryUtils:RegisterEvent(PDThink, "SOCKET_INFO_SUCCESS")
        ArmoryUtils:RegisterEvent(PDThink, "SOCKET_INFO_UPDATE")
        ArmoryUtils:RegisterEvent(PDThink, "SOCKET_INFO_CLOSE")
        ArmoryUtils:RegisterEvent(PDThink, "ITEM_CHANGED")
        ArmoryUtils:RegisterEvent(PDThink, "PLAYER_SPECIALIZATION_CHANGED", "player")
        ArmoryUtils:OnEvent(PDThink, function(sel, event, ...)
            if event == "PLAYER_EQUIPMENT_CHANGED" then
                PDUpdateSoon(0.41, "PLAYER_EQUIPMENT_CHANGED")
            elseif event == "ENCHANT_SPELL_COMPLETED" then
                local successful, _ = ...
                if successful then PDUpdateSoon(0.41, "ENCHANT_SPELL_COMPLETED") end
            elseif event == "UNIT_INVENTORY_CHANGED" or event == "ITEM_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED" then
                PDUpdateSoon(0.41, event)
            elseif event == "SOCKET_INFO_SUCCESS" or event == "SOCKET_INFO_UPDATE" or event == "SOCKET_INFO_CLOSE" then
                PDUpdateSoon(0.41, event)
            end

            ArmoryUtils:PDUpdateDurability()
        end, "PDThink")

        ArmoryUtils:PDUpdateItemInfos()
        ArmoryUtils:WaitForInspectFrame()
        local frame = CreateFrame("FRAME")
        ArmoryUtils:RegisterEvent(frame, "BAG_OPEN")
        ArmoryUtils:RegisterEvent(frame, "BAG_CLOSED")
        ArmoryUtils:RegisterEvent(frame, "QUEST_ACCEPTED")
        ArmoryUtils:RegisterEvent(frame, "UNIT_QUEST_LOG_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "BAG_UPDATE")
        ArmoryUtils:RegisterEvent(frame, "BAG_UPDATE_DELAYED")
        ArmoryUtils:RegisterEvent(frame, "BANKFRAME_OPENED")
        ArmoryUtils:RegisterEvent(frame, "BANKFRAME_CLOSED")
        ArmoryUtils:RegisterEvent(frame, "PLAYERBANKSLOTS_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "PLAYERREAGENTBANKSLOTS_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "BANK_TABS_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "GET_ITEM_INFO_RECEIVED")
        ArmoryUtils:RegisterEvent(frame, "UNIT_INVENTORY_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "PLAYER_EQUIPMENT_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "EQUIPMENT_SETS_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "EQUIPMENT_SWAP_FINISHED")
        ArmoryUtils:RegisterEvent(frame, "ITEM_LOCK_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "DISPLAY_SIZE_CHANGED")
        ArmoryUtils:RegisterEvent(frame, "INVENTORY_SEARCH_UPDATE")
        ArmoryUtils:RegisterEvent(frame, "BAG_NEW_ITEMS_UPDATED")
        ArmoryUtils:RegisterEvent(frame, "BAG_SLOT_FLAGS_UPDATED")
        ArmoryUtils:RegisterEvent(frame, "ADDON_LOADED")
        ArmoryUtils:OnEvent(frame, function(sel, event, ...)
            if event == "ADDON_LOADED" then
                local addonName = ...
                if addonName == "Baganator" then EqSets.RegisterBaganator() end
                return
            end

            if event == "GET_ITEM_INFO_RECEIVED" and not IsAnyBagOrBankShown() then return end
            if event ~= "GET_ITEM_INFO_RECEIVED" then EqSets.Invalidate() end
            if event == "EQUIPMENT_SETS_CHANGED" or event == "EQUIPMENT_SWAP_FINISHED" then EqSets.RefreshBaganator() end
            if event == "BANKFRAME_OPENED" then
                ArmoryUtils:InitBankHooks()
                ArmoryUtils:UpdateBankIlvl()
            end

            if not bagUpdatePending then
                bagUpdatePending = true
                C_Timer.After(0.1, function()
                    bagUpdatePending = false
                    ArmoryUtils:UpdateBagsIlvl(event)
                end)
            end
        end, "UpdateBagsIlvl")

        EqSets.RegisterBaganator()
        ArmoryUtils:InitBankHooks()
        ArmoryUtils:UpdateBagsIlvl()
    end

    if ArmoryUtils:GetWoWBuild() ~= "RETAIL" and BagItemSearchBox == nil and BagItemAutoSortButton == nil and ArmoryUtils:DBGV("IMPROVEBAGS", true) then
        -- Bag Searchbar
        if not ArmoryUtils:IsOldWow() then
            for i = 1, 6 do
                local cf = _G["ContainerFrame" .. i]
                if cf then
                    local search = CreateFrame("EditBox", "BagItemSearchBox" .. i, cf, "BagSearchBoxTemplate")
                    search:SetSize(110, 18)
                    search:SetPoint("TOPLEFT", cf, "TOPLEFT", 50, -30)
                    local function updateSearchVisibility()
                        if ArmoryUtils:DBGV("IMPROVEBAGS", true) and IsBagOpen(0) and cf:GetID() == 0 then
                            search:SetAlpha(1)
                            search:EnableMouse(true)
                        else
                            search:SetAlpha(0)
                            search:EnableMouse(false)
                        end
                    end

                    cf:HookScript("OnShow", updateSearchVisibility)
                    cf:HookScript("OnHide", updateSearchVisibility)
                    updateSearchVisibility()
                end
            end
        end

        -- Bag SortButton
        BagItemAutoSortButton = CreateFrame("Button", "BagItemAutoSortButton", ContainerFrame1)
        BagItemAutoSortButton:SetSize(16, 16)
        BagItemAutoSortButton:SetPoint("TOPLEFT", ContainerFrame1, "TOPLEFT", 164, -30)
        --[[
		BagItemAutoSortButton:SetNormalTexture("bags-button-autosort-up")
		BagItemAutoSortButton:SetPushedTexture("bags-button-autosort-down")
		BagItemAutoSortButton:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square")
		]]
        BagItemAutoSortButton:SetScript("OnClick", function(sel, ...)
            PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
            local SortBags = getglobal("SortBags")
            if SortBags then
                SortBags()
            elseif C_Container and C_Container.SortBags then
                C_Container.SortBags()
            end
        end)

        BagItemAutoSortButton:SetScript("OnEnter", function(sel, ...)
            if sel then
                GameTooltip:SetOwner(sel, "ANCHOR_TOPLEFT")
                GameTooltip:SetText(BAG_CLEANUP_BAGS)
                GameTooltip:Show()
            end
        end)

        BagItemAutoSortButton:SetScript("OnLeave", function(sel, ...) GameTooltip_Hide() end)
    end

    ArmoryUtils:UpdateFonts()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("INSPECT_READY")
frame:SetScript("OnEvent", function(self, event, guid)
    if event == "INSPECT_READY" and lastInspectGUID and guid == lastInspectGUID then
        if ArmoryUtils:IsAddonLoaded("TooltipUtils") then
            frame:UnregisterEvent("INSPECT_READY")
            return
        end

        local cachedLevel = ArmoryUtils:GetCachedItemLevel(guid)
        if cachedLevel then return end
        pcall(function()
            local _, unit = GameTooltip:GetUnit()
            if InCombatLockdown() then return end
            if not pcall(UnitExists, unit) then return end
            if unit and UnitExists(unit) and UnitGUID(unit) == guid then
                if C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
                    local ilevel = C_PaperDollInfo.GetInspectItemLevel(unit)
                    if ilevel and ilevel > 0 then
                        ArmoryUtils:SaveToItemLevelCache(guid, ilevel)
                        GameTooltip:AddDoubleLine("ilvl:", format("%d", ilevel))
                        GameTooltip:Show()
                    end
                else
                    local ilevel = ArmoryUtils:GetInspectILvl(unit)
                    if ilevel and ilevel > 0 then
                        ArmoryUtils:SaveToItemLevelCache(guid, ilevel)
                        GameTooltip:AddDoubleLine("ilvl:", format("%d", ilevel))
                        GameTooltip:Show()
                    end
                end
            end
        end)
    end
end)

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt, data)
        if ArmoryUtils:IsAddonLoaded("TooltipUtils") then return end
        if not AUTAB["SHOWITEMLEVEL"] then return end
        pcall(function()
            if InspectFrame and InspectFrame:IsShown() then return end
            local _, unit = tt:GetUnit()
            if InCombatLockdown() then return end
            if not pcall(UnitExists, unit) then return end
            if unit and UnitExists(unit) and UnitIsPlayer(unit) and CanInspect(unit) then
                local guid = UnitGUID(unit)
                local cachedLevel = ArmoryUtils:GetCachedItemLevel(guid)
                if not cachedLevel and ArmoryUtils:GetInspectCache(guid) == nil and lastInspect < GetTime() then
                    lastInspect = GetTime() + 2
                    ArmoryUtils:SaveToInspectCache(guid)
                    lastInspectGUID = guid
                    NotifyInspect(unit)
                elseif cachedLevel then
                    tt:AddDoubleLine("ilvl:", format("%d", cachedLevel))
                    tt:Show()
                end
            end
        end)
    end)
end

if GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetUnit") then
    GameTooltip:HookScript("OnTooltipSetUnit", function(tt, data)
        if ArmoryUtils:IsAddonLoaded("TooltipUtils") then return end
        if not AUTAB["SHOWITEMLEVEL"] then return end
        pcall(function()
            local _, unit = tt:GetUnit()
            if InCombatLockdown() then return end
            if not pcall(UnitExists, unit) then return end
            if unit and UnitExists(unit) and UnitIsPlayer(unit) and CanInspect(unit) then
                local guid = UnitGUID(unit)
                local cachedLevel = ArmoryUtils:GetCachedItemLevel(guid)
                if not cachedLevel and ArmoryUtils:GetInspectCache(guid) == nil and lastInspect < GetTime() then
                    lastInspect = GetTime() + 2
                    ArmoryUtils:SaveToInspectCache(guid)
                    lastInspectGUID = guid
                    NotifyInspect(unit)
                elseif cachedLevel then
                    tt:AddDoubleLine("ilvl:", format("%d", cachedLevel))
                end
            end
        end)
    end)
end

local function AddWrongArmorLine(tt)
    if tt == nil or tt:IsForbidden() then return end
    local owner = tt:GetOwner()
    if owner == nil or (owner.IsForbidden and owner:IsForbidden()) then return end
    if owner.auarmor == nil or not owner.auarmor:IsShown() then return end
    if owner.auarmortext == nil and owner.austattext == nil then return end
    if owner.auarmortext then tt:AddLine(owner.auarmortext, 1, 0.2, 0.2) end
    if owner.austattext then tt:AddLine(owner.austattext, 1, 0.2, 0.2) end
    tt:Show()
end

if GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetItem") then
    GameTooltip:HookScript("OnTooltipSetItem", function(tt) AddWrongArmorLine(tt) end)
elseif TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data) AddWrongArmorLine(tt) end)
end
