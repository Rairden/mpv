local mp = require 'mp'
local utils = require 'mp.utils'

function count_matches()
	-- Get current filename
	local filename = mp.get_property("filename")
	if not filename then
		mp.osd_message("No file is being played")
		return
	end
	
	-- Extract the first part (before space)
	local first_part = filename:match("^([^%s]+)")
	if not first_part then
		mp.osd_message("Could not extract name pattern")
		return
	end
	
	-- Run fd command
	local cmd = { "fd", "-t", "f", first_part }
	local result = utils.subprocess({
		args = cmd,
		cancellable = false,
	})
	
	if result.status ~= 0 then
		mp.osd_message("Error running fd command: " .. (result.stderr or "unknown error"))
		return
	end
	
	-- Count the lines in the output
	local count = 0
	for _ in result.stdout:gmatch("[^\n]+") do
		count = count + 1
	end
	
	-- Display the result
	mp.osd_message("Found " .. count .. " files matching '" .. first_part .. "'")
end

mp.add_key_binding(nil, "count-matches", count_matches)
