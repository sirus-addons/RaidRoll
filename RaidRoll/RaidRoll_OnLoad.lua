function RR_Test(msg)
	if type(msg) ~= "string" then
		msg = tostring(msg)
	end
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage(msg)
	end
end

function RR_LootSettings_Setup() end

local guildRoster = {}
local guildName
local nextRosterRequest = 0

local function UnitFullNameForRoll(unit)
	local name, realm = UnitName(unit)
	if not name then return end
	if realm and realm ~= "" then name = name .. "-" .. realm end
	return Ambiguate(name, "none")
end

function RR_IsMasterLooter()
	if not IsInGroup() then return false end
	local method, partyID, raidID = GetLootMethod()
	if method ~= "master" then return false end
	return partyID == 0 or (raidID and raidID > 0 and UnitIsUnit("raid" .. raidID, "player"))
end

function RR_CanAnnounce()
	if not IsInGroup() then return false end
	return not IsInRaid() or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player") or RR_IsMasterLooter()
end

function RR_GroupChannel(warning)
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid() then
		if warning and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then return "RAID_WARNING" end
		return "RAID"
	end
	return IsInGroup() and "PARTY" or "SAY"
end

local function GroupRoster()
	local names = {}
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do
			local name = GetRaidRosterInfo(i)
			if not name then return end
			names[i] = Ambiguate(name, "none")
		end
	else
		names[1] = UnitName("player")
		for i = 1, GetNumSubgroupMembers() do
			local name = UnitFullNameForRoll("party" .. i)
			if not name then return end
			names[i + 1] = name
		end
	end
	return names
end

local function CurrentGroupMembers()
	if not IsInGroup() then return end
	local members = {}
	for _, name in ipairs(GroupRoster() or {}) do
		members[strlower(name)] = true
	end
	return members
end

local function SameRoster(names)
	if not names or #names ~= #RR_Name_Array then return false end
	for i, name in ipairs(names) do
		if name ~= RR_Name_Array[i] then return false end
	end
	return true
end

local function RollClass(name)
	if not name or name == "" then return "" end
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do
			local member, _, _, _, _, class = GetRaidRosterInfo(i)
			if member and Ambiguate(member, "none") == name then return class end
		end
	else
		for i = 0, GetNumSubgroupMembers() do
			local unit = i == 0 and "player" or "party" .. i
			if UnitFullNameForRoll(unit) == name then return select(2, UnitClass(unit)) end
		end
	end
	return ""
end

local function RefreshGuildRoster()
	local current = IsInGuild() and GetGuildInfo("player")
	if current ~= guildName then
		wipe(guildRoster)
		guildName = current
	end
	if not current then return end
	local count = GetNumGuildMembers()
	if not count or count < 1 then return end
	local members = {}
	for i = 1, count do
		local name, rank, index, _, _, _, _, note = GetGuildRosterInfo(i)
		if not name then return end
		members[strlower(Ambiguate(name, "none"))] = {rank = rank or "", index = index or 10, note = note}
	end
	guildRoster = members
end

function RR_GuildMember(name)
	if not name or name == "" or not IsInGuild() then return end
	if GetGuildInfo("player") ~= guildName then RefreshGuildRoster() end
	return guildRoster[strlower(Ambiguate(name, "none"))]
end

function RR_RequestGuildRoster()
	if IsInGuild() and GetTime() >= nextRosterRequest then
		nextRosterRequest = GetTime() + 5
		GuildRoster()
	end
end

RaidRollHasLoaded = true

RR_ListOfIcons = {}
RR_NumberOfIcons = 5

RR_ListOfIcons = { "", "! ", "(N)", "(G)", "(NG)" }

RR_LootEpoch = 0

local allowedItems = {[46110] = true, [47556] = true, [45087] = true, [49908] = true}
local excludedItems = {
	[34057] = true, [36931] = true, [36919] = true, [36928] = true, [36934] = true,
	[36922] = true, [36925] = true, [47241] = true, [49426] = true
}
local wrathRaids = {
	[249] = true, [533] = true, [603] = true, [615] = true, [616] = true, [624] = true,
	[631] = true, [649] = true, [724] = true
}
local wrathNames = {
	["Trial of the Crusader"] = true, ["Icecrown Citadel"] = true, ["Naxxramas"] = true,
	["Onyxia's Lair"] = true, ["The Eye of Eternity"] = true, ["The Obsidian Sanctum"] = true,
	["Ulduar"] = true, ["Vault of Archavon"] = true, ["The Ruby Sanctum"] = true,
	["Испытание крестоносца"] = true, ["Цитадель Ледяной Короны"] = true, ["Наксрамас"] = true,
	["Логово Ониксии"] = true, ["Око Вечности"] = true, ["Обсидиановое святилище"] = true,
	["Ульдуар"] = true, ["Склеп Аркавона"] = true, ["Рубиновое святилище"] = true
}
local lootOpen, lootName, lootTarget

function RR_ItemKey(link)
	local key = link and link:match("item:[^|]+")
	return key and key:gsub("^(item:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:)[^:]*", "%1")
end

function RR_LootSource(slot)
	if GetLootSourceInfo then
		local source = {GetLootSourceInfo(slot)}
		if #source > 0 then return table.concat(source, ":") end
	end
	return lootTarget
end

function RR_TrackItem(id, rarity)
	return id and (RaidRoll_DB.debug or (not excludedItems[id] and (allowedItems[id] or (tonumber(rarity) or 0) > 3)))
end

local function SendLootData(packet, guild)
	if IsInGroup() then SendAddonMessage("RRL", packet, RR_GroupChannel()) end
	if guild and IsInGuild() then SendAddonMessage("RRL", packet, "GUILD") end
end

function RR_RequestLoot()
	if time() < RR_LastItemDataReSent + 5 then return end
	RR_LastItemDataReSent = time()
	SendLootData("Request", true)
end

function RR_LootWindowEvent(self, event, ...)
	if event == "CHAT_MSG_ADDON" then
		local prefix, packet, channel, sender = ...
		if prefix ~= "RRL" or not packet or not sender or not RaidRoll_DB then return end
		if Ambiguate(sender, "none") == UnitName("player") then return end
		if channel ~= "RAID" and channel ~= "PARTY" and channel ~= "INSTANCE_CHAT" and channel ~= "GUILD" then return end
		if packet == "Request" then
			if lootOpen and time() >= RR_LastItemDataReSent + 5 then
				RR_LastItemDataReSent = time()
				local epoch = RR_LootEpoch
				C_Timer.After(5, function()
					if lootOpen and RR_LootEpoch == epoch then RR_SendItemInfo() end
				end)
			end
		elseif RaidRoll_LootTrackerLoaded and RaidRoll_Loot_Slider then
			RR_AddonMessageReceived(packet, channel)
		end
		return
	end
	RR_LootEpoch = RR_LootEpoch + 1
	StaticPopup_Hide("RaidRollGiveLoot")
	if event == "LOOT_CLOSED" then
		lootOpen, lootTarget, lootName = false, nil, nil
	elseif event == "LOOT_OPENED" then
		lootOpen = true
		lootTarget = UnitGUID("target")
		lootName = nil
		if lootTarget and (C_GUID.IsCreature(lootTarget) or C_GUID.IsVehicle(lootTarget)) then
			lootName = UnitName("target")
		end
		RR_SendItemInfo()
	end
end

function RR_SendItemInfo()
	if not lootOpen or not RaidRoll_DB then return end
	local name = UnitName("player")
	local options = RaidRoll_DBPC[name]
	if not options then return end
	local _, kind, _, _, _, _, _, instance = GetInstanceInfo()
	local wrath = wrathRaids[instance] or wrathNames[GetRealZoneText()]
	if not RaidRoll_DB.debug and not wrath and (kind ~= "raid" or options.RR_Frame_WotLK_Dung_Only) then return end
	local copies = {}
	for i = 1, GetNumLootItems() do
		if GetLootSlotType(i) == LOOT_SLOT_ITEM then
			local icon, label, _, quality = GetLootSlotInfo(i)
			local link = GetLootSlotLink(i)
			local item = link and link:match("item:[^|]+")
			local id = item and tonumber(item:match("item:(%d+)"))
			if RR_TrackItem(id, quality) then
				local title, _, _, level = GetItemInfo(link)
				local mob = lootName
				if GetLootSourceInfo then
					local source = GetLootSourceInfo(i)
					if source and source ~= lootTarget then mob = nil end
				end
				mob = mob or UNKNOWN
				label = label or title or tostring(id)
				local copy = copies[label] or 0
				copies[label] = copy + 1
				if copy > 0 then label = label .. copy end
				local fields = {"Beta_2", name, mob, id, label, level or 0}
				local packet = table.concat(fields, "\a")
				if #packet > 250 then
					fields[5] = id .. "#" .. copy
					packet = table.concat(fields, "\a")
				end
				if #packet + #item + 1 <= 250 then packet = packet .. "\a" .. item end
				if RaidRoll_LootTrackerLoaded and RaidRoll_Loot_Slider then
					RR_AddonMessageReceived(packet, "LOCAL", link, quality, icon)
				end
				if #packet <= 250 then SendLootData(packet, true) end
			end
		end
	end
end

--	--	--	--	--	--	--	--	--	--	--	--
--		USED TO DISPLAY TOOLTIPS THEN MOUSING	--
--		OVER A BUTTON. THE FRAME NAME IS			--
--		PASSED AS "ID" AND THE TOOLTIPS ARE		--
--		STORED IN THE "RR_Tooltips" ARRAY.			--
--	--	--	--	--	--	--	--	--	--	--	--
function RR_MouseOverTooltip(ID)
	if RR_Tooltips == nil then 
		RR_Tooltips = {}
	end
	
	RR_Tooltips[ID] = RAIDROLL_LOCALE[ID]
	
	-- Displays tooltip for rollers
	if ID ~= nil then
		if string.find(ID, "Raid_Roll_SetSymbol") then
		
		local CharID = tonumber(string.sub(ID, 20))
		
		if RaidRoll_DB["debug"] == true then
			RR_Test(ID)
			RR_Test(CharID)--Raid_Roll_SetSymbol
		end
		
		if RR_RollData ~= nil and RR_RollData[rr_CurrentRollID] ~= nil and RR_RollData[rr_CurrentRollID][CharID] ~= nil then
			RR_Tooltips[ID] = RollerName[rr_CurrentRollID][CharID] .. " " .. RollerRoll[rr_CurrentRollID][CharID] .. " " .. RR_RollData[rr_CurrentRollID][CharID]["LowHigh"]
			if RR_EPGPHasLoaded and RaidRoll_DBPC[UnitName("player")].RR_EPGP_Enabled then
				RR_Tooltips[ID] = RollerName[rr_CurrentRollID][CharID] .. " " .. RR_RollData[rr_CurrentRollID][CharID]["EPGPValues"] .. " PR: " .. RR_EPGP_PRValue[rr_CurrentRollID][CharID]
			end
		else
			RR_Tooltips[ID] = ""
		end
		
		--[[
		RollerName[rr_rollID][j]
		RollerRoll[rr_rollID][j]
		RR_EPGP_PRValue[rr_rollID][j]
		
		RR_EPGP_EPGPValues[rr_rollID][j]
		RaidRoll_LowHigh[rr_rollID][j]
		--]]
		end
	end
	
	GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("bottomleft", _G[ID], "top", 0, 0)
	GameTooltip:ClearLines()
	GameTooltip:SetText(RR_Tooltips[ID])
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function RR_SetupSlashCommands()
	SLASH_RR1 = "/rr"
	SLASH_RR2 = "/raidroll"
	SLASH_RR3 = "/rrl"

	SlashCmdList["RR"] = RR_Command
end

function RaidRoll_OnLoad(self)
 
 RR_Test("Kilerpet's Raid Roll Addon - Loaded")
 
  -- local f = CreateFrame("Frame")
 
  self:RegisterEvent("CHAT_MSG_SYSTEM")
  
  self:RegisterEvent("CHAT_MSG_PARTY")
  self:RegisterEvent("CHAT_MSG_PARTY_LEADER")
	self:RegisterEvent("CHAT_MSG_INSTANCE_CHAT")
	self:RegisterEvent("CHAT_MSG_INSTANCE_CHAT_LEADER")
	self:RegisterEvent("GROUP_ROSTER_UPDATE")
	self:RegisterEvent("PLAYER_GUILD_UPDATE")
  
  self:RegisterEvent("CHAT_MSG_RAID")
  self:RegisterEvent("CHAT_MSG_RAID_LEADER")
  self:RegisterEvent("CHAT_MSG_RAID_WARNING")
  self:RegisterEvent("CHAT_MSG_SAY")
  self:RegisterEvent("CHAT_MSG_YELL")
  self:RegisterEvent("CHAT_MSG_WHISPER")
  --self:RegisterEvent("CHAT_MSG_ADDON")
	self:RegisterEvent("GUILD_ROSTER_UPDATE")
	RegisterAddonMessagePrefix("RRL")
  self:RegisterEvent("ADDON_LOADED")   
  self:RegisterEvent("VARIABLES_LOADED")  -- Fired when saved variables are loaded

  RR_ClearAllData_Startup()
  
  --  f:SetScript("OnEvent", RaidRoll_Event)

  -- Hook Looting events
  local RR_LootEventHook = CreateFrame("Frame")
 
  RR_LootEventHook:RegisterEvent("LOOT_OPENED")
  RR_LootEventHook:RegisterEvent("LOOT_CLOSED")
  RR_LootEventHook:RegisterEvent("PARTY_LOOT_METHOD_CHANGED")
  RR_LootEventHook:RegisterEvent("CHAT_MSG_ADDON")
  
  RR_LootEventHook:SetScript("OnEvent", RR_LootWindowEvent)
end
  
function RR_ClearAllData_Startup()
  RR_Has_Rolled = false
  RR_Rolling_on_item = true
  
  rr_rollID = 0
  rr_CurrentRollID = 0
  
  RR_ScrollOffset = 0
  
  -- Define the various arrays
  rr_Roll = {}
  rr_PlayersRolled = {}
  rr_Item = {}
  rr_playername = {}
  RollerRoll = {}
  RollerName = {}
  RollerGroup = {}
  MaxPlayers = {}
  RollerFirst = {}
  RollerRank = {}
  RollerRankIndex = {}
  HasRolled = {}
  Roll_Number = {}
  RR_LegitRoll = {}
  RaidRoll_LegitRoll = {}
  if RaidRoll_DBPC == nil then RaidRoll_DBPC = {} end
  if RaidRoll_DBPC[UnitName("player")] == nil then RaidRoll_DBPC[UnitName("player")] = {} end
  if RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] = {} end
  if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] = {} end
  if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] = {} end
  RollerColor = {}
  RR_EPGPAboveThreshold = {}
  RR_EPGP_PRValue = {}
  RR_RollData = {}
  
  rr_Item[0] = "ID #0"
  
  RollerName[0] = {}
  
  RollerName[0][1] = ""
  
  RR_Timestamp = 0
  
  RR_Doing_a_New_Roll = false
  
  if RR_LastItemDataReSent == nil then RR_LastItemDataReSent = time() - 60 end
end

function RaidRoll_Window_Scroll(direction)
	if not MaxPlayers[rr_CurrentRollID] then return end
	local limit = math.max(1, MaxPlayers[rr_CurrentRollID] - 4)
	local position = math.max(1, math.min(limit, RaidRoll_Slider:GetValue() - direction * 3))
	RR_ScrollOffset = position - 1
	RR_Display(rr_CurrentRollID)
end

-- TOGGLE THE OPTIONS MENU
function RR_Roll_Options_Toggle()

	if RR_BottomFrame:IsShown() then
		_G["RaidRoll_Catch_All"]:Hide()
		_G["RaidRoll_Allow_All"]:Hide()
		RR_BottomFrame:Hide()
	else
		_G["RaidRoll_Catch_All"]:Show()
		_G["RaidRoll_Allow_All"]:Show()
		RR_BottomFrame:Show()
	end
end

----------------------------------------------------------------------------------------------

local function StartRollTimer(offset)
	RR_Timestamp = time() + (offset or 0)
	RR_RollCountdown, RR_AnnounceCountdowns = false, false
	RR_HasAnnounced_10_Sec, RR_HasAnnounced_5_Sec = false, false
end

function RaidRoll_Event(self, event, ...)
	local arg1, arg2, arg3, arg4, arg5, arg6 = ...
  
	if event == "CHAT_MSG_ADDON" and arg1 == "RAIDROLL" then
		RR_Test("|cFF11aacc" .. arg2 .. " found.")
		if RaidRoll_DB == nil then RaidRoll_DB = {} end
		if RaidRoll_DB["Amount"] == nil then RaidRoll_DB["Amount"] = 1 end
		if RaidRoll_DB["Names"] == nil then RaidRoll_DB["Names"] = {} end
		
		local CharacterWasFound = false
		
		for i = 1, RaidRoll_DB["Amount"] do
			if RaidRoll_DB["Names"][i] == arg2 then CharacterWasFound = true	end
		end
			
		if CharacterWasFound == false then
			RaidRoll_DB["Names"][RaidRoll_DB["Amount"]] = arg2
			RaidRoll_DB["Amount"] = RaidRoll_DB["Amount"] + 1
		end
	end

    -- Set up the variables with default values and set up the check boxes
	if event == "VARIABLES_LOADED" then
		RefreshGuildRoster()
		RR_SetupVariables()
		RR_RequestGuildRoster()
		RR_SetupSlashCommands()
		RR_EPGP_Setup()
	end
	
	if not RaidRoll_DB or not RaidRoll_DBPC then return end
	if event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
		RefreshGuildRoster()
		RR_GuildRankUpdate()
		if MaxPlayers and MaxPlayers[rr_rollID] and MaxPlayers[rr_rollID] > 0 and time() < RR_Timestamp + 60 then
			rr_RollSort(rr_rollID)
		end
	elseif event == "GROUP_ROSTER_UPDATE" and RaidRoll_LootTrackerLoaded and RaidRoll_Loot_Slider then
		RR_Loot_Display_Refresh()
	end

	-- Debugging, show the events that occured and the arguments
	if RaidRoll_DB ~= nil then
		if RaidRoll_DB["debug"] == true then 
			if arg1 == nil or (arg1 ~= nil and (arg1 ~= "Crb" and arg1 ~= "LGP")) then
				RR_Test("An event has occured")
				RR_Test(event) 
				if arg1 ~= nil then RR_Test("1 .. " .. tostring(arg1)) end
				if arg2 ~= nil then RR_Test("2 .. " .. tostring(arg2)) end
				if arg3 ~= nil then RR_Test("3 .. " .. tostring(arg3)) end
				if arg4 ~= nil then RR_Test("4 .. " .. tostring(arg4)) end
				if arg5 ~= nil then RR_Test("5 .. " .. tostring(arg5)) end
				if arg6 ~= nil then RR_Test("6 .. " .. tostring(arg6)) end
			end
		end
	end

	local options = RaidRoll_DBPC[UnitName("player")]
	if not options or not Raid_Roll_AutoUpdate or type(arg1) ~= "string" then return end
	if event == "CHAT_MSG_SYSTEM" then
		local name, roll, low, high = RR_RollHandler(arg1)
		if name then RR_ARollHasOccured(name, roll, low, high) end
		return
	end
	local public = event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_PARTY_LEADER"
		or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_RAID_LEADER"
		or event == "CHAT_MSG_INSTANCE_CHAT" or event == "CHAT_MSG_INSTANCE_CHAT_LEADER"
		or event == "CHAT_MSG_RAID_WARNING" or event == "CHAT_MSG_SAY"
	if not public and event ~= "CHAT_MSG_WHISPER" then return end
	local message = strtrim(strlower(arg1))
	if arg2 and options.RR_RollCheckBox_Track_EPGPSays and message == "!epgp" then
		RR_ARollHasOccured(arg2, 1, 1, 100, true)
		return
	end
	if arg2 and options.RR_RollCheckBox_Track_Bids then
		local bid = tonumber(message:match("^!bid%s+(%d+)$"))
		if not bid and message == "!bid" and options.RR_RollCheckBox_Num_Not_Req then bid = 0 end
		if bid then
			RR_ARollHasOccured(arg2, bid, 1, 100, true)
			return
		end
	end
	if not public then return end
	if event == "CHAT_MSG_SAY" and IsInGroup() then
		local members = CurrentGroupMembers()
		if not arg2 or not members[strlower(Ambiguate(arg2, "none"))] then return end
	end
	if arg1:find(RAIDROLL_LOCALE["Rolling_Ends_in_10_Sec"], 1, true) then
		RR_FinishRolling(true, 10)
	elseif arg1:find(RAIDROLL_LOCALE["Rolling_Ends_in_5_Sec"], 1, true) then
		RR_HasAnnounced_10_Sec = true
		RR_FinishRolling(true, 5)
	end
	local first, last = arg1:find("|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h.-|h|r")
	if not first then return end
	local announcement = (arg1:sub(1, first - 1) .. arg1:sub(last + 1)):gsub("[A-Z]", strlower)
	if announcement:find("raid roll", 1, true) or announcement:find("re-rolling", 1, true) then return end
	if event ~= "CHAT_MSG_RAID_WARNING" and not announcement:find("roll", 1, true)
		and not announcement:find("ролл", 1, true) and not announcement:find("Ролл", 1, true)
		and not announcement:find("РОЛЛ", 1, true) then return end
	RR_RequestGuildRoster()
	StartRollTimer(options.Time_Offset)
	RR_Doing_a_New_Roll = false
	RR_Rolling_on_item = true
	if rr_Item[rr_rollID] ~= "ID #" .. rr_rollID or RollerName[rr_rollID][1] ~= "" then
		rr_rollID = rr_rollID + 1
		if rr_CurrentRollID + 1 == rr_rollID then rr_CurrentRollID = rr_rollID end
	end
	rr_Item[rr_rollID] = arg1:sub(first, last)
	rr_RollSort(rr_rollID, 0, "", true)
end

function RR_ARollHasOccured(Name, Roll, Low, High, isBid)

	if not Name or Name == "" then return end
	Name = Ambiguate(Name, "none")
	RR_RequestGuildRoster()

	local Roll = tonumber(Roll)
	local Low = tonumber(Low)
	local High = tonumber(High)
	if not Roll or not Low or not High then return end
	if RR_Has_Rolled and GetTime() > Raid_Roll_AutoUpdate_Time then RR_Has_Rolled = false end
	if RR_Has_Rolled and not isBid and Name == UnitName("player") and Low == 1 and High == RR_num then
		RR_Has_Rolled = false
		if not IsInGroup() or not SameRoster(GroupRoster()) then return RR_Test(RAIDROLL_LOCALE["Roster_Changed"]) end
		if RR_Name_Array[Roll] then
			SendChatMessage(">>> " .. RR_Name_Array[Roll] .. " " .. RAIDROLL_LOCALE["Wins"] .. " <<<", RR_GroupChannel())
		end
		return
	end

	-- Standard Roll Catcher
	if RR_Rolling_on_item == true then
		local members = CurrentGroupMembers()
		if members and not members[strlower(Name)] then return end
		-- Debugging, tells us how long after the announcement the roll was detected
		if RaidRoll_DB["debug"] == true then RR_Test("Roll detected " .. time() - RR_Timestamp .. " seconds after announcement") end
			
		-- If its less than 60 seconds after then accept the roll
		if time() < RR_Timestamp + 60 or RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] == true then
			--This creates a new window for rolls made more than 60 seconds after the last roll if the option to track unannounced rolls is turned on
			if RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] == true then
				if time() >= RR_Timestamp + 60 then
					RR_NewRoll()
				end
			end
			
			-- This controls the showing of the window (true = show window, false = dont show window)
			if RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] == true then
				RR_RollFrame:Show()
				RR_NAME_FRAME:Show()
			end
				
			-- Find out if the roll is a standard (1-100) roll or not
            local LegitRoll
			if High == 100 and Low == 1 then
				LegitRoll = true
				if RaidRoll_DB["debug"] == true then RR_Test("Standard roll detected") end
			else
				LegitRoll = false
			end
			
			local LowHigh = "(" .. Low .. "-" .. High .. ")"
			
			-- This being false tells us that we should begin decrementing the counter
			RR_Doing_a_New_Roll = false
			
			-- Create a new array for rolls if needed
			if rr_Roll[rr_rollID] == nil then rr_Roll[rr_rollID] = {} end
			
			-- If the person has not rolled yet
			if rr_Roll[rr_rollID][Name] == nil then
				-- Record their roll
				rr_Roll[rr_rollID][Name] = tonumber(Roll)
				
				-- If the list of players that rolled is empty then set it to 1, otherwise add 1 to it
				if rr_PlayersRolled[rr_rollID] == nil then 
					rr_PlayersRolled[rr_rollID] = 1
				else
					rr_PlayersRolled[rr_rollID] = rr_PlayersRolled[rr_rollID] + 1
				end
				
				if RaidRoll_DB["debug"] == true then RR_Test("Total players rolled: " .. rr_PlayersRolled[rr_rollID])	end
				if rr_playername[rr_rollID] == nil then	rr_playername[rr_rollID] = {} end
				rr_playername[rr_rollID][rr_PlayersRolled[rr_rollID]] = Name	
				
				rr_RollSort(rr_rollID, Roll, Name, true, true, LegitRoll, LowHigh)
			else
				rr_RollSort(rr_rollID, Roll, Name, true, false, LegitRoll, LowHigh)
				
				if IsInGroup() and RR_CanAnnounce() and RaidRoll_DBPC[UnitName("player")].RR_Roll_Tracking_Enabled
					and RR_RollCheckBox_Multi_Rollers:GetChecked() then
					SendChatMessage(RAIDROLL_LOCALE["Multiroll_by"] .. Name, RR_GroupChannel())
				end 
			end
		end
	end
	
end

local function RollPattern(format)
	local pattern, order, cursor = "^", {}, 1
	local function Escape(text)
		return (text:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
	end
	for first, position, kind, after in format:gmatch("()%%(%d*)%$?([sd])()") do
		pattern = pattern .. Escape(format:sub(cursor, first - 1)) .. (kind == "s" and "(.+)" or "(%d+)")
		order[#order + 1] = tonumber(position) or #order + 1
		cursor = after
	end
	return pattern .. Escape(format:sub(cursor)) .. "$", order
end

local rollPattern, rollOrder = RollPattern(RANDOM_ROLL_RESULT)

function RR_RollHandler(msg)
	if type(msg) ~= "string" then return end
	local fields = {}
	for i, value in ipairs({msg:match(rollPattern)}) do fields[rollOrder[i]] = value end
	local name, roll, low, high = fields[1], tonumber(fields[2]), tonumber(fields[3]), tonumber(fields[4])
	if not name or not roll or not low or not high or roll < low or roll > high then return end
	name = name:match("|Hplayer:([^:|]+)") or name
	return Ambiguate(name, "none"), roll, low, high
end

-- PlayerRoll = the roll performed 
-- PlayerName = the name of the player who rolled
-- rr_rollID = the id of the list
-- rr_FirstRoll = was it this persons first roll? (true / false)
-- rr_AddedPlayer = if we added a player this is true, otherwise it is false (for re-sorting)
local function Precedes(id, a, b, options)
	if not options.RR_Accept_All_Rolls and RaidRoll_LegitRoll[id][a] ~= RaidRoll_LegitRoll[id][b] then
		return RaidRoll_LegitRoll[id][a]
	end
	if not options.RR_AllowExtraRolls and RollerFirst[id][a] ~= RollerFirst[id][b] then
		return RollerFirst[id][a]
	end
	if options.RR_RankPriority then
		local ranks = RaidRoll_DB["Rank Priority"]
		local left = ranks[RollerRankIndex[id][a] + 1] or 0
		local right = ranks[RollerRankIndex[id][b] + 1] or 0
		if left ~= right then return left > right end
	end
	if RR_EPGPHasLoaded and options.RR_EPGP_Enabled then
		if options.RR_EPGP_Priority and RR_EPGPAboveThreshold[id][a] ~= RR_EPGPAboveThreshold[id][b] then
			return RR_EPGPAboveThreshold[id][a]
		end
		local left, right = RR_RollData[id][a].priority, RR_RollData[id][b].priority
		if left ~= right then return left > right end
	end
	return RollerRoll[id][a] > RollerRoll[id][b]
end

local function RefreshRollPriority(id, index)
	local name = RollerName[id][index]
	local member = RR_GuildMember(name)
	RollerRank[id][index] = member and member.rank or ""
	RollerRankIndex[id][index] = member and member.index or 10
	local pr, eligible, ep, gp = RR_GetEPGPCharacterData(name)
	RR_EPGPAboveThreshold[id][index], RR_EPGP_PRValue[id][index] = eligible, math.ceil(pr * 100) / 100
	local data = RR_RollData[id][index]
	data.EPGPValues = "EP: " .. ep .. " GP: " .. gp
	data.priority = pr
end

function rr_RollSort(id, roll, name, adding, first, standard, range)
	local options = RaidRoll_DBPC[UnitName("player")]
	if not MaxPlayers[id] then
		if not adding then return end
		MaxPlayers[id] = 0
		for _, column in ipairs({RollerName, RollerRoll, RollerFirst, RollerRank, RollerRankIndex, HasRolled,
			Roll_Number, RaidRoll_LegitRoll, RollerColor, RR_EPGPAboveThreshold, RR_EPGP_PRValue, RR_RollData}) do
			column[id] = {}
		end
		for i = 1, 5 do
			RollerName[id][i], RollerRoll[id][i], RollerFirst[id][i] = "", 0, false
			RollerRank[id][i], RollerRankIndex[id][i], Roll_Number[id][i] = "", 11, 0
			RaidRoll_LegitRoll[id][i], RollerColor[id][i] = false, ""
			RR_EPGPAboveThreshold[id][i], RR_EPGP_PRValue[id][i] = false, 0
		end
	end
	if adding and name and name ~= "" then
		local index = MaxPlayers[id] + 1
		MaxPlayers[id] = index
		HasRolled[id][name] = (HasRolled[id][name] or 0) + 1
		Roll_Number[id][index] = HasRolled[id][name]
		RollerName[id][index], RollerRoll[id][index] = name, tonumber(roll) or 0
		RollerFirst[id][index], RaidRoll_LegitRoll[id][index] = not not first, not not standard
		local class = options.RR_ShowClassColors and RollClass(name)
		RollerColor[id][index] = class and RR_GetClassColor(class) or ""
		RR_RollData[id][index] = {LowHigh = range or "(1-100)"}
		RefreshRollPriority(id, index)
	elseif not adding and id == rr_rollID and time() < RR_Timestamp + 60 then
		for i = 1, MaxPlayers[id] do RefreshRollPriority(id, i) end
	end
	for i = 2, MaxPlayers[id] do
		local j = i
		while j > 1 and Precedes(id, j, j - 1, options) do
			RaidRoll_Flip(id, j - 1)
			j = j - 1
		end
	end
	if rr_CurrentRollID == id then RR_Display(id) end
end

function RaidRoll_Flip(rr_rollID, j)

	local temp_arr = { { {} } }

	temp_arr = RR_RollData[rr_rollID][j + 1]
	RR_RollData[rr_rollID][j + 1] = RR_RollData[rr_rollID][j]
	RR_RollData[rr_rollID][j] = temp_arr

	local temp = RollerRoll[rr_rollID][j + 1]
	RollerRoll[rr_rollID][j + 1] = RollerRoll[rr_rollID][j]
	RollerRoll[rr_rollID][j] = temp
	
	temp = RollerName[rr_rollID][j + 1]
	RollerName[rr_rollID][j + 1] = RollerName[rr_rollID][j]
	RollerName[rr_rollID][j] = temp
	
	temp = RollerRank[rr_rollID][j + 1]
	RollerRank[rr_rollID][j + 1] = RollerRank[rr_rollID][j]
	RollerRank[rr_rollID][j] = temp
	
	temp = RollerRankIndex[rr_rollID][j + 1]
	RollerRankIndex[rr_rollID][j + 1] = RollerRankIndex[rr_rollID][j]
	RollerRankIndex[rr_rollID][j] = temp
	
	temp = RollerFirst[rr_rollID][j + 1]
	RollerFirst[rr_rollID][j + 1] = RollerFirst[rr_rollID][j]
	RollerFirst[rr_rollID][j] = temp
	
	temp = Roll_Number[rr_rollID][j + 1]
	Roll_Number[rr_rollID][j + 1] = Roll_Number[rr_rollID][j]
	Roll_Number[rr_rollID][j] = temp
	
	temp = RaidRoll_LegitRoll[rr_rollID][j + 1]
	RaidRoll_LegitRoll[rr_rollID][j + 1] = RaidRoll_LegitRoll[rr_rollID][j]
	RaidRoll_LegitRoll[rr_rollID][j] = temp
	
	temp = RollerColor[rr_rollID][j + 1]
	RollerColor[rr_rollID][j + 1] = RollerColor[rr_rollID][j]
	RollerColor[rr_rollID][j] = temp
	
	temp = RR_EPGPAboveThreshold[rr_rollID][j + 1]
	RR_EPGPAboveThreshold[rr_rollID][j + 1] = RR_EPGPAboveThreshold[rr_rollID][j]
	RR_EPGPAboveThreshold[rr_rollID][j] = temp
	
	temp = RR_EPGP_PRValue[rr_rollID][j + 1]
	RR_EPGP_PRValue[rr_rollID][j + 1] = RR_EPGP_PRValue[rr_rollID][j]
	RR_EPGP_PRValue[rr_rollID][j] = temp
end

local function RefreshRollTimer(frame)
	local now = time()
	if frame.lastRollUpdate == now then return end
	if not RR_RollCountdown and not RR_Doing_a_New_Roll and frame.lastRollUpdate >= RR_Timestamp + 60 then return end
	RR_Update_Name_Frame(rr_CurrentRollID)
end

function RR_Update_Name_Frame(RR_DisplayID)
	local options = RaidRoll_DBPC[UnitName("player")]
	local announce = IsInGroup() and (RR_AnnounceCountdowns or
		(options.RR_Roll_Tracking_Enabled and options.RR_RollCheckBox_Auto_Announce and RR_CanAnnounce()))

	-- This allows auto-reporting of 10 and 5 seconds left
	if not RR_Doing_a_New_Roll and time() < RR_Timestamp + 48 then
		if announce then
			if RR_RollCountdown ~= true then
				RR_RollCountdown = true
				RR_HasAnnounced_10_Sec = false
				RR_HasAnnounced_5_Sec = false
			end
		end
	end

	if 	rr_Item[rr_CurrentRollID] ~= "ID #" .. rr_CurrentRollID and (time() > RR_Timestamp + 59 or rr_CurrentRollID ~= rr_rollID) then
		RaidRoll_AnnounceWinnerButton:Show()
		RR_Roll_5SecAndAnnounce:SetWidth(145)
	else
		RaidRoll_AnnounceWinnerButton:Hide()
		RR_Roll_5SecAndAnnounce:SetWidth(168)
	end
	
	if 	rr_Item[rr_CurrentRollID] ~= "ID #" .. rr_CurrentRollID and (time() > RR_Timestamp + 59 or rr_CurrentRollID ~= rr_rollID) then
		
		local Winner = RR_FindWinner(rr_CurrentRollID)
		
		if 	Winner  ~= "" then
			RR_Roll_5SecAndAnnounce:SetText(string.format(RAIDROLL_LOCALE["Award"], Winner))
		else
			RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["No_Winner"])
		end
	elseif 	(time() > RR_Timestamp + 59 or rr_CurrentRollID ~= rr_rollID) then
		RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["No_Item"])
	else
		if RR_Doing_a_New_Roll == true then
			RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["Awaiting Rolls"])
		else
			if (60 - (time() - RR_Timestamp)) <= 11 or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] == true then
				RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["Finish_Early"])
			else
				RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["10_Sec_Announce_Winner"])
			end
		end
	end

	l_RR_DisplayID = RR_DisplayID

	-- If you clicked "new roll" then dont  decrement the timer (unless there was a roll performed)
	if RR_Doing_a_New_Roll == true then RR_Timestamp = time() + RaidRoll_DBPC[UnitName("player")]["Time_Offset"] end

	if time() < RR_Timestamp + 60 and rr_rollID == rr_CurrentRollID then
		_G["RR_Itemname"]:SetText("(" .. 60 - time() + RR_Timestamp .. ") " .. rr_Item[l_RR_DisplayID])
	else
		_G["RR_Itemname"]:SetText(rr_Item[l_RR_DisplayID])
	end
	
	if RR_RollCountdown == true then
		
	-- What channel to announce it in?
		rr_AnnounceType = RR_GroupChannel()
		
		if RR_HasAnnounced_10_Sec == false and time() < RR_Timestamp + 55 and time() > RR_Timestamp + 49 then
			RR_HasAnnounced_10_Sec = true
			if announce then
				SendChatMessage(RAIDROLL_LOCALE["Rolling_Ends_in_10_Sec"], rr_AnnounceType)
			end
		end
		
		if RR_HasAnnounced_5_Sec == false and time() < RR_Timestamp + 60 and time() > RR_Timestamp + 54 then
			RR_HasAnnounced_5_Sec = true
			if announce then
				SendChatMessage(RAIDROLL_LOCALE["Rolling_Ends_in_5_Sec"], rr_AnnounceType)
			end
		end
		
		-- Announce the winner when the time runs out
		if time() >= RR_Timestamp + 60 then
			
			if RR_RollCountdown == true then
				if announce then
				
					local Winner, Roll, EPGP = RR_FindWinner(rr_rollID)
                    local Winner_Message
					
					if Winner  ~= "" then
						
						if RR_EPGPHasLoaded and RaidRoll_DBPC[UnitName("player")].RR_EPGP_Enabled then
							if rr_Item[rr_rollID] == "ID #" .. rr_rollID then
								Winner_Message = string.format(RAIDROLL_LOCALE["won_PR_value"], Winner, EPGP)
							else
								Winner_Message = string.format(RAIDROLL_LOCALE["won_item_PR_value"], Winner, rr_Item[rr_rollID], EPGP)
							end
						else
							if rr_Item[rr_rollID] == "ID #" .. rr_rollID then
								Winner_Message = string.format(RAIDROLL_LOCALE["won_with"], Winner, Roll)
							else
								Winner_Message = string.format(RAIDROLL_LOCALE["won_item_with"], Winner, rr_Item[rr_rollID], Roll)
							end
						end
					else
						Winner_Message = string.format(RAIDROLL_LOCALE["No_winner_for"], rr_Item[rr_rollID])
					end
					
					SendChatMessage(Winner_Message, rr_AnnounceType)
					
					if IsInGuild() and RR_RollCheckBox_GuildAnnounce:GetChecked() then
						if RR_RollCheckBox_GuildAnnounce_Officer:GetChecked() then
							SendChatMessage(Winner_Message, "OFFICER")
						else
							SendChatMessage(Winner_Message, "GUILD")
						end
					end
				end

				RR_AnnounceCountdowns = false
				RR_RollCountdown = false
			end
		end
	end
	
	--[[
			for i=1,MaxPlayersValue-1 do
			if RollerName[rr_rollID][i]  == nil then RollerName[rr_rollID][i]  = "" end
			if RollerRoll[rr_rollID][i]  == nil then RollerRoll[rr_rollID][i]  = 0  end
			if RollerFirst[rr_rollID][i] == nil then RollerFirst[rr_rollID][i] = false end
			if RollerRank[rr_rollID][i]  == nil then RollerRank[rr_rollID][i]  = "" end
			if RollerRankIndex[rr_rollID][i]  == nil then RollerRankIndex[rr_rollID][i]  = 11 end
			if RaidRoll_LegitRoll[rr_rollID][i]  == nil then RaidRoll_LegitRoll[rr_rollID][i]  = false end
			if RollerColor[rr_rollID][i]  == nil then RollerColor[rr_rollID][i]  = ""  end
			if RR_EPGPAboveThreshold[rr_rollID][i] == nil then RR_EPGPAboveThreshold[rr_rollID][i] = false end
			if RR_EPGP_PRValue[rr_rollID][i] == nil then RR_EPGP_PRValue[rr_rollID][i] = 0 end
		end
	--]]
	
	--RR_width = _G["RR_Itemname"]:GetWidth()

	RR_NAME_FRAME:SetWidth(_G["RR_Itemname"]:GetWidth() + 20)
	
	--if RR_width + 45 > 185 then
	--	RR_RollFrame:SetWidth(RR_width+45)
	--else
	--	RR_RollFrame:SetWidth(185)
	--end
	
	if not RR_NAME_FRAME.lastRollUpdate then
		RR_NAME_FRAME:SetScript("OnUpdate", RefreshRollTimer)
	end
	RR_NAME_FRAME.lastRollUpdate = time()
end

function RR_FindWinner(rollID)
	local options = RaidRoll_DBPC[UnitName("player")]
	if IsInGuild() and not next(guildRoster) and (options.RR_RankPriority
		or (RR_EPGPHasLoaded and options.RR_EPGP_Enabled and CanViewOfficerNote())) then
		return "", 0, 0
	end
	local ignored = RR_IgnoredList and RR_IgnoredList[rollID]
	local members = CurrentGroupMembers()
	local best
	for i = 1, MaxPlayers and MaxPlayers[rollID] or 0 do
		local name = RollerName[rollID][i]
		if name and name ~= "" and (not members or members[strlower(name)])
			and not (ignored and ignored[string.lower(name)])
			and (options.RR_Accept_All_Rolls or RaidRoll_LegitRoll[rollID][i])
			and (options.RR_AllowExtraRolls or RollerFirst[rollID][i])
			and (not best or Precedes(rollID, i, best, options)) then
			best = i
		end
	end
	if not best then return "", 0, 0 end
	return RollerName[rollID][best], RollerRoll[rollID][best], RR_EPGP_PRValue[rollID][best]
end

function RR_Display(RR_DisplayID)

	RR_HasDisplayedAlready = true
	if l_RR_DisplayID ~= RR_DisplayID then RR_ScrollOffset = 0 end
	local limit = math.max(1, (MaxPlayers[RR_DisplayID] or 0) - 4)
	RR_ScrollOffset = math.max(0, math.min(RR_ScrollOffset, limit - 1))
	RaidRoll_Slider:SetMinMaxValues(1, limit)
	if RaidRoll_Slider:GetValue() ~= RR_ScrollOffset + 1 then RaidRoll_Slider:SetValue(RR_ScrollOffset + 1) end

	l_RR_DisplayID = RR_DisplayID

	if RollerGroup[l_RR_DisplayID] == nil then RollerGroup[l_RR_DisplayID] = {} end

	--- If the current roll is the latest rol it shows a 60 second countdown
	RR_Update_Name_Frame(l_RR_DisplayID)
	
	if RollerFirst[RR_DisplayID] ~= nil and RollerFirst[RR_DisplayID][1] ~= nil then
		for i = 1, 5 do
			
			--To make sure these are not nil values
			local mark = ""
			local color = ""
			
			_G["RR_RollerPos" .. i]:SetText(i + RR_ScrollOffset .. ":")
			
			if RollerFirst[RR_DisplayID][i + RR_ScrollOffset] == false then
				color = "|cFF11aacc"
			else
				color = "|cFFFF0000|r"
			end
			
			
		-- Checks to see if the roll should be shown
		-- RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"]
		-- RaidRoll_LegitRoll
		
			if RollerName[RR_DisplayID][i + RR_ScrollOffset] == "" or (RaidRoll_LegitRoll[RR_DisplayID][i + RR_ScrollOffset] == false and RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] == false) or (RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] == false and RollerFirst[RR_DisplayID][i + RR_ScrollOffset] == false) then
				_G["RR_Roller" .. i]:SetText("")
				_G["RR_Rolled" .. i]:SetText("")
				_G["Raid_Roll_Rank_String" .. i]:SetText("")
				_G["RR_Group" .. i]:SetText("")
			else
				local Name_low = string.lower(RollerName[RR_DisplayID][i + RR_ScrollOffset])
				
				if RR_IgnoredList == nil then RR_IgnoredList = {} end
				if RR_IgnoredList[RR_DisplayID] == nil then RR_IgnoredList[RR_DisplayID] = {} end

				
				if RR_IgnoredList[RR_DisplayID][Name_low] == true then
					if (GetLocale() ~= "zhTW") then
						_G["RR_Roller" .. i]:SetFont(STANDARD_TEXT_FONT, 12, "THICKOUTLINE")
					end
					if (GetLocale() == "zhCN") then
						_G["RR_Roller" .. i]:SetFont("Fonts\\ZYKai_T.TTF", 12, "THICKOUTLINE")
					end
				else
					if (GetLocale() ~= "zhTW") then
						_G["RR_Roller" .. i]:SetFont(STANDARD_TEXT_FONT, 12)
					end
					if (GetLocale() == "zhCN") then
						_G["RR_Roller" .. i]:SetFont("Fonts\\ZYKai_T.TTF", 12)
					end
				end
				
				if RollerName[RR_DisplayID][i + RR_ScrollOffset] then
					
					if RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][strlower(RollerName[RR_DisplayID][i + RR_ScrollOffset])] == true then 
						if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] ~= nil then
							if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"][strlower(RollerName[RR_DisplayID][i + RR_ScrollOffset])] ~= nil then
								mark = RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"][strlower(RollerName[RR_DisplayID][i + RR_ScrollOffset])] 
							end
						end
					else
						mark = "" 
					end
				end
				
				if RollerColor[RR_DisplayID][i + RR_ScrollOffset] ~= nil and RollerColor[RR_DisplayID][i + RR_ScrollOffset] ~= "" then
					_G["RR_Roller" .. i]:SetText(color .. mark .. RollerColor[RR_DisplayID][i + RR_ScrollOffset] ..  RollerName[RR_DisplayID][i + RR_ScrollOffset] .. "|r")
				else
					_G["RR_Roller" .. i]:SetText(color .. mark ..  RollerName[RR_DisplayID][i + RR_ScrollOffset])
				end
				
				if RollerName[RR_DisplayID][i + RR_ScrollOffset] == "" then
					_G["RR_Rolled" .. i]:SetText("")
				else
					if RR_EPGPHasLoaded and RaidRoll_DBPC[UnitName("player")].RR_EPGP_Enabled then
						-- Display epgp values instead of rolls
						RR_Rolled:SetText("PR")
						if RR_EPGPAboveThreshold[RR_DisplayID][i + RR_ScrollOffset] ~= true then
							_G["RR_Rolled" .. i]:SetText("|cFFC41F3B" .. RR_EPGP_PRValue[RR_DisplayID][i + RR_ScrollOffset])	-- not above threshold (red)
						else
							_G["RR_Rolled" .. i]:SetText("|cFFABD473" .. RR_EPGP_PRValue[RR_DisplayID][i + RR_ScrollOffset])	-- above threshold (green)
						end
					else
						RR_Rolled:SetText("Roll")
                        local ExtraChar
						if RaidRoll_LegitRoll[RR_DisplayID][i + RR_ScrollOffset] == true then
							ExtraChar = ""
						else
							ExtraChar = "*"
						end
						
						if RollerFirst[RR_DisplayID][i + RR_ScrollOffset] == true then
							_G["RR_Rolled" .. i]:SetText(color .. RollerRoll[RR_DisplayID][i + RR_ScrollOffset] .. ExtraChar)
						else
							_G["RR_Rolled" .. i]:SetText(color .. "(" .. Roll_Number[RR_DisplayID][i + RR_ScrollOffset] .. ") " .. RollerRoll[RR_DisplayID][i + RR_ScrollOffset] .. ExtraChar)
						end
					end
				end
				
				if RollerRankIndex[RR_DisplayID][i + RR_ScrollOffset] == 99 then
					_G["Raid_Roll_Rank_String" .. i]:SetText("")
				else
					_G["Raid_Roll_Rank_String" .. i]:SetText(color .. "(" .. RollerRankIndex[RR_DisplayID][i + RR_ScrollOffset] .. ") " .. RollerRank[RR_DisplayID][i + RR_ScrollOffset])
				end
				
				RollerGroup[RR_DisplayID][i + RR_ScrollOffset] = nil
				if IsInRaid() then
					for j = 1, GetNumGroupMembers() do
						local name, _, group = GetRaidRosterInfo(j)
						if name and Ambiguate(name, "none") == RollerName[RR_DisplayID][i + RR_ScrollOffset] then
							RollerGroup[RR_DisplayID][i + RR_ScrollOffset] = group
							break
						end
					end
				end
				
				if RollerGroup[RR_DisplayID][i + RR_ScrollOffset] == nil then RollerGroup[RR_DisplayID][i + RR_ScrollOffset] = "" end
				_G["RR_Group" .. i]:SetText(color .. RollerGroup[RR_DisplayID][i + RR_ScrollOffset])
			end
		end
	end

	-- This controls the showing of the window (true = show window, false = dont show window)
		if RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] == true then
			RR_RollFrame:Show()
			RR_NAME_FRAME:Show()
		end
	
	if rr_rollID ~= 0 then
		if rr_CurrentRollID < rr_rollID then
			RR_Next:Enable()
		else
			RR_Next:Disable()
		end
		
		if rr_CurrentRollID > 0 then
			RR_Last:Enable()
		else
			RR_Last:Disable()
		end
	else
		RR_Last:Disable()
		RR_Next:Disable()
	end
end

function RR_Command(cmd)
	--Stuff that happens when you press /mm <command>

	RR_ItemLink = nil --clearing the variable

	local cmd_s = string.lower(cmd)

	if cmd_s == "options" or cmd_s == "option" or cmd_s == "config" then 
		RR_OptionsScreenToggle()
		return
	end

	if cmd_s == "zone" then 
		if not IsInRaid() then return end
		local members, other, distant = {}, {}, {}
		local here
		for i = 1, GetNumGroupMembers() do
			local name, _, _, _, _, _, zone = GetRaidRosterInfo(i)
			if name then
				local unit = "raid" .. i
				if UnitIsUnit(unit, "player") then
					here = zone
				elseif not CheckInteractDistance(unit, 1) then
					members[#members + 1] = {name = Ambiguate(name, "none"), zone = zone}
				end
			end
		end
		if not here then return end
		for _, member in ipairs(members) do
			local list = member.zone == here and distant or other
			list[#list + 1] = member.name
		end

		local function report(prefix, names)
			local line = ""
			for _, name in ipairs(names) do
				if line ~= "" and #prefix + #line + 2 + #name > 250 then
					SendChatMessage(prefix .. line, RR_GroupChannel())
					line = ""
				end
				line = line == "" and name or line .. ", " .. name
			end
			if line ~= "" then SendChatMessage(prefix .. line, RR_GroupChannel()) end
		end
		report(RAIDROLL_LOCALE["Players_in_another_zone"], other)
		report(RAIDROLL_LOCALE["Players_28_yd_from_me"], distant)
		if #members == 0 then SendChatMessage(RAIDROLL_LOCALE["Everyone_is_here"] .. " /cheer", RR_GroupChannel()) end
		return
	end

	if cmd_s == "loot" then 
		if RR_LOOT_FRAME:IsShown() then
			RR_LOOT_FRAME:Hide()
		else
			RR_LOOT_FRAME:Show()
		end
		return
	end

	if cmd_s == "debug" then
		if RaidRoll_DB["debug"] == nil then
			RaidRoll_DB["debug"] = true
		elseif RaidRoll_DB["debug"] == false then
			RaidRoll_DB["debug"] = true
		elseif RaidRoll_DB["debug"] == true then
			RaidRoll_DB["debug"] = false
		end
		
		if RaidRoll_DB["debug"] == true then
			RR_Test("Raid Roll - Debug Mode Enabled")
		end
		
		if RaidRoll_DB["debug"] == false then
			RR_Test("Raid Roll - Debug Mode Disabled")
		end
		return
	end
	
	if cmd_s == "debug2" then
		if RaidRoll_DB["debug2"] == nil then
			RaidRoll_DB["debug2"] = true
		elseif RaidRoll_DB["debug2"] == false then
			RaidRoll_DB["debug2"] = true
		elseif RaidRoll_DB["debug2"] == true then
			RaidRoll_DB["debug2"] = false
		end
		
		if RaidRoll_DB["debug2"] == true then
			RR_Test("Raid Roll - Debug2 Mode Enabled")
		end
		
		if RaidRoll_DB["debug2"] == false then
			RR_Test("Raid Roll - Debug2 Mode Disabled")
		end
		return
	end
	
	if cmd_s == "help" then
		for i = 1, 22 do
            if RAIDROLL_LOCALE["HELP" .. i] then
				RR_Test(RAIDROLL_LOCALE["HELP" .. i])
			end
		end
		return
	end
	
	if cmd_s == "epgp" then
		if RR_RollCheckBox_EPGPMode_panel:GetChecked() then
			RR_RollCheckBox_EPGPMode_panel:SetChecked(false)
			RR_Test("EPGP Mode - |cFFC41F3BDISABLED")
		else
			RR_RollCheckBox_EPGPMode_panel:SetChecked(true)
			RR_Test("EPGP Mode - |cFFABD473ENABLED")
		end
		RaidRoll_CheckButton_Update_Panel()
		RR_Display(rr_CurrentRollID)
		return
	end

	-- reset the position of the rolling frame
	if cmd_s == "reset" or cmd_s == "resetpos" then
		_G["RR_RollFrame"]:ClearAllPoints()
		_G["RR_RollFrame"]:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		RR_Display(rr_CurrentRollID)
		return
	end

	if cmd_s == "show" then
		RR_RollFrame:Show()
		RR_NAME_FRAME:Show()
		return
	end
	
	if cmd_s == "toggle" then
		if RR_RollFrame:IsShown() then
			RR_RollFrame:Hide()
			RR_NAME_FRAME:Hide()
		else
			RR_RollFrame:Show()
			RR_NAME_FRAME:Show()
		end
		return
	end
	
	if cmd_s == "test" then
		RR_Test("Kilerpet's Raid Roll Addon - Loaded")
		return
	end	
	
	if cmd_s == "unan" or cmd_s == "unannounced" then
		if RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] == true then
			RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] =  false
			RR_Test("Raid Roll: Auto-Tracking Rolls Disabled")
			RaidRoll_Catch_All:SetChecked(false)
		else
			RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] =  true
			RR_Test("Raid Roll: Auto-Tracking Rolls Enabled")
			RaidRoll_Catch_All:SetChecked(true)
		end
		RaidRoll_CheckButton_Update()
		return
	end	

	-- This controls the showing of the window (true = show window, false = dont show window)
	if cmd_s == "enable" then
		RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] = true
		RR_Test("Raid Roll: Raid Roll Tracking enabled. Type ''/rr disable'' to disable tracking")
		return
	end	
	
	if cmd_s == "disable" then
		RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] = false
		RR_Test("Raid Roll: Raid Roll Tracking disabled. Type ''/rr enable'' to enable tracking")
		return
	end	
	
	if cmd_s == "all" then
		if RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] == true then
			RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] =  false
			RR_Test("Raid Roll: Only 1-100 rolls accepted")
			RaidRoll_Allow_All:SetChecked(false)
		else
			RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] =  true
			RR_Test("Raid Roll: All rolls accepted")
			RaidRoll_Allow_All:SetChecked(true)
		end
		RaidRoll_CheckButton_Update()
		return
	end
	
	local cmd1, cmd2, cmd3 = strsplit(" ", cmd_s, 3)
	
	if cmd1 == "mark" and cmd2 ~= "!reset" then
		if cmd2 ~= nil and cmd2 ~= "" then
			local name = "Nobody was"
			if tonumber(cmd2) == nil then
				name = cmd2
				if RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][name] == true then
					RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][name] = false
				else
					RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][name] = true
				end
				RR_Test(name .. " " .. RAIDROLL_LOCALE["added_to_marking_list"])
			else
				if RollerName[rr_CurrentRollID][tonumber(cmd2)] ~= nil and RollerName[rr_CurrentRollID][tonumber(cmd2)] ~= "" then
					name = strlower(RollerName[rr_CurrentRollID][tonumber(cmd2)])
					
					if RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] = {} end
					
					RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][name] = true
					
					if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] = {} end
					if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] = {} end
					
					if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] == nil then 
						RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] = 1
					end
					
					if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] < RR_NumberOfIcons then
						RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] = RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] + 1
					else
						RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name] = 1
					end
					
					RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"][name] = RR_ListOfIcons[RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"][name]]
				end
			end
		end
		if RR_RollFrame:IsShown() then
			RR_Display(rr_CurrentRollID)
		end
		return
	end
	
	if cmd1 == "unmark" then
		if cmd2 ~= nil and cmd2 ~= "" and cmd2 ~= "!reset" then
			local name = cmd2
			if tonumber(cmd2) ~= nil then
				name = RollerName[rr_CurrentRollID][tonumber(cmd2)]
				if name ~= nil then name = strlower(name) end
			end
			if name ~= nil then
				RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][name] = false
			
				RR_Test(name .. " " .. RAIDROLL_LOCALE["removed_from_marking_list"])
			end
		end
		if RR_RollFrame:IsShown() then
			RR_Display(rr_CurrentRollID)
		end
		return
	end
	
	if cmd1 == "mark" and cmd2 == "!reset" then
		RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] = {}
		RR_Test(RAIDROLL_LOCALE["Marking_list_cleared"])
		if RR_RollFrame:IsShown() then
			RR_Display(rr_CurrentRollID)
		end
		return
	end
	
	if RR_RollFrame:IsShown() then
		RR_Display(rr_CurrentRollID)
	end	
	
	-- GetNumRaidMembers() == 0 then alone / in party
	
if RaidRoll_DB["debug"] == true then if cmd == "" then RR_Test("Standard Raid Roll Detected") end end

--Do a standard Raid roll
	if cmd == "" then 
		if IsInRaid() then
			if RaidRoll_DB["debug"] == true then  RR_Test("Raid Group detected. Doing a raid roll") end
			RR_DoARaidRoll()
		else
			if RaidRoll_DB["debug"] == true then  RR_Test("You are not in a raid group. Doing a party roll") end
			RR_DoAPartyRoll()
		end
	end
	
	
	

--Find the start and end location of the item link
	RR_Start_Loc = string.find(cmd, "item:");
	RR_End_Loc = select(2, string.find(cmd, "|h|r"))
	
--Cut the itemlink out of the string
	if RR_Start_Loc ~= nil and RR_End_Loc ~= nil then
		RR_ItemLink = strsub(cmd,RR_Start_Loc-12,RR_End_Loc)
	end
--For debugging, show the itemlink
	if RaidRoll_DB["debug"] == true then RR_Test(RR_ItemLink) end
	
--Cut up the command to see if it was a reroll or not
	RR_Reroll = strsub(cmd_s,1,3)
	RR_Reroll_Long = strsub(cmd_s,1,6)
	
--for debugging, show the results of the split up string
	if RaidRoll_DB["debug"] == true then RR_Test(RR_Reroll) end
	if RaidRoll_DB["debug"] == true then RR_Test(RR_Reroll_Long) end
	
--Do a  repeat Raid roll
	if RR_Reroll == "re " or RR_Reroll_Long == "reroll" or cmd1 == "re" then
		if RR_ItemLink ~= nil then 
			if IsInRaid() then
				if RaidRoll_DB["debug"] == true then  RR_Test("Raid Group detected. Doing a raid roll") end
				RR_DoARaidRoll(RR_ItemLink, "ReRoll")
			else
				if RaidRoll_DB["debug"] == true then  RR_Test("You are not in a raid group. Doing a party roll") end
				RR_DoAPartyRoll(RR_ItemLink, "ReRoll")
			end
		else
			if IsInRaid() then
				if RaidRoll_DB["debug"] == true then  RR_Test("Raid Group detected. Doing a raid roll") end
				RR_DoARaidRoll(nil, "ReRoll")
			else
				if RaidRoll_DB["debug"] == true then  RR_Test("You are not in a raid group. Doing a party roll") end
				RR_DoAPartyRoll(nil, "ReRoll")
			end
		end
	else
	--Do a  Raid roll and show the item being rolled for
		if RR_ItemLink ~= nil then 
			if IsInRaid() then
				if RaidRoll_DB["debug"] == true then  RR_Test("Raid Group detected. Doing a raid roll") end
				RR_DoARaidRoll(RR_ItemLink)
			else
				if RaidRoll_DB["debug"] == true then  RR_Test("You are not in a raid group. Doing a party roll") end
				RR_DoAPartyRoll(RR_ItemLink)
			end
		end
	end
end


function RR_Ignore(ID)
	local row = RollerName[rr_CurrentRollID]
	local name = row and row[tonumber(ID)]
	if not name or name == "" then return end
	local Name = string.lower(name)
	
	if RaidRoll_DB["debug"] == true then RR_Test("ID # "..ID) end
	
	if Name ~= nil and Name ~= "" then
		if RR_IgnoredList == nil then RR_IgnoredList = {} end
		if RR_IgnoredList[rr_CurrentRollID] == nil then RR_IgnoredList[rr_CurrentRollID] = {} end
		
		if RR_IgnoredList[rr_CurrentRollID][Name] == true then
			RR_IgnoredList[rr_CurrentRollID][Name] = false 
			RR_Test(">> " .. Name .. " NOT ignored for " .. rr_Item[rr_CurrentRollID])
		else
			RR_IgnoredList[rr_CurrentRollID][Name] = true
			RR_Test(">> " .. Name .. " ignored for " .. rr_Item[rr_CurrentRollID])
		end
	end
	
	RR_Display(rr_CurrentRollID)
end

local function StartGroupRoll(itemLink, rollType)
	if not IsInGroup() then return RR_Test(RAIDROLL_LOCALE["Group_Required"]) end
	local names = GroupRoster()
	if not names or #names == 0 then return end
	local reroll = rollType == "ReRoll" and RR_Name_Array and SameRoster(names)
	RR_Name_Array, RR_num = names, #names
	rr_AnnounceType1 = RR_GroupChannel()
	rr_AnnounceType2 = RR_GroupChannel(true)
	local title = reroll and "Re_Rolling" or "Raid_Rolling"
	local message = RAIDROLL_LOCALE[title]
	if itemLink then message = "<<" .. RAIDROLL_LOCALE[title .. "_for"] .. itemLink .. " >>" end
	if not reroll then message = message .. " " .. RAIDROLL_LOCALE["ID_Name"] end
	SendChatMessage(message, rr_AnnounceType2)
	if not reroll then
		local count = RR_num < 21 and 2 or 3
		for first = 1, RR_num, count do
			local line = {}
			for i = first, math.min(first + count - 1, RR_num) do
				line[#line + 1] = "#" .. i .. " - " .. names[i]
			end
			SendChatMessage(table.concat(line, "    "), rr_AnnounceType1)
		end
	end
	RR_Has_Rolled = false
	Raid_Roll_AutoUpdate_Time = GetTime() + 2
	Raid_Roll_AutoUpdate:SetScript("OnUpdate", function(self)
		if GetTime() >= Raid_Roll_AutoUpdate_Time then
			self:SetScript("OnUpdate", nil)
			RR_Roll()
		end
	end)
end

function RR_DoARaidRoll(itemLink, rollType)
	StartGroupRoll(itemLink, rollType)
end

function RR_DoAPartyRoll(itemLink, rollType)
	StartGroupRoll(itemLink, rollType)
end

function RR_Roll()
	if not IsInGroup() or not RR_Name_Array or not SameRoster(GroupRoster()) then
		RR_Has_Rolled = false
		return RR_Test(RAIDROLL_LOCALE["Roster_Changed"])
	end
	RR_Has_Rolled = true
	Raid_Roll_AutoUpdate_Time = GetTime() + 10
	RandomRoll(1, RR_num)
end

function RR_CloseWindow()
	RR_RollFrame:Hide()
	RR_NAME_FRAME:Hide()
end

function RR_PrevRoll()

	RR_ScrollOffset = 0

	if rr_CurrentRollID > 0 then
		rr_CurrentRollID = rr_CurrentRollID - 1
		RR_Display(rr_CurrentRollID)
	end
	
	if rr_CurrentRollID == 0 then 
		RR_Last:Disable()
		RR_Next:Enable()
	else
		RR_Last:Enable()
		RR_Next:Enable()
	end
	
	rr_RollSort(rr_CurrentRollID)
	RR_Display(rr_CurrentRollID)
end

function RR_NewRoll()

	RR_RollFrame:SetHeight(155)
	RR_ScrollOffset = 0
	
	StartRollTimer(RaidRoll_DBPC[UnitName("player")].Time_Offset)
	--RR_Test("Timestamp set to :" .. RR_Timestamp)	--Debugging, displays the timestamp
	
	RR_Doing_a_New_Roll = true

	if RollerName[rr_rollID][1] ~= "" or rr_Item[rr_rollID] ~= "ID #" .. rr_rollID then
		rr_rollID = rr_rollID + 1		
		
		rr_Item[rr_rollID] = "ID #" .. rr_rollID
		
		
		if rr_CurrentRollID + 1 == rr_rollID then
			rr_CurrentRollID = rr_rollID
			RR_Last:Enable()
		end
		
		rr_RollSort(rr_rollID, 0, "", true)
	end
	
	rr_RollSort(rr_CurrentRollID)
	RR_Display(rr_CurrentRollID)
end

function RR_NextRoll()

	RR_ScrollOffset = 0
	
	if rr_CurrentRollID < rr_rollID then
		rr_CurrentRollID = rr_CurrentRollID + 1
		RR_Display(rr_CurrentRollID)
	end
	
	if rr_CurrentRollID == rr_rollID then 
		RR_Next:Disable()
		RR_Last:Enable()
	else
		RR_Next:Enable()
		RR_Last:Enable()
	end	
	
	rr_RollSort(rr_CurrentRollID)
	RR_Display(rr_CurrentRollID)
end

function RaidRoll_CheckButton_Update()

	--RaidRoll_Allow_All:SetChecked(true)
	if RaidRoll_Catch_All:GetChecked()  then
		RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] =  true
		RaidRoll_Catch_All:SetChecked(true)
		RR_RollCheckBox_Unannounced_panel:SetChecked(true)
		--RR_Test("Raid Roll: Auto-Tracking Rolls Enabled")
	else
		RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] =  false
		RaidRoll_Catch_All:SetChecked(false)
		RR_RollCheckBox_Unannounced_panel:SetChecked(false)
		--RR_Test("Raid Roll: Auto-Tracking Rolls Disabled")
	end

	if RaidRoll_Allow_All:GetChecked()  then
		RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] =  true
		RaidRoll_Allow_All:SetChecked(true)
		RR_RollCheckBox_AllRolls_panel:SetChecked(true)
		--RR_Test("Raid Roll: All rolls accepted")
	else
		RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] =  false
		RaidRoll_Allow_All:SetChecked(false)
		RR_RollCheckBox_AllRolls_panel:SetChecked(false)
		--RR_Test("Raid Roll: Only 1-100 rolls accepted")
	end
	
	if RR_RollCheckBox_ExtraRolls:GetChecked()  then
		RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] =  true
		RR_RollCheckBox_ExtraRolls:SetChecked(true)
		RR_RollCheckBox_ExtraRolls_panel:SetChecked(true)
		--RR_Test("Raid Roll: All rolls accepted")
	else
		RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] =  false
		RR_RollCheckBox_ExtraRolls:SetChecked(false)
		RR_RollCheckBox_ExtraRolls_panel:SetChecked(false)
		--RR_Test("Raid Roll: Only 1-100 rolls accepted")
	end

	--[[
	if RR_RollCheckBox_ShowRanks:GetChecked()  then
		RaidRoll_DBPC[UnitName("player")]["RR_Show_Ranks"] =  true
		RR_RollCheckBox_ShowRanks:SetChecked(true)
		RR_RollCheckBox_ShowRanks_panel:SetChecked(true)
		for i=1,6 do
			_G["Raid_Roll_Rank_String"..i-1]:Show()
		end
		RR_RollFrame:SetWidth(265+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		_G["RR_Rolled"]:ClearAllPoints()
		_G["RR_Rolled"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT",170+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"],-30)
		
		_G["RR_Group0"]:ClearAllPoints()
		_G["RR_Group0"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT",220+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"],-30)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_Show_Ranks"] =  false
		RR_RollCheckBox_ShowRanks:SetChecked(false)
		RR_RollCheckBox_ShowRanks_panel:SetChecked(false)
		for i=1,6 do
			_G["Raid_Roll_Rank_String"..i-1]:Hide()
		end
		RR_RollFrame:SetWidth(215+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		_G["RR_Rolled"]:ClearAllPoints()
		_G["RR_Rolled"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT",120+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"],-30)
		
		_G["RR_Group0"]:ClearAllPoints()
		_G["RR_Group0"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT",170+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"],-30)
		
	end
	--]]
	
	if RR_RollCheckBox_RankPrio_panel:GetChecked()  then
		RaidRoll_DBPC[UnitName("player")]["RR_RankPriority"] =  true
		--RR_RollCheckBox_RankPrio:SetChecked(true)
		RR_RollCheckBox_RankPrio_panel:SetChecked(true)
		--RR_Test("Raid Roll: All rolls accepted")
	else
		RaidRoll_DBPC[UnitName("player")]["RR_RankPriority"] =  false
		--RR_RollCheckBox_RankPrio:SetChecked(false)
		RR_RollCheckBox_RankPrio_panel:SetChecked(false)
		--RR_Test("Raid Roll: Only 1-100 rolls accepted")
	end
	
	rr_RollSort(rr_CurrentRollID)
	
	if RR_HasDisplayedAlready ~= nil then
		RR_Display(rr_CurrentRollID)
	end
	
	for i = 1, 5 do
		_G["Raid_Roll_Rank_String" .. i]:SetWidth(65 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
	end
	
	RaidRoll_CheckButton_Update_Panel()
end

function Set_RaidRoll_ExtraWidth(width)
	RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"] = width
	RaidRoll_CheckButton_Update()
end

function RR_SetupVariables()

	Raid_Roll_AutoUpdate = CreateFrame("FRAME", "Raid_Roll_AutoUpdate")

	--[[
	if IsInGuild() then 
		if RaidRoll_DB["debug"] == true then RR_Test("--In Guild, Auto refreshing guild info--") end
		RR_AutoUpdate_GUILDROSTERTIME = GetTime() + 6
		UIParent:HookScript("OnUpdate",	function() 
											if GetTime() > RR_AutoUpdate_GUILDROSTERTIME then
												if IsInGuild() then GuildRoster() end
												if RaidRoll_DB["debug"] == true then RR_Test("--Auto refreshing guild info again--") end
												RR_AutoUpdate_GUILDROSTERTIME = GetTime() + 6
											end 
										end)
	end 
	--]]

	if RaidRoll_DB == nil then RaidRoll_DB = {} end
	if RaidRoll_DBPC == nil then RaidRoll_DBPC = {} end
	if RaidRoll_DBPC[UnitName("player")] == nil then RaidRoll_DBPC[UnitName("player")] = {} end
	if RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] = {} end
	if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIconID"] = {} end
	if RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_PlayerIcon"] = {} end
	
	local options = RaidRoll_DBPC[UnitName("player")]
	for _, key in ipairs({"RR_Accept_All_Rolls", "RR_Track_Unannounced_Rolls", "RR_Roll_Tracking_Enabled",
		"RR_AllowExtraRolls", "RR_Show_Ranks", "RR_RankPriority", "RR_ShowGroupNumber"}) do
		if options[key] == nil and _G[key] ~= nil then
			options[key] = _G[key] == true or _G[key] == 1
		end
	end
	if options.RR_ExtraWidth == nil then options.RR_ExtraWidth = tonumber(RR_ExtraWidth) or 0 end
	if options.RR_RollFrameHeight == nil then options.RR_RollFrameHeight = tonumber(RR_RollFrameHeight) end

	RR_SetupNameFrame()
	RR_ExtraFrame_Options()
	Setup_RR_Panel()

	if RaidRoll_LootTrackerLoaded == true then
		RR_SetupLootFrame()
		
		-- edit box 1
		if RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg1_EditBox"] == nil then
			RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg1_EditBox"] = "Roll [Item] Main Spec"
		end
		
		-- edit box 2
		if RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg2_EditBox"] == nil then
			RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg2_EditBox"] = "Roll [Item] Off Spec"
		end
		
		-- edit box 3
		if RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg3_EditBox"] == nil then
			RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg3_EditBox"] = "Roll [Item] Off Spec"
		end
		
		Raid_Roll_SetMsg1_EditBox:Insert(RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg1_EditBox"])
		Raid_Roll_SetMsg2_EditBox:Insert(RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg2_EditBox"])
		Raid_Roll_SetMsg3_EditBox:Insert(RaidRoll_DBPC[UnitName("player")]["Raid_Roll_SetMsg3_EditBox"])
		
		-- RR_ReceiveGuildMessages
		if RaidRoll_DBPC[UnitName("player")]["RR_ReceiveGuildMessages"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_ReceiveGuildMessages"] == false then
			RaidRoll_DBPC[UnitName("player")]["RR_ReceiveGuildMessages"] =  false
			RR_ReceiveGuildMessages:SetChecked(false)
		else
			RR_ReceiveGuildMessages:SetChecked(true)
		end
		
		-- RR_Enable3Messages
		if RaidRoll_DBPC[UnitName("player")]["RR_Enable3Messages"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_Enable3Messages"] == false then
			RaidRoll_DBPC[UnitName("player")]["RR_Enable3Messages"] =  false
			RR_Enable3Messages:SetChecked(false)
		else
			RR_Enable3Messages:SetChecked(true)
		end
		
		-- RR_Frame_WotLK_Dung_Only
		if RaidRoll_DBPC[UnitName("player")]["RR_Frame_WotLK_Dung_Only"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_Frame_WotLK_Dung_Only"] == false then
			RaidRoll_DBPC[UnitName("player")]["RR_Frame_WotLK_Dung_Only"] = false
			RR_Frame_WotLK_Dung_Only:SetChecked(false)
		else
			RR_Frame_WotLK_Dung_Only:SetChecked(true)
		end
		
		-- RR_AutoOpenLootWindow
		if RaidRoll_DBPC[UnitName("player")]["RR_AutoOpenLootWindow"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_AutoOpenLootWindow"] == true then
			RaidRoll_DBPC[UnitName("player")]["RR_AutoOpenLootWindow"] =  true
			RR_AutoOpenLootWindow:SetChecked(true)
		else
			RR_AutoOpenLootWindow:SetChecked(false)
		end
	end
	
	-- Show Class Colors
	if RaidRoll_DBPC[UnitName("player")]["Time_Offset"] == nil then
		RaidRoll_DBPC[UnitName("player")]["Time_Offset"] = 0
	end
	
	-- RR_RollCheckBox_Auto_Close
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Close"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Close"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Close"] =  false
		RR_RollCheckBox_Auto_Close:SetChecked(false)
	else
		RR_RollCheckBox_Auto_Close:SetChecked(true)
	end
	
	-- RR_RollCheckBox_No_countdown
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] =  false
		RR_RollCheckBox_No_countdown:SetChecked(false)
	else
		RR_RollCheckBox_No_countdown:SetChecked(true)
	end	
	
	-- RR_RollCheckBox_GuildAnnounce
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce"] =  false
		RR_RollCheckBox_GuildAnnounce:SetChecked(false)
	else
		RR_RollCheckBox_GuildAnnounce:SetChecked(true)
	end	
	
	-- RR_RollCheckBox_GuildAnnounce_Officer
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce_Officer"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce_Officer"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_GuildAnnounce_Officer"] =  false
		RR_RollCheckBox_GuildAnnounce_Officer:SetChecked(false)
	else
		RR_RollCheckBox_GuildAnnounce_Officer:SetChecked(true)
	end	
	
	-- RR_RollCheckBox_Auto_Announce
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Announce"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Announce"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Announce"] =  false
		RR_RollCheckBox_Auto_Announce:SetChecked(false)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Auto_Announce"] =  true
		RR_RollCheckBox_Auto_Announce:SetChecked(true)
	end

	-- Show Class Colors
	if RaidRoll_DBPC[UnitName("player")]["RR_ShowClassColors"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_ShowClassColors"] == true then
		RaidRoll_DBPC[UnitName("player")]["RR_ShowClassColors"] =  true
		RR_RollCheckBox_ShowClassColors_panel:SetChecked(true)
	else
		RR_RollCheckBox_ShowClassColors_panel:SetChecked(false)
	end
	
	-- Catch unannounced rolls
	if RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_Track_Unannounced_Rolls"] = false	--Set true if unannounced rolls are tracked
		RaidRoll_Catch_All:SetChecked(false)
		RR_RollCheckBox_Unannounced_panel:SetChecked(false)
	else
		RaidRoll_Catch_All:SetChecked(true)
		RR_RollCheckBox_Unannounced_panel:SetChecked(true)
	end
	
	-- Allow all rolls (e.g. 1-50)
	if RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_Accept_All_Rolls"] = false	--Set true if all rolls are counted (False = only 1-100 rolls are counted)
		RaidRoll_Allow_All:SetChecked(false)
		RR_RollCheckBox_AllRolls_panel:SetChecked(false)
	else
		RaidRoll_Allow_All:SetChecked(true)
		RR_RollCheckBox_AllRolls_panel:SetChecked(true)
	end

	-- Allow Extra Rolls
	if RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_AllowExtraRolls"] = false	--
		RR_RollCheckBox_ExtraRolls:SetChecked(false)
		RR_RollCheckBox_ExtraRolls_panel:SetChecked(false)
	else
		RR_RollCheckBox_ExtraRolls:SetChecked(true)
		RR_RollCheckBox_ExtraRolls_panel:SetChecked(true)
	end
	
	-- Show Rank beside names
	if RaidRoll_DBPC[UnitName("player")]["RR_Show_Ranks"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_Show_Ranks"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_Show_Ranks"] = false	--
		--RR_RollCheckBox_ShowRanks:SetChecked(false)
		RR_RollCheckBox_ShowRanks_panel:SetChecked(false)
	else
		--RR_RollCheckBox_ShowRanks:SetChecked(true)
		RR_RollCheckBox_ShowRanks_panel:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Multi_Rollers"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Multi_Rollers"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Multi_Rollers"] = false
		RR_RollCheckBox_Multi_Rollers:SetChecked(false)
	else
		RR_RollCheckBox_Multi_Rollers:SetChecked(true)
	end
	
	-- !bid
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_EPGPSays"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_EPGPSays"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_EPGPSays"] = false
		RR_RollCheckBox_Track_EPGPSays:SetChecked(false)
	else
		RR_RollCheckBox_Track_EPGPSays:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Num_Not_Req"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Num_Not_Req"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Num_Not_Req"] = false
		RR_RollCheckBox_Num_Not_Req:SetChecked(false)
	else
		RR_RollCheckBox_Num_Not_Req:SetChecked(true)
	end
	
	-- !epgp
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_Bids"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_Bids"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Track_Bids"] = false
		RR_RollCheckBox_Track_Bids:SetChecked(false)
	else
		RR_RollCheckBox_Track_Bids:SetChecked(true)
	end
	
	-- Give higher ranks higher priority
	if RaidRoll_DBPC[UnitName("player")]["RR_RankPriority"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RankPriority"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RankPriority"] = false	--
		--RR_RollCheckBox_RankPrio:SetChecked(false)
		RR_RollCheckBox_RankPrio_panel:SetChecked(false)
	else
		--RR_RollCheckBox_RankPrio:SetChecked(true)
		RR_RollCheckBox_RankPrio_panel:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_ShowGroupNumber"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_ShowGroupNumber"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_ShowGroupNumber"] = false
		RR_RollCheckBox_ShowGroupNumber_panel:SetChecked(false)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_ShowGroupNumber"] = true
		RR_RollCheckBox_ShowGroupNumber_panel:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Enabled"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Enabled"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Enabled"] = false
		RR_RollCheckBox_EPGPMode_panel:SetChecked(false)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Enabled"] = true
		RR_RollCheckBox_EPGPMode_panel:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Priority"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Priority"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Priority"] = false
		RR_RollCheckBox_EPGPThreshold_panel:SetChecked(false)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_EPGP_Priority"] = true
		RR_RollCheckBox_EPGPThreshold_panel:SetChecked(true)
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Enable_Alt_Mode"] == nil or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Enable_Alt_Mode"] == false then
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Enable_Alt_Mode"] = false
		RR_RollCheckBox_Enable_Alt_Mode:SetChecked(false)
	else
		RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_Enable_Alt_Mode"] = true
		RR_RollCheckBox_Enable_Alt_Mode:SetChecked(true)
	end

	RR_Next:Disable()
	RR_Last:Disable()
	
	-- This controls the showing of the window (true = show window, false = dont show window)
	if RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] == nil then
		RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] = true
	end
	
	if RaidRoll_DBPC[UnitName("player")]["RR_Roll_Tracking_Enabled"] == false then
		RR_Test("Raid Roll: Raid Roll Tracking disabled. Type ''/rr enable'' to enable tracking")
	end
	
	-- sets up the name frame
	--RR_SetupNameFrame()
	
	RR_RollFrame:SetHeight(155)
	RR_RollWindowSizeUpdated()
	RaidRoll_CheckButton_Update()
	RaidRoll_CheckButton_Update_Panel()
end

-- /run RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"]=300
-- /run RaidRoll_CheckButton_Update()

function RR_GetClassColor(Class)

	local ClassColor = ""
	local Red, Green, Blue

	Class = strupper(Class)

	if RAID_CLASS_COLORS[Class] ~= nil then
		Red = RAID_CLASS_COLORS[Class].r
		Green = RAID_CLASS_COLORS[Class].g
		Blue = RAID_CLASS_COLORS[Class].b
		
		ClassColor = "|c" .. string.format("%02x%02x%02x%02x", 255, Red * 255, Green * 255, Blue * 255)
	end

	return ClassColor
end
