-- ab_loop_toggle.lua
--
-- This script adds a toggle function for A/B loops in mpv
-- It preserves the default behavior but allows toggling the loop on/off

local mp = require 'mp'
local msg = require 'mp.msg'
local options = require 'mp.options'

-- Save the previous loop points
local savedA = nil
local savedB = nil
local wasLooping = false
local loopPointBSetWhilePaused = false

-- Function to check if A/B loop is active
local function isAbLoopActive()
	local abLoopA = mp.get_property_number("ab-loop-a")
	local abLoopB = mp.get_property_number("ab-loop-b")
	
	return abLoopA ~= nil and abLoopA ~= -1 and abLoopB ~= nil and abLoopB ~= -1
end

-- Function to save current loop points
local function saveLoopPoints()
	savedA = mp.get_property_number("ab-loop-a")
	savedB = mp.get_property_number("ab-loop-b")
	wasLooping = isAbLoopActive()
end

-- Function to restore saved loop points
local function restoreLoopPoints()
	if savedA ~= nil and savedB ~= nil then
		mp.set_property_number("ab-loop-a", savedA)
		mp.set_property_number("ab-loop-b", savedB)
		
		if wasLooping then
			-- Only jump to A point if we're not paused
			local isPaused = mp.get_property_bool("pause")
			if not isPaused then
				mp.commandv("seek", savedA, "absolute")
			end
			
			-- Show OSD message with restored points
			mp.osd_message("A: " .. mp.format_time(savedA) .. " B: " .. mp.format_time(savedB))
		end
	end
end

-- Function to clear loop points
local function clearLoopPoints()
	mp.set_property_number("ab-loop-a", -1)
	mp.set_property_number("ab-loop-b", -1)
end

-- Function to toggle A/B loop
local function toggleAbLoop()
	if isAbLoopActive() then
		-- Save current loop points before clearing
		saveLoopPoints()
		clearLoopPoints()
		mp.osd_message("AB-Loop cleared")
	else
		-- Restore previous loop points
		restoreLoopPoints()
	end
end

-- Override the default ab-loop command to handle our own OSD messages
mp.register_script_message("osd-msg-ab-loop", function()
	-- Get current state before changing
	local oldA = mp.get_property_number("ab-loop-a")
	local oldB = mp.get_property_number("ab-loop-b")
	
	-- Call the original function to set loop point without OSD
	mp.commandv("no-osd", "ab-loop")
	
	-- Get new state after changing
	local newA = mp.get_property_number("ab-loop-a")
	local newB = mp.get_property_number("ab-loop-b")
	
	-- Check what changed and display appropriate message
	if oldA ~= -1 and newA == -1 and oldB ~= -1 and newB == -1 then
		-- Loop was cleared
		mp.osd_message("AB-Loop cleared")
	elseif oldA == -1 and newA ~= -1 and newB == -1 then
		-- A point was set
		mp.osd_message("A: " .. mp.format_time(newA))
	elseif newA ~= -1 and oldB == -1 and newB ~= -1 then
		-- B point was set
		mp.osd_message("A: " .. mp.format_time(newA) .. " B: " .. mp.format_time(newB))
	end
	
	-- Remember if we're paused when setting the first point
	local isPaused = mp.get_property_bool("pause")
	
	-- If we set point A and B is not set yet
	if newB == -1 and isPaused then
		-- We're setting point A while paused and B is not yet set
		loopPointBSetWhilePaused = true
	else
		loopPointBSetWhilePaused = false
	end
end)

-- Wrap the default A point function to track state
mp.add_forced_key_binding('l', 'ab_loop_setA_wrapped', function()
	-- Call our script message instead of direct ab-loop command
	mp.commandv('script-message', 'osd-msg-ab-loop')
end)

-- Register the toggle function to key 'o'
mp.add_key_binding('o', 'ab_loop_toggle', toggleAbLoop)

-- Listen for pause state changes
mp.observe_property("pause", "bool", function(name, value)
	if loopPointBSetWhilePaused and value == false then
		-- We just unpaused after setting both A and B while paused
		local abLoopA = mp.get_property_number("ab-loop-a")
		local abLoopB = mp.get_property_number("ab-loop-b")
		
		-- If we have a valid loop and just unpaused, jump to A
		if abLoopA ~= -1 and abLoopB ~= -1 then
			mp.commandv("seek", abLoopA, "absolute")
			loopPointBSetWhilePaused = false
		end
	end
end)
