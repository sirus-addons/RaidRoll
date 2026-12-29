function RR_RollFrame_SortOutSize()
	RR_RollFrame:SetHeight(155)
	
	if RR_RollCheckBox_ShowRanks_panel ~= nil then
		if  RR_RollCheckBox_ShowRanks_panel:GetChecked() then
			RR_RollFrame:SetWidth(265 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		else
			RR_RollFrame:SetWidth(215 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		end
		
		if RR_RollCheckBox_ShowGroupNumber_panel:GetChecked() then
			--RR_RollFrame:SetWidth(215+RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		else
			RR_RollFrame:SetWidth(RR_RollFrame:GetWidth() - 30)
		end	
	end
end

-- Setup extra frame commands
function RR_ExtraFrame_Options()

	if RaidRoll_LootTrackerLoaded ~= true then
		-- FRAME NOT LOADED MESSAGE
	
		RR_LOOT_FRAME_msg = RR_LOOT_FRAME:CreateFontString("RR_LOOT_FRAME_msg", "ARTWORK", "GameFontNormal")
		--RR_LOOT_FRAME_msg:SetAllPoints()
		RR_LOOT_FRAME_msg:SetJustifyH("center")
		RR_LOOT_FRAME_msg:SetPoint("center", RR_LOOT_FRAME, "center", 0, 0)
	
		RR_LOOT_FRAME_msg:SetText("Loot Frame Not Loaded")
	end

	RR_RollFrame:SetScript("OnShow", function()
		RR_GuildRankUpdate()
		RR_GetEPGPGuildData()
									
		RR_RollFrame_SortOutSize()
									
	--RaidRoll_AnnounceWinnerButton
	--RR_Roll_5SecAndAnnounce
	end)

	if RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"] == nil then RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"] = 0 end

	Raid_Roll_Name = CreateFrame("FRAME", "Raid_Roll_Name", RR_RollFrame)
	Raid_Roll_Name:SetWidth(150)
	Raid_Roll_Name:SetHeight(20)
	Raid_Roll_Name:SetPoint("TOPLEFT", RR_RollFrame, 10, -5)
	
	Raid_Roll_Name_String = Raid_Roll_Name:CreateFontString("Raid_Roll_Name_String", "ARTWORK", "GameFontNormal")
	Raid_Roll_Name_String:SetAllPoints()
	Raid_Roll_Name_String:SetJustifyH("LEFT")
	
	Raid_Roll_Name_String:SetText("Musou's Raid Roller")

	--------------------------------------------------------------

	RR_BottomFrame = CreateFrame("Frame", "RR_Frame", RR_RollFrame)

    local backdrop = {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", -- path to the background texture
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", -- path to the border texture

        tile = false, -- true to repeat the background texture to fill the frame, false to scale it
        tileSize = 32, -- size (width or height) of the square repeating background tiles (in pixels)
        edgeSize = 20, -- thickness of edge segments and square size of edge corners (in pixels)
        insets = {
            -- distance from the edges of the frame to those of the background texture (in pixels)
            left = 4,
            right = 4,
            top = 4,
            bottom = 4
        }
    }

	RR_BottomFrame:SetBackdrop(backdrop)

	--RR_BottomFrame:SetFrameStrata("MEDIUM")
	RR_BottomFrame:SetWidth(180) -- Set these to whatever height/width is needed 
	RR_BottomFrame:SetHeight(100) -- for your Texture
	RR_BottomFrame:SetPoint("Top", RR_RollFrame, "Bottom", 0, 6)

	RR_BottomFrame:EnableMouse(true)
	RR_BottomFrame:SetScript("OnMouseDown", function()
	  _G["RR_RollFrame"]:StartMoving()
	end)
	RR_BottomFrame:SetScript("OnMouseUp", function()
	  _G["RR_RollFrame"]:StopMovingOrSizing()
	end)

	-- Hide the options frame
	RR_BottomFrame:Hide()
	_G["RaidRoll_Catch_All"]:Hide()
	_G["RaidRoll_Allow_All"]:Hide()

	-- Set the backdrops for the other frames
	RR_NAME_FRAME:SetBackdrop(backdrop)
	
	
	local RR_RollFrame_backdrop = {
	  bgFile = "Interface\\Addons\\RaidRoll\\Images\\Teldrassil",  -- path to the background texture
	  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",  -- path to the border texture
	  
	  tile = false,    -- true to repeat the background texture to fill the frame, false to scale it
	  tileSize = 32,  -- size (width or height) of the square repeating background tiles (in pixels)
	  edgeSize = 20,  -- thickness of edge segments and square size of edge corners (in pixels)
	  insets = {    -- distance from the edges of the frame to those of the background texture (in pixels)
	    left = 4,
	    right = 4,
	    top = 4,
	    bottom = 4
	  }
	}
	
	_G["RR_RollFrame"]:SetBackdrop(RR_RollFrame_backdrop)
--------------------------------------------------------------


--RR_RollFrame:Show()


	-- Change the height of the main screen
	RR_RollFrame:SetHeight(155)
	RR_RollFrame:SetWidth(215 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
	RR_RollFrame:SetFrameStrata("MEDIUM")

    -- Change the position of the rolled and group values
	_G["RR_Rolled"]:ClearAllPoints()
	_G["RR_Rolled"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT", 170 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"], -30)
		
	_G["RR_Group0"]:ClearAllPoints()
	_G["RR_Group0"]:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT", 200 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"], -30)

    -- Create 5 buttons to mark up names
	for i = 1, 5 do
		Raid_Roll_SetSymbol = CreateFrame("Button", "Raid_Roll_SetSymbol" .. i, RR_RollFrame, "UIPanelButtonTemplate")
		Raid_Roll_SetSymbol:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		Raid_Roll_SetSymbol:SetNormalTexture("")
		Raid_Roll_SetSymbol:SetPushedTexture("")
		Raid_Roll_SetSymbol.Left:Hide()
		Raid_Roll_SetSymbol.Right:Hide()
		Raid_Roll_SetSymbol.Middle:Hide()
		Raid_Roll_SetSymbol:SetWidth(80)
		Raid_Roll_SetSymbol:SetHeight(12)
		Raid_Roll_SetSymbol:SetPoint("TOPLEFT", _G["RR_RollFrame"], "TOPLEFT", 30, -42 - (12 * (i - 1)))
		Raid_Roll_SetSymbol:SetScript("OnClick", function(self, button)
            local ID = tonumber(string.sub(self:GetName(), string.len(self:GetName())))
            --ID = ID + RaidRoll_Slider:GetValue() - 1
            if RaidRoll_DB["debug"] == true then
                RR_Test(self:GetName())
                RR_Test(ID)
                RR_Test(button)
            end
									
            if button == "LeftButton" then
              	RR_Command("mark " .. tonumber(ID) + RaidRoll_Slider:GetValue() - 1)
            elseif button == "RightButton" then
                RR_Ignore(tonumber(ID) + RaidRoll_Slider:GetValue() - 1)
            end
        end)
		Raid_Roll_SetSymbol:SetScript("OnEnter", function(self) RR_MouseOverTooltip(self:GetName())	end)
		Raid_Roll_SetSymbol:SetScript("OnLeave", function() GameTooltip:Hide()	end)
	end

	-- Create 5 strings and a header for the guild ranks
	Raid_Roll_Rank = CreateFrame("FRAME", "Raid_Roll_Rank", RR_RollFrame)
	Raid_Roll_Rank:SetWidth(70)
	Raid_Roll_Rank:SetHeight(15)
	Raid_Roll_Rank:SetPoint("TOPLEFT", RR_RollFrame, 105, -30)

	Raid_Roll_Rank_String = Raid_Roll_Rank:CreateFontString("Raid_Roll_Rank_String" .. 0, "ARTWORK", "GameFontNormal")
	Raid_Roll_Rank_String:SetAllPoints()
	Raid_Roll_Rank_String:SetJustifyH("left")
	
	Raid_Roll_Rank_String:SetText("Rank")
	
	for i = 1, 5 do
		Raid_Roll_Rank_String_i = Raid_Roll_Rank:CreateFontString("Raid_Roll_Rank_String" .. i, "ARTWORK", "GameFontNormal")
		Raid_Roll_Rank_String_i:SetPoint("TOPLEFT", _G["Raid_Roll_Rank_String" .. i - 1], 0, -12)
		Raid_Roll_Rank_String_i:SetJustifyH("LEFT")
		Raid_Roll_Rank_String_i:SetWidth(65 + RaidRoll_DBPC[UnitName("player")]["RR_ExtraWidth"])
		Raid_Roll_Rank_String_i:SetHeight(11)
		Raid_Roll_Rank_String_i:SetText("Rank " .. i)
	end

	_G["RR_Close_Button"]:ClearAllPoints()
	_G["RR_Close_Button"]:SetWidth(30)
	_G["RR_Close_Button"]:SetHeight(30)
	_G["RR_Close_Button"]:SetPoint("TopRight", _G["RR_RollFrame"], "TopRight", 0, 0)

	_G["RR_Last"]:ClearAllPoints()
	_G["RR_Last"]:SetPoint("Bottom", _G["RR_RollFrame"], "Bottom", -37, 10)
	_G["RR_Last"]:SetWidth(34)
	_G["RR_Last"]:SetText("<<<")
	
	_G["RR_Clear"]:ClearAllPoints()
	_G["RR_Clear"]:SetPoint("Bottom", _G["RR_RollFrame"], "Bottom", 5, 10)
	_G["RR_Clear"]:SetWidth(50)
	_G["RR_Clear"]:SetText(RAIDROLL_LOCALE["New_ID"])	

	_G["RR_Next"]:ClearAllPoints()
	_G["RR_Next"]:SetPoint("Bottom", _G["RR_RollFrame"], "Bottom", 46, 10)
	_G["RR_Next"]:SetWidth(34)
	_G["RR_Next"]:SetText(">>>")
	
	_G["RaidRoll_Catch_All"]:ClearAllPoints()
	_G["RaidRoll_Catch_All"]:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 75)
	_G["RaidRoll_Catch_All" .. "Text"]:SetText(RAIDROLL_LOCALE["Catch_Unannounced_Rolls"])

	_G["RaidRoll_Allow_All"]:ClearAllPoints()
	_G["RaidRoll_Allow_All"]:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 60)
	_G["RaidRoll_Allow_All" .. "Text"]:SetText(RAIDROLL_LOCALE["Allow_all_rolls"])

	-- roll button
	RR_Roll_RollButton = CreateFrame("Button", "RR_Roll_RollButton", RR_RollFrame, "UIPanelButtonTemplate")
	RR_Roll_RollButton:SetWidth(20)
	RR_Roll_RollButton:SetHeight(20)
	RR_Roll_RollButton:SetPoint("BottomRight", RR_RollFrame, "Bottom", -60, 10)
	RR_Roll_RollButton:SetText("R")
	RR_Roll_RollButton:SetScript("OnClick", function() RandomRoll(1, 100) end)
	RR_Roll_RollButton:SetScript("OnEnter", function(self) RR_MouseOverTooltip(self:GetName())	end)
	RR_Roll_RollButton:SetScript("OnLeave", function() GameTooltip:Hide()	end)
	
	-- options menu button
	RR_Roll_Options = CreateFrame("Button", "RaidRoll_OptionButton", RR_RollFrame, "UIPanelButtonTemplate")
	RR_Roll_Options:SetWidth(18)
	RR_Roll_Options:SetHeight(18)
	RR_Roll_Options:SetPoint("Bottom", RR_RollFrame, "Bottom", 74, 11)
	RR_Roll_Options:SetText("v")
	RR_Roll_Options:SetScript("OnClick", RR_Roll_Options_Toggle)
	
	-- RaidRoll_AnnounceWinnerButton
	RaidRoll_AnnounceWinnerButton = CreateFrame("Button", "RaidRoll_AnnounceWinnerButton", RR_RollFrame, "UIPanelButtonTemplate")
	RaidRoll_AnnounceWinnerButton:SetWidth(20)
	RaidRoll_AnnounceWinnerButton:SetHeight(20)
	RaidRoll_AnnounceWinnerButton:SetPoint("BottomRight", RR_RollFrame, "Bottom", -60, 30)
	RaidRoll_AnnounceWinnerButton:SetText("A")
	RaidRoll_AnnounceWinnerButton:SetScript("OnClick",	function()
		local Winner, Roll, EPGP = RR_FindWinner(rr_CurrentRollID)
        local Winner_Message
															
        if Winner ~= "" then
            if GetLocale() ~= "zhTW" and GetLocale() ~= "ruRU" and GetLocale() ~= "zhCN" then
                Winner = string.upper(string.sub(Winner, 1, 1)) .. string.lower(string.sub(Winner, 2))
            end

            if RR_EPGPHasLoaded and RaidRoll_DBPC[UnitName("player")].RR_EPGP_Enabled then
                if rr_Item[rr_CurrentRollID] == "ID #" .. rr_CurrentRollID then
                    Winner_Message = string.format(RAIDROLL_LOCALE["won_PR_value"], Winner, EPGP)
                else
                    Winner_Message = string.format(RAIDROLL_LOCALE["won_item_PR_value"], Winner, rr_Item[rr_CurrentRollID], EPGP)
                end
            else
                if rr_Item[rr_CurrentRollID] == "ID #" .. rr_CurrentRollID then
                    Winner_Message = string.format(RAIDROLL_LOCALE["won_with"], Winner, Roll)
                else
                    Winner_Message = string.format(RAIDROLL_LOCALE["won_item_with"], Winner, rr_Item[rr_CurrentRollID], Roll)
                end
            end
        else
            Winner_Message = string.format(RAIDROLL_LOCALE["No_winner_for"], rr_Item[rr_CurrentRollID])
        end

		if not IsInGroup() then return RR_Test(Winner_Message) end
		SendChatMessage(Winner_Message, RR_GroupChannel())
															
        if IsInGuild() and RR_RollCheckBox_GuildAnnounce:GetChecked() then
            if RR_RollCheckBox_GuildAnnounce_Officer:GetChecked() then
                SendChatMessage(Winner_Message, "OFFICER")
            else
                SendChatMessage(Winner_Message, "GUILD")
            end
        end
    end)
	RaidRoll_AnnounceWinnerButton:SetScript("OnEnter", function(self) RR_MouseOverTooltip(self:GetName())	end)
	RaidRoll_AnnounceWinnerButton:SetScript("OnLeave", function() GameTooltip:Hide()	end)
	RaidRoll_AnnounceWinnerButton:Hide()
 
    -- finish rolling
	RR_Roll_5SecAndAnnounce = CreateFrame("Button", "RR_Roll_5SecAndAnnounce", RR_RollFrame, "UIPanelButtonTemplate")
	RR_Roll_5SecAndAnnounce:SetWidth(168)
	RR_Roll_5SecAndAnnounce:SetHeight(20)
	RR_Roll_5SecAndAnnounce:SetPoint("BottomRight", RR_RollFrame, "Bottom", 85, 30)
	RR_Roll_5SecAndAnnounce:SetText(RAIDROLL_LOCALE["Awaiting Rolls"])
	RR_Roll_5SecAndAnnounce:SetScript("OnClick", function()
        if RR_Timestamp ~= nil then
            if tonumber(RR_Timestamp) ~= nil then
                if rr_CurrentRollID == rr_rollID then
                    if ((60 - (time() - RR_Timestamp)) <= 11 or RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] == true) and (60 - (time() - RR_Timestamp)) > 0 then
						if RaidRoll_DB["debug"] == true then RR_Test("Finishing Early") end
						RR_HasAnnounced_10_Sec = true
						RR_HasAnnounced_5_Sec = true

						-- What channel to announce it in?
						rr_AnnounceType = RR_GroupChannel()
																		
						if IsInGroup() and RaidRoll_DBPC[UnitName("player")]["RR_RollCheckBox_No_countdown"] == false then
							SendChatMessage(RAIDROLL_LOCALE["Finishing_Rolling_Early"], rr_AnnounceType)
						end
																		
						RR_RollCountdown = true
						RR_AnnounceCountdowns = true
																		
						RR_Timestamp = time() - 60
					else
						if RaidRoll_DB["debug"] == true then RR_Test("Normal operation") end
						RR_FinishRolling()
					end
				else
					if RaidRoll_DB["debug"] == true then RR_Test("Loot from a previous window") end
					RR_FinishRolling()
				end
			else
				RR_FinishRolling()
			end
		else
			RR_FinishRolling()
		end
	end)

	RR_RollCheckBox_ExtraRolls = CreateFrame("CheckButton", "RaidRollCheckBox_ExtraRolls", RR_BottomFrame, "UICheckButtonTemplate")
	RR_RollCheckBox_ExtraRolls:SetWidth(20)
	RR_RollCheckBox_ExtraRolls:SetHeight(20)
	RR_RollCheckBox_ExtraRolls:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 45)
	_G["RaidRollCheckBox_ExtraRolls" .. "Text"]:SetText(RAIDROLL_LOCALE["Allow_Extra_Rolls"])
	RR_RollCheckBox_ExtraRolls:SetScript("OnClick", RaidRoll_CheckButton_Update)

    --[[
        RR_RollCheckBox_ShowRanks = CreateFrame("CheckButton", "RaidRollCheckBox_ShowRanks", RR_BottomFrame, "UICheckButtonTemplate")
        RR_RollCheckBox_ShowRanks:SetWidth(20)
        RR_RollCheckBox_ShowRanks:SetHeight(20)
        RR_RollCheckBox_ShowRanks:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 25)
        _G["RaidRollCheckBox_ShowRanks".."Text"]:SetText(RAIDROLL_LOCALE["Show_Rank_Beside_Name"])
        RR_RollCheckBox_ShowRanks:SetScript("OnClick",RaidRoll_CheckButton_Update)
    --]]

    --[[
        RR_RollCheckBox_RankPrio = CreateFrame("CheckButton", "RaidRollCheckBox_RankPrio", RR_BottomFrame, "UICheckButtonTemplate")
        RR_RollCheckBox_RankPrio:SetWidth(20)
        RR_RollCheckBox_RankPrio:SetHeight(20)
        RR_RollCheckBox_RankPrio:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 10)
        _G["RaidRollCheckBox_RankPrio".."Text"]:SetText(RAIDROLL_LOCALE["Give_Higher_Ranks_Priority"])
        RR_RollCheckBox_RankPrio:SetScript("OnClick",RaidRoll_CheckButton_Update)
    --]]
	
	RR_Roll_ExtraOptions = CreateFrame("Button", "RaidRoll_ExtraOptionButton", RR_BottomFrame, "UIPanelButtonTemplate")
	RR_Roll_ExtraOptions:SetWidth(80)
	RR_Roll_ExtraOptions:SetHeight(15)
	RR_Roll_ExtraOptions:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 50, 10)
	RR_Roll_ExtraOptions:SetText(RAIDROLL_LOCALE["Options"])
	RR_Roll_ExtraOptions:SetScript("OnClick", RR_OpenOptionsPanel)

	Raid_Roll_ClearSymbols = CreateFrame("Button", "Raid_Roll_ClearSymbols", RR_BottomFrame, "UIPanelButtonTemplate")
	Raid_Roll_ClearSymbols:SetWidth(80)
	Raid_Roll_ClearSymbols:SetHeight(15)
	Raid_Roll_ClearSymbols:SetText(RAIDROLL_LOCALE["Clear_Marks"])
	Raid_Roll_ClearSymbols:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 10, 30)
    Raid_Roll_ClearSymbols:SetScript("OnClick", function()
        StaticPopup_Show("Clear_Marks")
    end)

	StaticPopupDialogs["Clear_Marks"] = {
		text = RAIDROLL_LOCALE["Clear_all_marks"],
		button1 = RAIDROLL_LOCALE["Yes"],
		button2 = RAIDROLL_LOCALE["No"],
        OnAccept = function()
            RaidRoll_DBPC[UnitName("player")]["RR_NameMark"] = {}
            RR_Display(rr_CurrentRollID)
            RR_Test(RAIDROLL_LOCALE["All_marks_cleared"])
        end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	
	Raid_Roll_ClearRolls = CreateFrame("Button", "Raid_Roll_ClearRolls", RR_BottomFrame, "UIPanelButtonTemplate")
	Raid_Roll_ClearRolls:SetWidth(80)
	Raid_Roll_ClearRolls:SetHeight(15)
	Raid_Roll_ClearRolls:SetText(RAIDROLL_LOCALE["Clear_Rolls"])
	Raid_Roll_ClearRolls:SetPoint("BottomLeft", RR_BottomFrame, "BottomLeft", 90, 30)
    Raid_Roll_ClearRolls:SetScript("OnClick", function()
        StaticPopup_Show("Clear_Rolls")
    end)

	StaticPopupDialogs["Clear_Rolls"] = {
		text = RAIDROLL_LOCALE["Clear_all_saved_roll_memory"],
		button1 = RAIDROLL_LOCALE["Yes"],
		button2 = RAIDROLL_LOCALE["No"],
		OnAccept = function()
						rr_rollID = 0
						rr_CurrentRollID = 0
						RR_DisplayID = 0
						RollerName = {}
						MaxPlayers = {}
						rr_Item = {}
						RR_IgnoredList = {}
						rr_Roll = {}
						rr_PlayersRolled = {}
						rr_playername = {}
						RollerRoll = {}
						RollerFirst = {}
						RollerRank = {}
						RollerRankIndex = {}
						HasRolled = {}
						Roll_Number = {}
						RaidRoll_LegitRoll = {}
						RollerColor = {}
						RR_EPGPAboveThreshold = {}
						RR_EPGP_PRValue = {}
						RR_RollData = {}
						RR_Timestamp = time()
						
						RollerName[rr_rollID] = {}
						RollerRoll[rr_rollID] = {}
						RollerFirst[rr_rollID] = {}
						
						RollerName[rr_rollID][1] = ""
						rr_Item[rr_rollID] = "ID #" .. rr_rollID
						
						RR_Next:Disable()
						RR_Last:Disable()
						
						RR_NewRoll()
						
						for i = 1, 5 do
							_G["RR_Roller" .. i]:SetText("")
							_G["RR_Rolled" .. i]:SetText("")
							_G["Raid_Roll_Rank_String" .. i]:SetText("")
							_G["RR_Group" .. i]:SetText("")
						end
						
						RR_Display(rr_CurrentRollID)
						RR_Test(RAIDROLL_LOCALE["All_saved_rolls_cleared"])
					end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	
    -- RESET the position of the frame to the center of the screen
	--_G["RR_RollFrame"]:ClearAllPoints()
	--_G["RR_RollFrame"]:SetPoint("CENTER", UIParent, "CENTER", 0, 0)

    ----------------------------------------------------

    RaidRoll_Slider = CreateFrame("Slider", "RaidRoll_Slider_ID", RR_RollFrame, "OptionsSliderTemplate")
    RaidRoll_Slider:SetWidth(10)
    RaidRoll_Slider:SetHeight(RR_RollFrame:GetHeight() - 75)
    RaidRoll_Slider:SetPoint('TOPRIGHT', -5, -25)
    RaidRoll_Slider:SetOrientation('VERTICAL')

    _G[RaidRoll_Slider:GetName() .. 'Low']:SetText('')
    _G[RaidRoll_Slider:GetName() .. 'High']:SetText('')
    _G[RaidRoll_Slider:GetName() .. 'Text']:SetText('')

    RaidRoll_MaxNumber_Slider = 1

    RaidRoll_Slider:SetMinMaxValues(1, RaidRoll_MaxNumber_Slider)
    RaidRoll_Slider:SetValueStep(1)
    RaidRoll_Slider:SetValue(1)

 --RaidRoll_Slider:Show()
 
    RaidRoll_Slider:SetScript("OnValueChanged", function()
        RaidRoll_Window_Scroll(0)
    end)
 
 ----------------------------------------------------
 
 -- This allows scrolling and passes arg1 (the direction of the scrolling [1 or -1] )
    RR_RollFrame:EnableMouseWheel(1)
        RR_RollFrame:SetScript("OnMouseWheel", function(self, delta)
        RaidRoll_Window_Scroll(delta)
    end)

    -- Resize script, not used anymore
    --[[
	RR_Roll_Resize_Left = CreateFrame("Button", "RR_Roll_Resize_Left", RR_RollFrame)
	RR_Roll_Resize_Left:SetWidth(18)
	RR_Roll_Resize_Left:SetHeight(18)
	RR_Roll_Resize_Left:SetPoint("Bottomleft", RR_RollFrame, "Bottomleft", 0, 0)
	RR_Roll_Resize_Left:SetText("")
	RR_Roll_Resize_Left:SetScript("OnMouseDown",function()
											RR_RollFrame:SetMinResize(RR_RollFrame:GetWidth(),135)
											RR_RollFrame:SetMaxResize(RR_RollFrame:GetWidth(),1000)
											RR_RollFrame:StartSizing("BottomLeft")
											end)
	RR_Roll_Resize_Left:SetScript("OnMouseUp",function()
											RR_RollFrame:StopMovingOrSizing()
											end)
											
	RR_RollFrame:SetScript("OnSizeChanged",function()
											RaidRoll_Slider:SetHeight(RR_RollFrame:GetHeight() - 80 )
											RR_RollFrameHeight = RR_RollFrame:GetHeight()
											RR_RollWindowSizeUpdated()
											end)
											
	RR_Roll_Resize_Left:SetBackdrop({bgFile = "Interface\\Addons\\Recount\\textures\\ResizeGripLeft"})
    --]]
	
	-- Debugging, auto-show the frame
	if RaidRoll_DB["debug"] == true then RR_RollFrame:Show() end
	
	RR_RollFrame:SetResizable(true)

	RR_RollFrame:SetMinResize(RR_RollFrame:GetWidth(), 135)
	RR_RollFrame:SetMaxResize(RR_RollFrame:GetWidth(), 1000)
	
	--RR_RollFrame:SetScale(1)
end

-- sets up the name frame
function RR_SetupNameFrame()

    RR_NAME_FRAME = CreateFrame("Frame", nil, RR_RollFrame)

    local backdrop = {
        --bgFile="Interface\DialogFrame\UI-DialogBox-Background",  -- path to the background texture
        --edgeFile="Interface\DialogFrame\UI-DialogBox-Border",  -- path to the border texture

        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", -- path to the background texture
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", -- path to the border texture


        tile = true, -- true to repeat the background texture to fill the frame, false to scale it
        tileSize = 32, -- size (width or height) of the square repeating background tiles (in pixels)
        edgeSize = 20, -- thickness of edge segments and square size of edge corners (in pixels)
        insets = {
            -- distance from the edges of the frame to those of the background texture (in pixels)
            left = 2,
            right = 2,
            top = 2,
            bottom = 2
        }
    }

    RR_NAME_FRAME:SetBackdrop(backdrop)

    RR_Itemname:SetParent(RR_NAME_FRAME)
    RR_NAME_FRAME:SetFrameStrata("MEDIUM")
    --RR_NAME_FRAME:SetWidth(128) -- Set these to whatever height/width is needed 
    --RR_NAME_FRAME:SetWidth(128) -- Set these to whatever height/width is needed 
    RR_NAME_FRAME:SetHeight(30) -- for your Texture

    RR_NAME_FRAME:SetWidth(_G["RR_Itemname"]:GetWidth() + 20)

    RR_NAME_FRAME:SetPoint("BOTTOM", "RR_RollFrame", "TOP", 0, -6)

    --RR_NAME_FRAME:Hide()

    RR_NAME_FRAME:SetMovable(true)
    RR_NAME_FRAME:EnableMouse(true)
    RR_NAME_FRAME:SetScript("OnMouseDown", function()
        RR_RollFrame:StartMoving()
    end)
    RR_NAME_FRAME:SetScript("OnMouseUp", function()
        RR_RollFrame:StopMovingOrSizing()
    end)

	RR_UpdateNAME_FRAME = CreateFrame("Frame", nil, RR_RollFrame)

    RR_NAME_FRAME:SetScript("OnEnter", function(self)
        RR_MouseOverName = self:GetName()
        RR_UpdateNAME_FRAME:SetScript("OnUpdate", function()
            RR_MouseOver_NameFrame()
        end)
    end)

    RR_NAME_FRAME:SetScript("OnLeave", function()
        GameTooltip:Hide()
        RR_UpdateNAME_FRAME:SetScript("OnUpdate", function()
        -- Dont do anything
        end)
    end)
	
    RR_Itemname:SetPoint("TOPLEFT", RR_NAME_FRAME, "TOPLEFT", 11, -8)
end

function RR_MouseOver_NameFrame()

	if RaidRoll_DB["debug"] == true then RR_Test("Moused over " .. rr_Item[rr_CurrentRollID]) end

	GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("bottom", RR_NAME_FRAME, "top", 0, 0)
	GameTooltip:ClearLines()
	
	if string.find(rr_Item[rr_CurrentRollID], "ID ") == nil then
		GameTooltip:SetHyperlink(rr_Item[rr_CurrentRollID])
	end
end 

function RR_OpenOptionsPanel()
    InterfaceOptionsFrame_OpenToCategory(RaidRoll_Panel.panel)
end

function RR_RollWindowSizeUpdated()
    local height = RR_RollFrame:GetHeight()
    local extraheight = height - 135
    if RaidRoll_DB["debug"] == true then RR_Test("extraheight = " .. extraheight) end
end 

function RR_FinishRolling(dontannounce, settime)
	if RaidRoll_DB["debug"] == true then RR_Test("---- RR_FinishRolling ----" ) end

	if dontannounce == true then
		if settime ~= nil then
			if RR_Timestamp > (time() - (59 - settime)) then
				if settime == 10 then RR_HasAnnounced_10_Sec = true end
				if settime == 5  then RR_HasAnnounced_5_Sec = true end
				
				RR_Timestamp = time() - (59 - settime)
			end
		end
	end
	
	if (rr_CurrentRollID == rr_rollID) and (time() < RR_Timestamp + 48 and (RollerName[rr_rollID][1]  ~= "" or rr_Item[rr_rollID] ~= "ID #" .. rr_rollID)) then 
		if RaidRoll_DB["debug"] == true then RR_Test("---- Setting Timestamp ----" ) end
		if dontannounce ~= true then
			if RaidRoll_DB["debug"] == true then RR_Test("---- Announcing ----" ) end
			RR_Timestamp = time() - 49
			RR_RollCountdown = true
			RR_HasAnnounced_10_Sec = false
			RR_HasAnnounced_5_Sec = false
			RR_AnnounceCountdowns = true
		else
			if RaidRoll_DB["debug"] == true then RR_Test("---- NOT Announcing ----" ) end
		end
	end
	
	
    -- Award xxxx button
	if dontannounce ~= true then
		
		local Winner = RR_FindWinner(rr_CurrentRollID)
		
		if RaidRoll_DB["debug2"] == true then 
			RR_Test(">>>><<>><><><><")
			RR_Test(Winner)
			RR_Test(rr_Item[rr_CurrentRollID])
			RR_Test(rr_CurrentRollID)
			RR_Test(rr_rollID)
			RR_Test(RR_Timestamp + 60)
			RR_Test(time())
			RR_Test("XX>><<>><><><><")
		end
		
		if Winner  ~= "" and rr_Item[rr_CurrentRollID] ~= "ID #" .. rr_CurrentRollID and (time() >= RR_Timestamp + 60 or rr_CurrentRollID ~= rr_rollID) then
			if RaidRoll_DB["debug2"] == true then RR_Test("---- Awarding Loot ----" ) end
		-- Get the number of items on the body
			local key = RR_ItemKey(rr_Item[rr_CurrentRollID])
			local found
			for i = 1, GetNumLootItems() do
				if GetLootSlotType(i) == LOOT_SLOT_ITEM and key and RR_ItemKey(GetLootSlotLink(i)) == key then
					found = true
					if RR_GiveLoot(Winner, i, rr_CurrentRollID) then return end
				end
			end
			if found then
				RR_Test(RAIDROLL_LOCALE["Loot_Changed"])
			else
				RR_Test(rr_Item[rr_CurrentRollID] .. " " .. RAIDROLL_LOCALE["item_not_found"])
			end
		end
	end
end 

local assignedSlots = {}

local function CandidateForSlot(player, slot)
	for i = 1, MAX_RAID_MEMBERS do
		local candidate = GetMasterLootCandidate(slot, i)
		if candidate and strlower(Ambiguate(candidate, "none")) == strlower(player) then return i end
	end
end

local function ValidateAssignment(request)
	if not request or request.sent or not RR_IsMasterLooter() or request.epoch ~= RR_LootEpoch then return end
	if request.rollID then
		if rr_CurrentRollID ~= request.rollID or RR_ItemKey(rr_Item[request.rollID]) ~= request.key
			or RR_FindWinner(request.rollID) ~= request.name then return end
	end
	local slot = request.slot
	local assigned = assignedSlots[slot]
	if assigned and assigned.epoch == RR_LootEpoch and assigned.untilTime > GetTime() then return end
	if slot < 1 or slot > GetNumLootItems() or GetLootSlotType(slot) ~= LOOT_SLOT_ITEM then return end
	if RR_ItemKey(GetLootSlotLink(slot)) ~= request.key or RR_LootSource(slot) ~= request.source then return end
	local _, _, quantity, _, locked = GetLootSlotInfo(slot)
	if locked or not quantity or quantity ~= request.quantity then return end
	return CandidateForSlot(request.name, slot)
end

function RR_GiveLoot(player, slot, rollID)
	local link = GetLootSlotLink(slot)
	local key = RR_ItemKey(link)
	if not key or not player or not RR_IsMasterLooter() then return end
	local request = {
		name = Ambiguate(player, "none"), slot = slot, key = key, epoch = RR_LootEpoch, rollID = rollID,
		quantity = select(3, GetLootSlotInfo(slot)), source = RR_LootSource(slot)
	}
	if not ValidateAssignment(request) then return end
	StaticPopupDialogs["RaidRollGiveLoot"] = {
		text = RAIDROLL_LOCALE["Are_You_Sure"],
		button1 = RAIDROLL_LOCALE["Give_to"] .. " " .. player,
		button2 = RAIDROLL_LOCALE["Cancel"],
		OnAccept = function(_, data) RR_ReallyGiveLoot(data) end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	return StaticPopup_Show("RaidRollGiveLoot", link, player, request)
end

function RR_ReallyGiveLoot(request)
	local id = ValidateAssignment(request)
	if not id then return RR_Test(RAIDROLL_LOCALE["Loot_Changed"]) end
	request.sent = true
	assignedSlots[request.slot] = {epoch = RR_LootEpoch, untilTime = GetTime() + 10}
	GiveMasterLoot(request.slot, id)
	if RaidRoll_DBPC[UnitName("player")].RR_RollCheckBox_Auto_Close then RR_CloseWindow() end
end

function RR_DoYouWantToMarkThem(player)

    player = string.lower(player)

	StaticPopupDialogs["WannaMarkThem"] = {
		text = string.format(RAIDROLL_LOCALE["Mark_Them"], player),
		button1 = RAIDROLL_LOCALE["Mark"] .. " " .. player,
		button2 = RAIDROLL_LOCALE["Cancel"],
		button3 = RAIDROLL_LOCALE["Not_Sure"],
		button4 = RAIDROLL_LOCALE["Possibly"],
		OnAccept = function()
		    RaidRoll_DBPC[UnitName("player")]["RR_NameMark"][player] = true
			if RR_RollFrame:IsShown() then
				RR_Display(rr_CurrentRollID)
			end	
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	
	StaticPopup_Show("WannaMarkThem")
end
