function RR_GetEPGPGuildData()

    -- Setting up default Values
	if RaidRoll_DB["EPGP"] == nil then RaidRoll_DB["EPGP"] = {} end
	if RaidRoll_DB["DECAY_P"] == nil then RaidRoll_DB["DECAY_P"]  = 0	end	-- The decay (in %)
	if RaidRoll_DB["EXTRAS_P"] == nil then RaidRoll_DB["EXTRAS_P"] = 0	end	-- Standby EPGP
	if RaidRoll_DB["MIN_EP"] == nil then RaidRoll_DB["MIN_EP"]   = 2500 end		-- Min ep req to be eligable for loot
	if RaidRoll_DB["BASE_GP"] == nil then RaidRoll_DB["BASE_GP"]  = 1	end	-- GP value you start with
	
	if RR_EPGPHasLoaded == true then
		RR_ReallyGetEPGPGuildData()
	end
end

function RR_GetEPGPCharacterData(playerName)
    local PR, AboveThreshold, EP, GP = 0, false, 0, 0
	if RR_EPGPHasLoaded == true then
		PR, AboveThreshold, EP, GP = RR_ReallyGetEPGPCharacterData(playerName)
	end
	return PR, AboveThreshold, EP, GP
end

function RR_EPGP_Setup()
	if not RR_EPGPHasLoaded then return end
	RR_GetEPGPGuildData()
	RegisterAddonMessagePrefix("EPGP")
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("CHAT_MSG_ADDON")
	frame:RegisterEvent("CHAT_MSG_OFFICER")
	frame:RegisterEvent("CHAT_MSG_GUILD")
	frame:RegisterEvent("CHAT_MSG_RAID")
	frame:RegisterEvent("CHAT_MSG_INSTANCE_CHAT")
	frame:SetScript("OnEvent", function(_, event, message, body)
		if not IsInGuild() then return end
		if event == "CHAT_MSG_ADDON" then
			if message ~= "EPGP" or body ~= "CHANGES_FLUSHED" then return end
		elseif not message or not strlower(message):find("epgp", 1, true) then
			return
		end
		RR_RequestGuildRoster()
	end)
end
