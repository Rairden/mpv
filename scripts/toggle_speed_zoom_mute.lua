local toggle_state = false

function toggle_speed_zoom_mute()
	if toggle_state then
		mp.set_property("speed", "1.0")
	else
		mp.set_property("pause", "yes")
		for i = 1, 15 do
			mp.command("frame-back-step")
		end
		mp.set_property("pause", "no")
		mp.set_property("speed", "0.20")
	end
	toggle_state = not toggle_state
end

mp.add_key_binding("k", "toggle_speed_zoom_mute", toggle_speed_zoom_mute)
