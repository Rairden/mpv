-- ab_loop_toggle.lua
local mp = require 'mp'

-- Storage for the toggled-off loop points
local saved_a = nil
local saved_b = nil

-- Helper to format and display the OSD messages based on state
local function show_custom_osd(state)
	local a = mp.get_property_number("ab-loop-a")
	local b = mp.get_property_number("ab-loop-b")
	local a_valid = (a ~= nil and a >= 0)
	local b_valid = (b ~= nil and b >= 0)

	if state == "set_a" and a_valid then
		mp.osd_message(string.format("A-B loop start: %s", mp.format_time(a)))
	elseif state == "set_b" and a_valid and b_valid then
		mp.osd_message(string.format("A-B loop: %s - %s", mp.format_time(a), mp.format_time(b)))
	elseif state == "cleared" then
		mp.osd_message("Clear A-B loop")
	end
end

-- Function: Standard Cycle (L key)
local function ab_loop_cycle()
	local a = mp.get_property_number("ab-loop-a")
	local b = mp.get_property_number("ab-loop-b")
	local pos = mp.get_property_number("time-pos")

	if pos == nil then return end 

	local a_valid = (a ~= nil and a >= 0)
	local b_valid = (b ~= nil and b >= 0)

	if not a_valid then
		-- Step 1: Set Point A
		mp.set_property("ab-loop-b", "no")
		mp.set_property_number("ab-loop-a", pos)
		show_custom_osd("set_a")
	elseif not b_valid then
		-- Step 2: Set Point B
		mp.set_property_number("ab-loop-b", pos)
		-- Update memory for the 'o' toggle key
		saved_a = a
		saved_b = pos
		show_custom_osd("set_b")
	else
		-- Step 3: Clear Loop
		mp.set_property("ab-loop-a", "no")
		mp.set_property("ab-loop-b", "no")
		show_custom_osd("cleared")
	end
end

-- Function: Toggle (O key)
local function toggle_ab_loop()
	local a = mp.get_property_number("ab-loop-a")
	local b = mp.get_property_number("ab-loop-b")
	local is_active = (a ~= nil and a >= 0 and b ~= nil and b >= 0)

	-- If a loop is active: TURN OFF and save points
	if is_active then
		saved_a = a
		saved_b = b
		mp.set_property("ab-loop-a", "no")
		mp.set_property("ab-loop-b", "no")
		show_custom_osd("cleared")
	
	-- If loop is off but we have saved points: TURN ON and Jump
	elseif saved_a ~= nil and saved_b ~= nil then
		mp.set_property_number("ab-loop-a", saved_a)
		mp.set_property_number("ab-loop-b", saved_b)
		
		-- Jump to A and Play
		mp.commandv("seek", saved_a, "absolute", "exact")
		mp.set_property_bool("pause", false)
		
		show_custom_osd("set_b")
	else
		mp.osd_message("A-B Loop: no points saved")
	end
end

-- Bind keys
mp.add_forced_key_binding("l", "ab_loop_cycle", ab_loop_cycle)
mp.add_key_binding("o", "ab_loop_toggle", toggle_ab_loop)
