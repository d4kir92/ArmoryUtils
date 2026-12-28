local _, ArmoryUtils = ...
local ICON = ArmoryUtils:GetAddonIcon()
local DEFAULT_WIDTH = 660
local DEFAULT_HEIGHT = 520
local DEFAULT_ILVLFONTSIZE = 11
local DEFAULT_SIDEFONTSIZE = 11
local au_settings = nil

local function ShowMinimapButtonDefault()
    return ArmoryUtils:GetWoWBuild() ~= "RETAIL"
end

local function ApplyDefaults()
    AUTAB = AUTAB or {}
    ArmoryUtils:SV(AUTAB, "SHOWMINIMAPBUTTON", ArmoryUtils:GV(AUTAB, "SHOWMINIMAPBUTTON", ShowMinimapButtonDefault()))
    ArmoryUtils:SV(AUTAB, "SHOWITEMLEVEL", ArmoryUtils:GV(AUTAB, "SHOWITEMLEVEL", true))
    ArmoryUtils:SV(AUTAB, "SHOWITEMLEVELCATEGORY", ArmoryUtils:GV(AUTAB, "SHOWITEMLEVELCATEGORY", true))
    ArmoryUtils:SV(AUTAB, "ENCHANTONLYICON", ArmoryUtils:GV(AUTAB, "ENCHANTONLYICON", true))
    ArmoryUtils:SV(AUTAB, "HIDEMAXUPGRADE", ArmoryUtils:GV(AUTAB, "HIDEMAXUPGRADE", false))
    ArmoryUtils:SV(AUTAB, "WRONGARMORTYPE", ArmoryUtils:GV(AUTAB, "WRONGARMORTYPE", true))
    ArmoryUtils:SV(AUTAB, "WRONGPRIMARYSTAT", ArmoryUtils:GV(AUTAB, "WRONGPRIMARYSTAT", true))
    ArmoryUtils:SV(AUTAB, "SHOWEQUIPMENTSETS", ArmoryUtils:GV(AUTAB, "SHOWEQUIPMENTSETS", false))
    ArmoryUtils:SV(AUTAB, "EQUIPMENTSETPOSITION", ArmoryUtils:GV(AUTAB, "EQUIPMENTSETPOSITION", "TOPRIGHT"))
    ArmoryUtils:SV(AUTAB, "ILVLFONTSIZE", ArmoryUtils:GV(AUTAB, "ILVLFONTSIZE", DEFAULT_ILVLFONTSIZE))
    ArmoryUtils:SV(AUTAB, "SIDEFONTSIZE", ArmoryUtils:GV(AUTAB, "SIDEFONTSIZE", DEFAULT_SIDEFONTSIZE))
end

local function GetCollapsed(key)
    if key == nil then return nil end
    if type(AUTAB) ~= "table" then return nil end
    if type(AUTAB["COLLAPSED"]) ~= "table" then return nil end
    return AUTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
    if key == nil then return end
    if type(AUTAB) ~= "table" then return end
    if type(AUTAB["COLLAPSED"]) ~= "table" then AUTAB["COLLAPSED"] = {} end
    if collapsed then
        AUTAB["COLLAPSED"][key] = true
    else
        AUTAB["COLLAPSED"][key] = nil
    end
end

function ArmoryUtils:ToggleSettings()
    if au_settings then au_settings:Toggle() end
end

function ArmoryUtils:InitSettings()
    ApplyDefaults()
    AUTAB["WHATSNEW"] = AUTAB["WHATSNEW"] or {}
    local windowTitle = format("|T%d:16:16:0:0|t ArmoryUtils v%s", ICON, ArmoryUtils:GetVersion())
    local savedWidth = ArmoryUtils:GV(AUTAB, "WINDOWWIDTH", DEFAULT_WIDTH)
    if savedWidth < 560 then savedWidth = DEFAULT_WIDTH end
    au_settings = ArmoryUtils:CreateUIWindow({
        ["name"] = "ArmoryUtilsSettings",
        ["escClose"] = false,
        ["pTab"] = {"CENTER"},
        ["width"] = savedWidth,
        ["height"] = ArmoryUtils:GV(AUTAB, "WINDOWHEIGHT", DEFAULT_HEIGHT),
        ["minWidth"] = 560,
        ["minHeight"] = 300,
        ["navigation"] = "pages",
        ["navWidth"] = 192,
        ["design"] = ArmoryUtils:GetDesign(),
        ["onResize"] = function(width, height)
            ArmoryUtils:SV(AUTAB, "WINDOWWIDTH", width)
            ArmoryUtils:SV(AUTAB, "WINDOWHEIGHT", height)
        end,
        ["getCollapsed"] = function(key) return GetCollapsed(key) end,
        ["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
        ["title"] = windowTitle
    })

    ArmoryUtils.WhatsNew = ArmoryUtils:CreateUIWhatsNew({
        ["name"] = "ArmoryUtilsWhatsNew",
        ["title"] = windowTitle,
        ["db"] = AUTAB["WHATSNEW"],
        ["since"] = "2026-12-13",
        ["getSettings"] = function() return au_settings end
    })

    au_settings:EnableKeyboard(true)
    au_settings:SetPropagateKeyboardInput(true)
    au_settings:SetScript("OnKeyDown", function(window, key)
        if not InCombatLockdown() then window:SetPropagateKeyboardInput(key ~= "ESCAPE") end
        if key == "ESCAPE" then window:Hide() end
    end)

    local whatsNewShown = false
    au_settings:RegisterEvent("PLAYER_ENTERING_WORLD")
    au_settings:HookScript("OnEvent", function(window, event)
        if event ~= "PLAYER_ENTERING_WORLD" then return end
        window:Hide()
        if whatsNewShown then return end
        whatsNewShown = true
        if C_Timer and C_Timer.After then
            C_Timer.After(2, function()
                if not InCombatLockdown() and ArmoryUtils.WhatsNew then ArmoryUtils.WhatsNew:ShowIfNew() end
            end)
        elseif not InCombatLockdown() and ArmoryUtils.WhatsNew then
            ArmoryUtils.WhatsNew:ShowIfNew()
        end
    end)

    au_settings:SuspendLayout()
    au_settings:AddSearch({
        ["label"] = "LID_SEARCH"
    })
    au_settings:AddDiscordFooter("https://discord.gg/wg8QrPfuyT")

    au_settings:AddCategory({
        ["label"] = "LID_ITEMLEVELCATEGORY",
        ["key"] = "ITEMLEVEL",
        ["level"] = 1,
        ["navIcon"] = "Interface\\Icons\\INV_Chest_Plate06",
        ["navSection"] = "LID_NAV_DISPLAY"
    })

    if ArmoryUtils:IsForever() then
        au_settings:AddCheckbox({
            ["label"] = "LID_SHOWITEMLEVELCATEGORY",
            ["tooltip"] = "LID_SHOWITEMLEVELCATEGORYTT",
            ["search"] = "SHOWITEMLEVELCATEGORY",
            ["added"] = "2026-12-13",
            ["value"] = ArmoryUtils:GV(AUTAB, "SHOWITEMLEVELCATEGORY", true),
            ["func"] = function(value)
                ArmoryUtils:SV(AUTAB, "SHOWITEMLEVELCATEGORY", value)
                if ArmoryUtils.LayoutItemLevelCategory then ArmoryUtils:LayoutItemLevelCategory() end
            end
        })
    end

    if C_Item and C_Item.GetItemUpgradeInfo then
        au_settings:AddCheckbox({
            ["label"] = "LID_HIDEMAXUPGRADE",
            ["search"] = "HIDEMAXUPGRADE",
            ["value"] = ArmoryUtils:GV(AUTAB, "HIDEMAXUPGRADE", false),
            ["func"] = function(value)
                ArmoryUtils:SV(AUTAB, "HIDEMAXUPGRADE", value)
                ArmoryUtils:PDUpdateItemInfos()
            end
        })
    end

    au_settings:AddCheckbox({
        ["label"] = "LID_WRONGARMORTYPE",
        ["search"] = "WRONGARMORTYPE",
        ["value"] = ArmoryUtils:GV(AUTAB, "WRONGARMORTYPE", true),
        ["func"] = function(value)
            ArmoryUtils:SV(AUTAB, "WRONGARMORTYPE", value)
            ArmoryUtils:PDUpdateItemInfos()
            if InspectFrame and InspectFrame:IsShown() then ArmoryUtils:IFUpdateItemInfos() end
        end
    })

    if ArmoryUtils:GetWoWBuild() == "RETAIL" and not ArmoryUtils:IsForever() then
        au_settings:AddCheckbox({
            ["label"] = "LID_WRONGPRIMARYSTAT",
            ["search"] = "WRONGPRIMARYSTAT",
            ["value"] = ArmoryUtils:GV(AUTAB, "WRONGPRIMARYSTAT", true),
            ["func"] = function(value)
                ArmoryUtils:SV(AUTAB, "WRONGPRIMARYSTAT", value)
                ArmoryUtils:PDUpdateItemInfos()
                if InspectFrame and InspectFrame:IsShown() then ArmoryUtils:IFUpdateItemInfos() end
            end
        })
    end

    au_settings:AddCategory({
        ["label"] = "LID_ENCHANTS",
        ["key"] = "ENCHANTS",
        ["level"] = 1,
        ["navIcon"] = "Interface\\Icons\\Trade_Engraving",
        ["navSection"] = "LID_NAV_DISPLAY"
    })

    au_settings:AddCheckbox({
        ["label"] = "LID_ENCHANTONLYICON",
        ["search"] = "ENCHANTONLYICON",
        ["value"] = ArmoryUtils:GV(AUTAB, "ENCHANTONLYICON", true),
        ["func"] = function(value)
            ArmoryUtils:SV(AUTAB, "ENCHANTONLYICON", value)
            ArmoryUtils:PDUpdateItemInfos()
        end
    })

    if ArmoryUtils.HasEquipmentManager and ArmoryUtils:HasEquipmentManager() then
        au_settings:AddCategory({
            ["label"] = "LID_EQUIPMENTSETS",
            ["key"] = "EQUIPMENTSETS",
            ["level"] = 1,
            ["navIcon"] = "Interface\\Icons\\INV_Misc_Bag_08",
            ["navSection"] = "LID_NAV_FEATURES"
        })

        local showSetsCb = au_settings:AddCheckbox({
            ["label"] = "LID_SHOWEQUIPMENTSETS",
            ["tooltip"] = "LID_SHOWEQUIPMENTSETSTT",
            ["search"] = "SHOWEQUIPMENTSETS EQUIPMENT SETS",
            ["added"] = "2026-12-18",
            ["value"] = ArmoryUtils:GV(AUTAB, "SHOWEQUIPMENTSETS", false),
            ["func"] = function(value)
                ArmoryUtils:SV(AUTAB, "SHOWEQUIPMENTSETS", value)
                au_settings:UpdateDependencies()
                if ArmoryUtils.UpdateEquipmentSets then ArmoryUtils:UpdateEquipmentSets() end
            end
        })

        local posDropdown = au_settings:AddDropdown({
            ["label"] = "LID_EQUIPMENTSETPOSITION",
            ["tooltip"] = "LID_EQUIPMENTSETPOSITIONTT",
            ["search"] = "EQUIPMENTSETPOSITION EQUIPMENT SETS POSITION",
            ["added"] = "2026-12-18",
            ["width"] = 160,
            ["value"] = ArmoryUtils:GV(AUTAB, "EQUIPMENTSETPOSITION", "TOPRIGHT"),
            ["choices"] = {
                {
                    ["value"] = "TOPRIGHT",
                    ["label"] = "LID_POSTOPRIGHT"
                },
                {
                    ["value"] = "TOPLEFT",
                    ["label"] = "LID_POSTOPLEFT"
                },
                {
                    ["value"] = "BOTTOMRIGHT",
                    ["label"] = "LID_POSBOTTOMRIGHT"
                },
                {
                    ["value"] = "BOTTOMLEFT",
                    ["label"] = "LID_POSBOTTOMLEFT"
                }
            },
            ["func"] = function(value)
                ArmoryUtils:SV(AUTAB, "EQUIPMENTSETPOSITION", value)
                if ArmoryUtils.UpdateEquipmentSets then ArmoryUtils:UpdateEquipmentSets() end
            end
        })

        au_settings:AddDependency(posDropdown, function() return ArmoryUtils:GV(AUTAB, "SHOWEQUIPMENTSETS", false) end)
        au_settings:AddRequirement(posDropdown, showSetsCb)
    end

    au_settings:AddCategory({
        ["label"] = "LID_TEXTSIZES",
        ["key"] = "TEXTSIZES",
        ["level"] = 1,
        ["navIcon"] = "Interface\\Icons\\INV_Scroll_03",
        ["navSection"] = "LID_NAV_APPEARANCE"
    })

    au_settings:AddSlider({
        ["label"] = "LID_ILVLFONTSIZE",
        ["search"] = "ILVLFONTSIZE",
        ["value"] = ArmoryUtils:GV(AUTAB, "ILVLFONTSIZE", DEFAULT_ILVLFONTSIZE),
        ["min"] = 6,
        ["max"] = 18,
        ["step"] = 1,
        ["decimals"] = 0,
        ["func"] = function(value)
            ArmoryUtils:SV(AUTAB, "ILVLFONTSIZE", value)
            ArmoryUtils:UpdateFonts()
        end
    })

    au_settings:AddSlider({
        ["label"] = "LID_SIDEFONTSIZE",
        ["search"] = "SIDEFONTSIZE",
        ["value"] = ArmoryUtils:GV(AUTAB, "SIDEFONTSIZE", DEFAULT_SIDEFONTSIZE),
        ["min"] = 6,
        ["max"] = 14,
        ["step"] = 1,
        ["decimals"] = 0,
        ["func"] = function(value)
            ArmoryUtils:SV(AUTAB, "SIDEFONTSIZE", value)
            ArmoryUtils:UpdateFonts()
        end
    })

    au_settings:AddCategory({
        ["label"] = "LID_TOOLTIP",
        ["key"] = "TOOLTIP",
        ["level"] = 1,
        ["navIcon"] = "Interface\\Icons\\INV_Misc_Note_01",
        ["navSection"] = "LID_NAV_TOOLTIPS"
    })

    au_settings:AddCheckbox({
        ["label"] = "LID_SHOWITEMLEVEL",
        ["search"] = "SHOWITEMLEVEL",
        ["value"] = ArmoryUtils:GV(AUTAB, "SHOWITEMLEVEL", true),
        ["func"] = function(value) ArmoryUtils:SV(AUTAB, "SHOWITEMLEVEL", value) end
    })

    au_settings:AddCategory({
        ["label"] = "LID_GENERAL",
        ["key"] = "GENERAL",
        ["level"] = 1,
        ["navIcon"] = "Interface\\Icons\\Trade_Engineering",
        ["navSection"] = "LID_NAV_ADDON"
    })

    au_settings:AddAddonGeneralSettings({
        ["getDB"] = function() return AUTAB end,
        ["mmBtnName"] = "ArmoryUtils",
        ["mmBtnKey"] = "SHOWMINIMAPBUTTON",
        ["mmBtnDefault"] = ShowMinimapButtonDefault(),
        ["compKey"] = "ADDONCOMPARTMENT",
        ["designAdded"] = "2026-12-28",
        ["compAdded"] = "2026-12-28",
        ["whatsNew"] = ArmoryUtils.WhatsNew,
        ["whatsNewAdded"] = "2026-12-18"
    })

    au_settings:UpdateDependencies()
    au_settings:ResumeLayout()
end

local AUTABSetup = CreateFrame("FRAME", "AUTABSetup")
ArmoryUtils:RegisterEvent(AUTABSetup, "PLAYER_LOGIN")
AUTABSetup:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        AUTAB = AUTAB or {}
        ArmoryUtils:SetVersion()
        ArmoryUtils:SetAddonOutput()
        ArmoryUtils:InitLanguage({
            ["getDB"] = function() return AUTAB end,
            ["key"] = "LANGUAGE",
            ["onChange"] = function()
                if ArmoryUtils.UpdateItemLevelCategory then ArmoryUtils:UpdateItemLevelCategory() end
                if au_settings and au_settings.search then au_settings:Filter(au_settings.search:GetText()) end
            end
        })
        ArmoryUtils:InitAddonDesign({
            ["getDB"] = function() return AUTAB end,
            ["key"] = "DESIGN",
            ["default"] = "modern"
        })
        ArmoryUtils:CreateMinimapButton({
            ["name"] = "ArmoryUtils",
            ["icon"] = ICON,
            ["dbtab"] = AUTAB,
            ["dbkey"] = "SHOWMINIMAPBUTTON",
            ["addoncompEnabled"] = ArmoryUtils:GV(AUTAB, "ADDONCOMPARTMENT", true),
            ["vTT"] = {{format("|T%d:16:16:0:0|t ArmoryUtils", ICON), "v" .. ArmoryUtils:GetVersion()}, {ArmoryUtils:Trans("LID_LEFTCLICK"), ArmoryUtils:Trans("LID_OPENSETTINGS")}, {ArmoryUtils:Trans("LID_RIGHTCLICK"), ArmoryUtils:Trans("LID_OPENSETTINGS")}, {ArmoryUtils:Trans("LID_SHIFTRIGHTCLICK"), ArmoryUtils:Trans("LID_HIDEMINIMAPBUTTON")}},
            ["funcL"] = function() ArmoryUtils:ToggleSettings() end,
            ["funcR"] = function() ArmoryUtils:ToggleSettings() end,
            ["funcSR"] = function()
                ArmoryUtils:SV(AUTAB, "SHOWMINIMAPBUTTON", false)
                ArmoryUtils:HideMMBtn("ArmoryUtils")
                if au_settings then au_settings:SyncMMBtn("ArmoryUtils", false) end
                ArmoryUtils:MSG("Minimap Button is now hidden.")
            end
        })

        ArmoryUtils:InitSettings()
    end
end)
