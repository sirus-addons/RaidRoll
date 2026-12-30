RR_EPGPHasLoaded=true
 
local defaults = {DECAY_P = 0, EXTRAS_P = 0, MIN_EP = 2500, BASE_GP = 1}

function RR_ReallyGetEPGPGuildData()
	local text = IsInGuild() and GetGuildInfoText() or ""
	local block = text:match("%-EPGP%-(.-)%-EPGP%-")
	for key, default in pairs(defaults) do
		local value = block and tonumber(block:match("@" .. key .. ":%s*(%d+)"))
		RaidRoll_DB[key] = value or default
	end
end

local function ReadPoints(note)
	if not note then return end
	note = strtrim(note)
	if note == "" then return 0, 0 end
	local ep, gp = note:match("^(%d+),(%d+)$")
	return tonumber(ep), tonumber(gp)
end

function RR_ReallyGetEPGPCharacterData(character)
	local member = RR_GuildMember(character)
	if not member or not member.note or not CanViewOfficerNote() then return 0, false, 0, 0 end
	local ep, gp = ReadPoints(member.note)
	if not ep and RaidRoll_DBPC[UnitName("player")].RR_RollCheckBox_Enable_Alt_Mode then
		local main = RR_GuildMember(strtrim(member.note))
		if main then ep, gp = ReadPoints(main.note) end
	end
	if not ep or not gp then return 0, false, 0, 0 end
	gp = gp + (RaidRoll_DB.BASE_GP or 1)
	local priority = gp > 0 and ep / gp or 0
	return priority, ep >= (RaidRoll_DB.MIN_EP or 2500), ep, gp
end
