function skipUser()
	local function getUser(path)
		if not path then return nil end
		local filename = path:match("([^/]+)$")
		return filename:match("^(.-)%s+%d%d%d%d%-%d%d%-%d%d")
	end

	local currentUser = getUser(mp.get_property("path"))
	local pos = mp.get_property_number("playlist-pos")
	local cnt = mp.get_property_number("playlist-count")

	if not currentUser or not pos or not cnt then return end

	for i = pos + 1, cnt - 1 do
		local path = mp.get_property("playlist/" .. i .. "/filename")
		local user = getUser(path)

		if user ~= currentUser then
			mp.set_property_number("playlist-pos", i)
			mp.osd_message("Skipped " .. currentUser)
			return
		end
	end

	mp.osd_message("No more users in playlist")
end

mp.add_key_binding(nil, "skip-user", skipUser)
