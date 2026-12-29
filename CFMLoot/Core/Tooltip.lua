local GetContainerItemLink, GetItemInfo, IsAddOnLoaded = AtlasCFMCompat.GetContainerItemLink, AtlasCFMCompat.GetItemInfo, AtlasCFMCompat.IsAddOnLoaded -- [compat]
---
--- Tooltip.lua - Tooltip enhancement system for Atlas-CFM
---
--- This module provides enhanced tooltip functionality with item source information
--- for Atlas-CFM. It extends the default WoW tooltips to show additional details about
--- where items can be obtained, their drop rates, and related quest information.
---
--- Features:
--- • Enhanced item source information
--- • Drop rate and location display
--- • Quest reward integration
--- • Performance-optimized tooltip rendering
--- • Configurable tooltip options
---
--- @author idea by Otari98
--- @compatible World of Warcraft 1.12
---

-- ============================================================================
-- CONSTANTS AND CONFIGURATION
-- ============================================================================

local TIP_NAME = "AtlasCFMLootTip"
local GREY = AtlasCFM.Colors.GREY
local L = AtlasCFM.Localization.UI
local FASHION_COIN_ID = 51217

-- ============================================================================
-- GLOBAL FUNCTION CACHING (WOW 1.12 Performance Optimization)
-- ============================================================================

local strfind = string.find
local tonumber = tonumber
local pairs = pairs
local ipairs = ipairs
local getglobal = getglobal
local type = type

-- WOW API Functions
local CreateFrame = CreateFrame
local IsShiftKeyDown = IsShiftKeyDown
local IsControlKeyDown = IsControlKeyDown
local GetInventoryItemLink = GetInventoryItemLink
-- ============================================================================
-- MODULE INITIALIZATION
-- ============================================================================

local AtlasCFMLootTip = CreateFrame("Frame", TIP_NAME, GameTooltip)

-- ============================================================================
-- STATE MANAGEMENT
-- ============================================================================

local ModuleState = {
    insideHook = false,
    tooltipMoney = 0,
    lastItemID = nil,
    lastSourceStr = nil
}

-- ============================================================================
-- CACHING SYSTEMS
-- ============================================================================

-- Relies on centralized AtlasCFM.DataIndex module (Core/DataIndex.lua)
-- No local indexing logic is needed here.


-- ============================================================================
-- MONEY TOOLTIP HOOK
-- ============================================================================

-- [70938] no SetTooltipMoney override: writing that Blizzard global taints the money frames; the modern
-- tooltip keeps its own money line, so no capture/replay is needed.

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

---
--- Extracts item ID from an item link string
--- @param link string - The item link to parse
--- @return number|nil - The extracted item ID or nil if not found
--- @usage local itemID = ExtractItemID(itemLink)
---
local TooltipItem = setmetatable({}, { __mode = "k" })

local function ExtractItemID(link)
    if not link then return nil end
    local _, _, id = strfind(link, "item:(%d+)")
    return tonumber(id)
end

-- ============================================================================
-- ITEM SEARCH FUNCTIONS
-- ============================================================================

-- IsItemInPage and FindItemSourceInMenuData have been moved to AtlasCFM.LootUtils
-- as IsItemInLootPage and GetLootPageDisplayName respectively.

local function FindItemSource(itemID)
    if not AtlasCFM.DataIndex or not AtlasCFM.DataIndex.SourceCache then return nil end

    -- Use centralized index
    local source = AtlasCFM.DataIndex.SourceCache[itemID]

    -- Trigger indexing if not ready
    if not AtlasCFM.DataIndex.isIndexed and not AtlasCFM.DataIndex.isIndexing then
        AtlasCFM.DataIndex.BuildIndex(true)
    end

    -- Handle false (cached as missing)
    if source == false then return nil end
    if source then return source end

    -- Fallback for Transmogrification (Custom IDs)
    local name = GetItemInfo(itemID)
    if name and AtlasCFM.DataIndex.NameToID then
        local originalID = AtlasCFM.DataIndex.NameToID[name]
        if originalID and originalID ~= itemID then
            local originalSource = AtlasCFM.DataIndex.SourceCache[originalID]
            if originalSource then
                AtlasCFM.DataIndex.SourceCache[itemID] = originalSource
                return originalSource
            end
        end
    end

    return nil
end

local function GetItemIDByName(name)
    if not AtlasCFM.DataIndex then return nil end
    return AtlasCFM.DataIndex.NameToID and AtlasCFM.DataIndex.NameToID[name]
end

-- ============================================================================
-- SIMPLIFIED TOOLTIP ENHANCEMENT
-- ============================================================================

-- Simplified tooltip extension function
---
--- Extends tooltip with additional information (source and money)
--- @param tooltip table - The tooltip frame to extend
--- @return nil
--- @usage ExtendTooltip(GameTooltip)
---
local function ExtendTooltip(tooltip)
    -- Add source information if enabled
    if AtlasCFMOptions and AtlasCFMOptions.LootShowSource then
        local itemID = tonumber(TooltipItem[tooltip])
        if itemID and itemID ~= FASHION_COIN_ID then
            -- Use caching to avoid repeated lookups
            if itemID ~= ModuleState.lastItemID then
                ModuleState.lastItemID = itemID
                ModuleState.lastSourceStr = nil

                local source = FindItemSource(itemID)
                if source then
                    ModuleState.lastSourceStr = GREY .. source .. "|r"
                end
            end

            -- Simply add source line at the end with text wrapping
            if ModuleState.lastSourceStr then
                tooltip:AddLine(ModuleState.lastSourceStr, nil, nil, nil, true)
                tooltip:Show()
            end
        end
    end

    -- Add recipe usage information
    local itemID = tonumber(TooltipItem[tooltip])
    if itemID and AtlasCFM.ReagentData and AtlasCFM.ReagentData.GetRecipes and AtlasCFMOptions and (AtlasCFMOptions.ReagentRows or 0) > 0 then
        local recipes = AtlasCFM.ReagentData.GetRecipes(itemID)
        if recipes and next(recipes) then
            -- Filter recipes based on professions option
            local filteredRecipes = {}
            for _, recipe in ipairs(recipes) do
                local key = recipe.professionKey or "Other"
                local isEnabled = true
                if AtlasCFM.ReagentData and AtlasCFM.ReagentData.IsProfessionVisible and not AtlasCFM.ReagentData.IsProfessionVisible(key) then
                    isEnabled = false
                elseif AtlasCFMOptions.ReagentProfessions and AtlasCFMOptions.ReagentProfessions[key] == false then
                    isEnabled = false
                end

                if isEnabled then
                    table.insert(filteredRecipes, recipe)
                end
            end

            if #(filteredRecipes) > 0 then
                local maxRows = AtlasCFMOptions.ReagentRows or 20
                local count = 0
                local lastProfession = nil

                for _, recipe in ipairs(filteredRecipes) do
                    -- Check profession filter
                    -- We need to check if the profession is enabled.
                    -- Since we only have the localized name, we might have issues if languages differ.
                    -- Ideally ReagentData should provide the key.
                    -- Let's assume for now we skip filtering if key is missing, or rely on English match if playing in English.

                    -- Check row limit
                    if count >= maxRows then
                        tooltip:AddLine(string.format(L["... %d more"], (#(filteredRecipes) - count)), 0.5, 0.5,
                            0.5)
                        break
                    end

                    -- Grouping by profession
                    local currentProfession = recipe.profession or L["Other"]
                    if currentProfession ~= lastProfession then
                        tooltip:AddLine(currentProfession, 0, 1, 0) -- Green Header
                        lastProfession = currentProfession
                    end

                    local name = recipe.name
                    if not name and recipe.itemID then
                        name = GetItemInfo(recipe.itemID)
                        if name then
                            recipe.name = name -- Cache for future use
                        elseif AtlasCFM.LootCache and AtlasCFM.LootCache.ForceCacheItem then
                            AtlasCFM.LootCache.ForceCacheItem(recipe.itemID)
                        end
                    end
                    name = name or string.format(L["Recipe #%d"], recipe.spellID)

                    -- Determine colors
                    local r, g, b = 1, 0.2, 0.2 -- Default Red (Cannot learn/No profession)

                    local professionSkill = AtlasCFM.ReagentData.GetPlayerProfessionSkill(recipe.profession)

                    -- Gray out if skill is significantly higher (likely known/trivial)
                    -- 40 is a common threshold for recipes turning gray
                    if professionSkill > 0 and recipe.skill then
                        if professionSkill >= (recipe.skill + 40) then
                            r, g, b = 0.5, 0.5, 0.5 -- Gray
                        elseif professionSkill >= recipe.skill then
                            r, g, b = 0, 1, 0       -- Green
                        end
                    end

                    local rightText = ""
                    if recipe.skill and recipe.skill > 0 then
                        rightText = "(" .. recipe.skill .. ")"
                    end

                    tooltip:AddDoubleLine("-" .. name, rightText, r, g, b, r, g, b)
                    count = count + 1
                end
                tooltip:Show()
            end
        end
    end

    -- Add money information if present
    if ModuleState.tooltipMoney > 0 then
        original_SetTooltipMoney(tooltip, ModuleState.tooltipMoney)
        tooltip:Show()
    end

    -- Universal enhancements (Icon and ItemID)
    if AtlasCFM.TooltipExtras then
        local itemID = tonumber(TooltipItem[tooltip])
        if itemID then
            -- ONLY show icon for ItemRefTooltip (chat) as requested
            local isItemRef = (tooltip:GetName() == "ItemRefTooltip")
            AtlasCFM.TooltipExtras.Extend(tooltip, itemID, isItemRef)
        end
    end
end

-- ============================================================================
-- TOOLTIP HOOKING SYSTEM
-- ============================================================================

---
--- Creates a wrapper for tooltip methods to add custom functionality
--- @param tooltip table - The tooltip frame to wrap
--- @param methodName string - The method name to wrap
--- @param linkExtractor function - Function to extract item links
--- @return nil
--- @usage CreateTooltipWrapper(GameTooltip, "SetHyperlink", ExtractItemID)
-- [70938] Tooltip hooks, modern client: one item post-call covers every item tooltip (bags, loot, vendor, mail,
-- auction, links...) instead of replacing GameTooltip's Set* methods and the SetItemRef global, which taints
-- secure UI. Blizzard tooltips only get HookScript (never SetScript).
local function ClearTooltipState(tooltip)
    TooltipItem[tooltip] = nil
    if AtlasCFM.TooltipExtras and AtlasCFM.TooltipExtras.HideIcon and AtlasCFMTooltipIcon
        and AtlasCFMTooltipIcon:GetParent() == tooltip then
        AtlasCFM.TooltipExtras.HideIcon()
    end
end

local secret = issecretvalue
if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
        local id = data and data.id
        if id == nil or (secret and secret(id)) then return end
        TooltipItem[tooltip] = tonumber(id)
        -- chat links: no extra lines while shift/ctrl-clicking (link insert / dressing room), as in 1.12
        if tooltip == ItemRefTooltip and (IsShiftKeyDown() or IsControlKeyDown()) then return end
        ExtendTooltip(tooltip)
    end)
end
GameTooltip:HookScript("OnHide", ClearTooltipState)
GameTooltip:HookScript("OnTooltipCleared", ClearTooltipState)
ItemRefTooltip:HookScript("OnHide", ClearTooltipState)

-- ============================================================================
-- ADDON INTEGRATION SYSTEM
-- ============================================================================

---
--- Dynamic addon/variable hooking system
--- @param addonName string - Name of the addon to wait for
--- @param hookFunction function - Function to call when addon is loaded
--- @return nil
--- @usage AtlasCFMLootTip.HookAddonOrVariable("SomeAddon", function() end)
---
AtlasCFMLootTip.HookAddonOrVariable = function(addonName, hookFunction)
    local lurkerFrame = CreateFrame("Frame")
    lurkerFrame.hookFunc = hookFunction
    lurkerFrame:RegisterEvent("ADDON_LOADED")
    lurkerFrame:RegisterEvent("VARIABLES_LOADED")
    lurkerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

    lurkerFrame:SetScript("OnEvent", function(this, event, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
        if IsAddOnLoaded(addonName) or _G[addonName] then
            this:UnregisterAllEvents()
            this.hookFunc()
        end
    end)
end

-- ============================================================================
-- INITIALIZATION
-- ============================================================================


-- Build global index when Atlas window is first shown to avoid loading lag
AtlasCFMLootTip.HookAddonOrVariable("AtlasCFM", function()
    if AtlasCFM and AtlasCFM.OnShow then
        local original_OnShow = AtlasCFM.OnShow
        AtlasCFM.OnShow = function()
            if original_OnShow then original_OnShow() end
            if AtlasCFM.DataIndex and AtlasCFM.DataIndex.CheckAndBuildIndex then
                AtlasCFM.DataIndex.CheckAndBuildIndex()
            end
        end
    else
        -- Fallback if AtlasCFM not fully initialized yet
        if AtlasCFM.DataIndex and AtlasCFM.DataIndex.CheckAndBuildIndex then
            AtlasCFM.DataIndex.CheckAndBuildIndex()
        end
    end
end)
