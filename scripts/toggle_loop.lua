local loopStart = nil
local loopEnd = nil
local loopActive = false

local function formatTime(sec)
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	return string.format("%02d:%02d:%05.2f", h, m, s)
end

function setLoopBoundaries()
	local pos = mp.get_property_number("time-pos")
	local paused = mp.get_property_bool("pause")

	if not loopStart then
		loopStart = pos
		mp.osd_message("A-B loop start " .. formatTime(loopStart))
	elseif not loopEnd then
		if pos <= loopStart then return end
		loopEnd = pos
		mp.command("set ab-loop-a " .. loopStart)
		mp.command("set ab-loop-b " .. loopEnd)
		mp.osd_message("A-B loop " .. formatTime(loopStart) .. " - " .. formatTime(loopEnd))

		-- Only seek if playback is not paused
		if not paused then
			mp.command("seek " .. loopStart .. " absolute")
		end

		loopActive = true
	else
		mp.command("set ab-loop-a no")
		mp.command("set ab-loop-b no")
		mp.osd_message("Clear A-B loop")
		loopStart = nil
		loopEnd = nil
		loopActive = false
	end
end

function toggleLoop()
	if not loopStart or not loopEnd then
		mp.osd_message("No loop boundaries set")
		return
	end
	if loopActive then
		mp.command("set ab-loop-a no")
		mp.command("set ab-loop-b no")
		mp.osd_message("Clear A-B loop")
		loopActive = false
	else
		mp.command("set ab-loop-a " .. loopStart)
		mp.command("set ab-loop-b " .. loopEnd)
		mp.osd_message("A-B loop " .. formatTime(loopStart) .. " - " .. formatTime(loopEnd))

		-- Only seek if playback is not paused
		if not mp.get_property_bool("pause") then
			mp.command("seek " .. loopStart .. " absolute")
		end

		loopActive = true
	end
end

mp.add_key_binding("l", "set_loop_boundaries", setLoopBoundaries)
mp.add_key_binding("o", "toggle_loop", toggleLoop)
