-- Atlas-CFM on the OctoWoW 70938 client (modern API). The add-on was written for WoW 1.12; the 1.12 functions it
-- calls that this client renamed or reshaped are provided here, in an add-on table. Each file binds the names it
-- needs as locals (header line "-- [compat]"), so no Blizzard global is ever written (the modern client taints
-- secure code that reads add-on-written globals). Shapes follow pfQuest's tested 70938 port (compat/forever.lua).
local G = _G
local C = {}
AtlasCFMCompat = C

-- items --------------------------------------------------------------------------------------------------------
-- 1.12 GetItemInfo: name, link, quality, minLevel, type, subType, stackCount, equipLoc, texture (no item level)
local GII = (G.C_Item and G.C_Item.GetItemInfo) or G.GetItemInfo
function C.GetItemInfo(item)
	if type(item) == "string" then item = tonumber(item:match("item:(%d+)")) or tonumber(item) or item end
	if item == nil or item == 0 or item == "" then return nil end
	local ok, name, link, quality, _, minLevel, itype, subType, stack, equipLoc, texture = pcall(GII, item)
	if not ok then return nil end
	return name, link, quality, minLevel, itype, subType, stack, equipLoc, texture
end
function C.GetItemQualityColor(q)
	if G.C_Item and G.C_Item.GetItemQualityColor then return G.C_Item.GetItemQualityColor(q or 1) end
	return G.GetItemQualityColor(q)
end

-- bags ---------------------------------------------------------------------------------------------------------
local CT = G.C_Container
C.GetContainerNumSlots = CT and CT.GetContainerNumSlots or G.GetContainerNumSlots
C.GetContainerItemLink = CT and CT.GetContainerItemLink or G.GetContainerItemLink
-- 1.12 shape: texture, itemCount, locked, quality, readable
function C.GetContainerItemInfo(bag, slot)
	if CT and CT.GetContainerItemInfo then
		local i = CT.GetContainerItemInfo(bag, slot)
		if not i then return nil end
		return i.iconFileID, i.stackCount, i.isLocked, i.quality, i.isReadable
	end
	return G.GetContainerItemInfo(bag, slot)
end

-- add-ons ------------------------------------------------------------------------------------------------------
local AO = G.C_AddOns
C.GetAddOnMetadata = AO and AO.GetAddOnMetadata or G.GetAddOnMetadata
function C.IsAddOnLoaded(name)
	if AO and AO.IsAddOnLoaded then return (AO.IsAddOnLoaded(name)) end
	return G.IsAddOnLoaded(name)
end

-- quest log: 1.12 shape title, level, tag, isHeader, isCollapsed, isComplete ------------------------------------
local QL = G.C_QuestLog
function C.GetNumQuestLogEntries()
	if QL and QL.GetNumQuestLogEntries then return QL.GetNumQuestLogEntries() end
	return G.GetNumQuestLogEntries()
end
function C.GetQuestLogTitle(i)
	if QL and QL.GetInfo then
		if not i or i < 1 then return nil end
		local info = QL.GetInfo(i)
		if not info then return nil end
		local complete
		if not info.isHeader and info.questID then
			if QL.IsFailed and QL.IsFailed(info.questID) then complete = -1 elseif QL.IsComplete(info.questID) then complete = 1 end
		end
		return info.title, info.level, nil, info.isHeader, info.isCollapsed, complete
	end
	local title, level, _, isHeader, isCollapsed, isComplete = G.GetQuestLogTitle(i)
	return title, level, nil, isHeader, isCollapsed, isComplete
end

-- skills -------------------------------------------------------------------------------------------------------
local SI = G.C_SkillInfo
function C.GetNumSkillLines()
	if SI and SI.GetNumSkillLines then return SI.GetNumSkillLines() end
	return G.GetNumSkillLines and G.GetNumSkillLines() or 0
end
function C.GetSkillLineInfo(i)
	if SI and SI.GetSkillLineInfo then
		local s = i and i > 0 and SI.GetSkillLineInfo(i)
		if not s then return nil end
		return s.name, s.isHeader, not s.isCollapsed, s.rank, s.tempPoints, s.modifier, s.maxRank
	end
	return G.GetSkillLineInfo(i)
end

-- spellbook (profession detection scans the player's spell tabs) -----------------------------------------------
local SB = G.C_SpellBook
local PLAYER_BANK = G.Enum and G.Enum.SpellBookSpellBank and G.Enum.SpellBookSpellBank.Player
function C.GetNumSpellTabs()
	if SB and SB.GetNumSpellBookSkillLines then return SB.GetNumSpellBookSkillLines() end
	return G.GetNumSpellTabs()
end
-- 1.12 shape: name, texture, offset, numSpells
function C.GetSpellTabInfo(tab)
	if SB and SB.GetSpellBookSkillLineInfo then
		local s = SB.GetSpellBookSkillLineInfo(tab)
		if not s then return nil end
		return s.name, s.iconID, s.itemIndexOffset, s.numSpellBookItems
	end
	return G.GetSpellTabInfo(tab)
end
-- 1.12 shape: spellName, rank
function C.GetSpellName(index)
	if SB and SB.GetSpellBookItemName then return SB.GetSpellBookItemName(index, PLAYER_BANK) end
	return G.GetSpellName(index, "spell")
end
function C.GetSpellTexture(index)
	if SB and SB.GetSpellBookItemTexture then return SB.GetSpellBookItemTexture(index, PLAYER_BANK) end
	return G.GetSpellTexture(index, "spell")
end
function C.CastSpellByName(name)
	if G.CastSpellByName then return G.CastSpellByName(name) end
	if G.C_Spell and G.C_Spell.CastSpell then return G.C_Spell.CastSpell(name) end
end

-- chat: 1.12 code writes links into ChatFrameEditBox -------------------------------------------------------------
C.ChatFrameEditBox = setmetatable({}, { __index = function(_, k)
	local box = G.ChatEdit_ChooseBoxForSend and G.ChatEdit_ChooseBoxForSend() or G.ChatFrame1EditBox
	local v = box and box[k]
	if k == "Insert" then return function(_, text) G.ChatEdit_ActivateChat(box) box:Insert(text) end end
	if k == "Show" then return function() G.ChatEdit_ActivateChat(box) end end
	if type(v) == "function" then return function(_, ...) return v(box, ...) end end
	return v
end })

-- SuperWoW-only helpers: not on this client (the add-on checks SUPERWOW_VERSION first)
C.MessageBox = nil
C.SetAutoloot = nil

-- backdrops: modern frames need BackdropTemplateMixin before SetBackdrop (only ever used on Atlas-CFM's own frames)
function C.Backdrop(frame)
	if frame and not frame.SetBackdrop and G.BackdropTemplateMixin then
		G.Mixin(frame, G.BackdropTemplateMixin)
		frame:HookScript("OnSizeChanged", frame.OnBackdropSizeChanged)
	end
	return frame
end
