local letters = "abcdefghijklmnopqrstuvwxyz"
local marks = {}
local pendingNames = {}
local pendingTimer = nil

local function clearPending()
	for _, name in ipairs(pendingNames) do
		mp.remove_key_binding(name)
	end
	pendingNames = {}
	if pendingTimer then
		pendingTimer:kill()
		pendingTimer = nil
	end
end

local function waitForLetter(prompt, onLetter)
	clearPending()
	mp.osd_message(prompt, 2)
	for i = 1, #letters do
		local ch = letters:sub(i, i)
		local name = "mark-letter-" .. ch
		mp.add_forced_key_binding(ch, name, function()
			clearPending()
			onLetter(ch)
		end)
		table.insert(pendingNames, name)
	end
	mp.add_forced_key_binding("ESC", "mark-cancel", clearPending)
	table.insert(pendingNames, "mark-cancel")
	pendingTimer = mp.add_timeout(2, clearPending)
end

local function setMark(ch)
	local pos = mp.get_property_number("time-pos")
	if not pos then
		return
	end
	marks[ch] = pos
	mp.osd_message(string.format("Mark '%s' set at %.2fs", ch, pos))
end

local function jumpToMark(ch)
	local pos = marks[ch]
	if not pos then
		mp.osd_message(string.format("Mark '%s' not set", ch))
		return
	end
	mp.commandv("seek", tostring(pos), "absolute+exact")
	mp.osd_message(string.format("Jumped to mark '%s'", ch))
end

mp.register_event("file-loaded", function()
	marks = {}
end)

mp.add_key_binding(nil, "mark-set", function() waitForLetter("Set mark: press a-z", setMark) end)
mp.add_key_binding(nil, "mark-jump", function() waitForLetter("Jump to mark: press a-z", jumpToMark) end)
