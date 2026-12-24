local mp = require("mp")
local utils = require("mp.utils")

local inputAvailable, input = pcall(require, "mp.input")
local activePrompt
local duplicateRange = 5
local notesName = "timestamps.md"
local lastSeconds

mp.register_event("file-loaded", function()
	lastSeconds = nil
end)

local function formatTimestamp(seconds)
	seconds = math.floor(seconds)

	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60

	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end

	return string.format("%d:%02d", minutes, secs)
end

local function parseTimestamp(line)
	line = line:match("^%s*(%S+)") or ""
	local minutes, seconds = line:match("^(%d+):(%d%d)$")

	if minutes then
		return tonumber(minutes) * 60 + tonumber(seconds)
	end

	local hours, minutes, seconds = line:match("^(%d+):(%d%d):(%d%d)$")

	if hours then
		return tonumber(hours) * 3600
			+ tonumber(minutes) * 60
			+ tonumber(seconds)
	end

	return nil
end

local function saveTimestamp(path, position, note)
	local dir, filename = utils.split_path(path)
	local notesPath = utils.join_path(dir, notesName)

	local timestamp = formatTimestamp(position)
	note = note:gsub("%s+", " "):match("^%s*(.-)%s*$")
	if note ~= "" then
		timestamp = timestamp .. " " .. note
	end
	local timestampSeconds = math.floor(position)
	local heading = "# " .. filename

	local lines = {}
	local file, err, code = io.open(notesPath, "r")

	if file then
		for line in file:lines() do
			table.insert(lines, line)
		end
		file:close()
	elseif code ~= 2 then
		mp.osd_message("Failed to read: " .. err, 4)
		return
	end

	local headingIndex = nil
	local nextHeadingIndex = #lines + 1

	for i, line in ipairs(lines) do
		if line == heading then
			headingIndex = i
			break
		end
	end

	if headingIndex then
		for i = headingIndex + 1, #lines do
			if lines[i]:match("^#%s+") then
				nextHeadingIndex = i
				break
			end
		end

		for i = headingIndex + 1, nextHeadingIndex - 1 do
			local existing = parseTimestamp(lines[i])

			if existing and math.abs(existing - timestampSeconds) <= duplicateRange then
				mp.osd_message("Duplicate timestamp: " .. lines[i], 3)
				return
			end
		end

		-- Insert new timestamp after the last non-empty line.
		local insertAt = nextHeadingIndex

		while insertAt > headingIndex + 1
			and lines[insertAt - 1] == "" do
			insertAt = insertAt - 1
		end

		table.insert(lines, insertAt, timestamp)

		-- Collect timestamp lines and their indexes.
		local timestamps = {}
		local indexes = {}

		for i = headingIndex + 1, nextHeadingIndex do
			if parseTimestamp(lines[i]) then
				table.insert(timestamps, lines[i])
				table.insert(indexes, i)
			end
		end

		-- Sort by timestamp, preserving accompanying notes.
		table.sort(timestamps, function(a, b)
			return parseTimestamp(a) < parseTimestamp(b)
		end)

		for i, index in ipairs(indexes) do
			lines[index] = timestamps[i]
		end
	else
		if #lines > 0 and lines[#lines] ~= "" then
			table.insert(lines, "")
		end

		table.insert(lines, heading)
		table.insert(lines, "")
		table.insert(lines, timestamp)
	end

	file = io.open(notesPath, "w")

	if not file then
		mp.osd_message("Failed to write: " .. notesPath, 4)
		return
	end

	local written = file:write(table.concat(lines, "\n"), "\n")
	if not file:close() or not written then
		mp.osd_message("Failed to write: " .. notesPath, 4)
		return
	end

	mp.osd_message("Saved timestamp: " .. timestamp, 2)
end

local function finishPrompt(prompt)
	if activePrompt ~= prompt then return end
	activePrompt = nil
	if not prompt.wasPaused then
		mp.set_property_bool("pause", false)
	end
end

mp.register_event("end-file", function()
	if activePrompt then
		finishPrompt(activePrompt)
		input.terminate()
	end
end)

local function promptTimestamp()
	if activePrompt then return end
	local path = mp.get_property("path")
	local position = mp.get_property_number("time-pos")
	if not path or path == "" or path:match("://") or not position then
		mp.osd_message("No local video position available")
		return
	end
	if not inputAvailable or mp.get_property("options/load-console") == "no" then
		mp.osd_message("Enable mpv's built-in console and mp.input to add notes", 4)
		return
	end
	if path:sub(1, 1) ~= "/" then
		path = utils.join_path(mp.get_property("working-directory") or ".", path)
	end

	-- Offer abbreviations defined under this video's heading.
	local dir, filename = utils.split_path(path)
	local file = io.open(utils.join_path(dir, notesName), "r")
	local tags = {}
	if file then
		local inSection = false
		for line in file:lines() do
			if line:match("^#%s+") then
				if inSection then break end
				inSection = line == "# " .. filename
			elseif inSection then
				local tag = line:match("^%s*([%w_%-]+)%s*=")
				if tag then table.insert(tags, tag) end
			end
		end
		file:close()
	end

	local prompt = {wasPaused = mp.get_property_bool("pause")}
	activePrompt = prompt
	mp.set_property_bool("pause", true)

	local ok, err = pcall(input.get, {
		prompt = formatTimestamp(position) .. " — Add note: ",
		id = "timestamp-notes",
		autoselect_completion = false,
		complete = function(text, respond)
			local matches = {}
			if text ~= "" then
				for _, tag in ipairs(tags) do
					if tag:sub(1, #text) == text then
						table.insert(matches, tag)
					end
				end
			end
			if type(respond) == "function" then
				respond(matches, 1)
			else
				return matches, 1
			end
		end,
		submit = function(note)
			if activePrompt ~= prompt then return end
			finishPrompt(prompt)
			saveTimestamp(path, position, note)
		end,
		closed = function()
			finishPrompt(prompt)
		end,
	})
	if not ok then
		finishPrompt(prompt)
		mp.osd_message("Cannot open note prompt: " .. tostring(err), 4)
	end
end

local function jumpTimestamp(direction)
	local path = mp.get_property("path")

	if not path or path == "" or path:match("://") then
		return
	end

	if path:sub(1, 1) ~= "/" then
		path = utils.join_path(mp.get_property("working-directory"), path)
	end

	local dir, filename = utils.split_path(path)
	local file = io.open(utils.join_path(dir, notesName), "r")

	if not file then
		mp.osd_message("Cannot open " .. notesName)
		return
	end

	local timestamps = {}
	local inSection = false

	for line in file:lines() do
		if line:match("^#%s+") then
			if inSection then
				break
			end

			inSection = line == "# " .. filename
		elseif inSection then
			local seconds = parseTimestamp(line)

			if seconds then
				table.insert(timestamps, {
					seconds = seconds,
					text = line
				})
			end
		end
	end

	file:close()

	-- Locate the last selection again in case the notes were reordered.
	local targetIndex = direction > 0 and 1 or #timestamps

	for i, entry in ipairs(timestamps) do
		if entry.seconds == lastSeconds then
			targetIndex = (i - 1 + direction) % #timestamps + 1
			break
		end
	end

	local target = timestamps[targetIndex]

	if not target then
		mp.osd_message(direction > 0
			and "No next timestamp"
			or "No previous timestamp")
		return
	end

	lastSeconds = target.seconds
	mp.commandv("seek", target.seconds, "absolute+exact")
	mp.osd_message(string.format("[%d/%d] %s",
		targetIndex, #timestamps, target.text), 3)
end

mp.add_key_binding(nil, "prev-timestamp", function()
	jumpTimestamp(-1)
end)

mp.add_key_binding(nil, "next-timestamp", function()
	jumpTimestamp(1)
end)

mp.add_key_binding(nil, "write-timestamp", promptTimestamp)
