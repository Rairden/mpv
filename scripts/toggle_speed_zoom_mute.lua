local toggle_state = false

function toggle_speed_zoom_mute()
	if toggle_state then
		-- Reset to default
		mp.set_property("speed", "1.0")
		mp.set_property("video-zoom", "0")		-- Reset zoom to 0
		mp.command("set mute no")				-- Unmute
		-- mp.commandv("set", "pause", "no")
	else
		-- Apply custom settings
		mp.set_property("speed", "0.20")
		mp.set_property("video-zoom", "0.3")	-- Set zoom to 0.3
		mp.command("set mute yes")				-- Mute
	end
	toggle_state = not toggle_state
end

mp.add_key_binding("k", "toggle_speed_zoom_mute", toggle_speed_zoom_mute)
