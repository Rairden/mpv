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
	if not pos then return end

	if not loopStart then
		loopStart = pos
		mp.osd_message("A-B loop start " .. formatTime(loopStart))
	elseif not loopEnd then
		if pos <= loopStart then return end
		loopEnd = pos
		mp.command("set ab-loop-a " .. loopStart)
		mp.command("set ab-loop-b " .. loopEnd)
		mp.osd_message("A-B loop " .. formatTime(loopStart) .. " - " .. formatTime(loopEnd))

		loopActive = true
	else
		clearLoop()
	end
end

function checkAndSeekOnResume(_, paused)
	if not loopActive or not loopStart or not loopEnd then return end

	-- If unpausing exactly at B, seek back to A before resuming
	local pos = mp.get_property_number("time-pos")
	if not paused and math.abs(pos - loopEnd) < 0.05 then
		mp.command("seek " .. loopStart .. " absolute")
	end
end

function toggleLoop()
	if not loopStart or not loopEnd then
		mp.osd_message("No loop boundaries set")
		return
	end

	if loopActive then
		clearLoop()
	else
		mp.command("set ab-loop-a " .. loopStart)
		mp.command("set ab-loop-b " .. loopEnd)
		mp.osd_message("A-B loop " .. formatTime(loopStart) .. " - " .. formatTime(loopEnd))

		-- Seek to A only if playing
		if not mp.get_property_bool("pause") then
			mp.command("seek " .. loopStart .. " absolute")
		end

		loopActive = true
	end
end

function clearLoop()
	mp.command("set ab-loop-a no")
	mp.command("set ab-loop-b no")
	mp.osd_message("Clear A-B loop")
	loopStart = nil
	loopEnd = nil
	loopActive = false
end

-- Hook into pause event to check when resuming
mp.observe_property("pause", "bool", checkAndSeekOnResume)

mp.add_key_binding("l", "set_loop_boundaries", setLoopBoundaries)
mp.add_key_binding("o", "toggle_loop", toggleLoop)
