if os.getenv("MPV_TRACK_USER") ~= "1" then
	return
end

local lastFile = nil

-- Remember every file that mpv successfully loads
mp.register_event("file-loaded", function()
	lastFile = mp.get_property("filename")
end)

-- Write the username when mpv exits
mp.register_event("shutdown", function()
	if not lastFile then return end

	local username = lastFile:match("^(%S+)")
	if not username then return end

	local home = os.getenv("HOME")
	local file = io.open(home .. "/.config/mpv/last-user.txt", "w")

	if file then
		file:write(username .. "\n")
		file:close()
	else
		mp.msg.error("Could not write ~/.config/mpv/last-user.txt")
	end
end)
