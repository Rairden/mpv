local setNum, getNum = mp.set_property_number, mp.get_property_number

-- Configuration
local slow, slower = 0.2, 0.1
local defZoom = 0.5
local stepX, stepY = 0.025, 0.05
local rewindFrames = 15
local epsilon = 0.001

-- Derived values
local speedMid = (slow + slower) / 2

-- State
local lastDir
local savedZoom = defZoom
local savedY = 0
local savedX = {}

local function isNormal()
	return math.abs(getNum("speed", 1) - 1) < epsilon
end

local function isZoomed()
	return math.abs(getNum("video-zoom", 0)) > epsilon
end

local function enterSlow()
	mp.set_property("pause", "yes")
	for _ = 1, rewindFrames do
		mp.command("frame-back-step")
	end
	setNum("speed", slow)
	mp.set_property("pause", "no")
end

-- Flip between the two slow speeds
local function flipSlow()
	setNum("speed", getNum("speed", slow) > speedMid and slower or slow)
end

-- Maximum pan that keeps the video edge-to-edge
local function maxPan()
	local params = mp.get_property_native("video-params")
	local winW, winH = getNum("osd-width", 0), getNum("osd-height", 0)

	if not params or not params.dw or not params.dh or winW == 0 or winH == 0 then
		return 0, 0
	end

	local scale = 2 ^ getNum("video-zoom", 0)
	local fit = math.min(winW / params.dw, winH / params.dh)
	local w, h = params.dw * fit * scale, params.dh * fit * scale

	return math.max(0, (w - winW) / (2 * w)),
		math.max(0, (h - winH) / (2 * h))
end

local function clamp(val, limit)
	return math.max(-limit, math.min(limit, val))
end

-- Positive pan moves the image right, so looking right needs negative pan
local function snapX(dir)
	local maxX = maxPan()
	setNum("video-pan-x", -dir * maxX)
end

local function atEdge(dir)
	local maxX = maxPan()
	return math.abs(getNum("video-pan-x", 0) + dir * maxX) < epsilon
end

-- Move the view without exposing black borders
local function nudge(dx, dy)
	local maxX, maxY = maxPan()

	if dx ~= 0 then
		setNum("video-pan-x", clamp(getNum("video-pan-x", 0) - dx * stepX, maxX))
	end

	if dy ~= 0 then
		setNum("video-pan-y", clamp(getNum("video-pan-y", 0) - dy * stepY, maxY))
	end
end

-- Restore shared zoom and Y, with an independent X for each preset
local function restore(dir)
	setNum("video-zoom", savedZoom)

	local maxX, maxY = maxPan()
	local x = savedX[dir] or -dir * maxX

	setNum("video-pan-x", clamp(x, maxX))
	setNum("video-pan-y", clamp(savedY, maxY))
end

-- Speed only, never touches zoom or pan
local function toggleSlow()
	if isNormal() then
		enterSlow()
	else
		flipSlow()
	end
end

-- dir: -1 = left, 0 = middle, 1 = right
local function zoomTo(dir)
	local normal = isNormal()
	local zoomed = isZoomed()

	lastDir = dir

	-- Already at the requested position, flip speed
	if not normal and zoomed and atEdge(dir) then
		flipSlow()
		return
	end

	if normal then
		enterSlow()
	end

	if zoomed then
		snapX(dir)
	else
		restore(dir)
	end
end

-- Remember the current view before resetting
local function resetAll()
	if isZoomed() then
		savedZoom = getNum("video-zoom", defZoom)
		savedY = getNum("video-pan-y", 0)

		if lastDir ~= nil then
			savedX[lastDir] = getNum("video-pan-x", 0)
		end
	end

	lastDir = nil
	mp.command("no-osd apply-profile reset")
	mp.commandv("show-text", "settings reset")
end

-- Key bindings
local rep = { repeatable = true }

mp.add_key_binding(nil, "slow", toggleSlow)
mp.add_key_binding(nil, "zoom-left", function() zoomTo(-1) end)
mp.add_key_binding(nil, "zoom-right", function() zoomTo(1) end)
mp.add_key_binding(nil, "zoom-mid", function() zoomTo(0) end)

mp.add_key_binding(nil, "nudge-left", function() nudge(-1, 0) end, rep)
mp.add_key_binding(nil, "nudge-right", function() nudge(1, 0) end, rep)
mp.add_key_binding(nil, "nudge-up", function() nudge(0, -1) end, rep)
mp.add_key_binding(nil, "nudge-down", function() nudge(0, 1) end, rep)

mp.add_key_binding(nil, "reset-all", resetAll)
