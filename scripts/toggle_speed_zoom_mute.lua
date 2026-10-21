local slowSpeed = 0.20
local slowerSpeed = 0.10
local lastPreset = nil

local function isNormalSpeed()
	local curSpeed = mp.get_property_number("speed", 1.0)
	return math.abs(curSpeed - 1.0) < 0.001
end

local function stepBackAndSlow()
	mp.set_property("pause", "yes")
	for i = 1, 15 do
		mp.command("frame-back-step")
	end
	mp.set_property("pause", "no")
	mp.set_property("speed", tostring(slowSpeed))
end

-- max pan (fraction of zoomed video size) that keeps the frame edge-to-edge
local function maxPan(zoom)
	local params = mp.get_property_native("video-params")
	local winW = mp.get_property_number("osd-width", 0)
	local winH = mp.get_property_number("osd-height", 0)
	if not params or not params.dw or not params.dh or winW == 0 or winH == 0 then
		return 0, 0
	end

	local zoomScale = 2 ^ zoom
	local fit = math.min(winW / params.dw, winH / params.dh)
	local scaledW = params.dw * fit * zoomScale
	local scaledH = params.dh * fit * zoomScale

	local maxX = math.max(0, (scaledW - winW) / 2 / scaledW)
	local maxY = math.max(0, (scaledH - winH) / 2 / scaledH)
	return maxX, maxY
end

-- anchorX: -1 = left, 0 = center, 1 = right
-- anchorY: -1 = top,  0 = center, 1 = bottom
local function setZoomAnchor(zoom, anchorX, anchorY)
	local maxX, maxY = maxPan(zoom)
	-- positive pan moves the image right/down, so showing the right/bottom edge needs negative pan
	mp.set_property("video-zoom", tostring(zoom))
	mp.set_property("video-pan-x", tostring(-anchorX * maxX))
	mp.set_property("video-pan-y", tostring(-anchorY * maxY))
end

-- k: speed only, never touches zoom/pan
local function toggleSlowMo()
	if isNormalSpeed() then
		stepBackAndSlow()
	else
		mp.set_property("speed", "1.0")
	end
end

-- F11/F12: zoom/pan preset plus slow-mo
local function applyPreset(preset, zoom, anchorX, anchorY)
	if not isNormalSpeed() and lastPreset == preset then
		-- same key again while slow: flip between the two slow speeds
		local curSpeed = mp.get_property_number("speed", slowSpeed)
		if curSpeed > 0.15 then
			mp.set_property("speed", tostring(slowerSpeed))
		else
			mp.set_property("speed", tostring(slowSpeed))
		end
		return
	end

	if isNormalSpeed() then
		stepBackAndSlow()
	end
	-- if already slow (via k or another preset), keep the current speed
	setZoomAnchor(zoom, anchorX, anchorY)
	lastPreset = preset
end

-- when speed returns to normal (k, Backspace, etc.), forget the last preset
mp.observe_property("speed", "number", function(_, speed)
	if speed and math.abs(speed - 1.0) < 0.001 then
		lastPreset = nil
	end
end)

mp.add_key_binding("k", "toggle_speed_zoom_mute", toggleSlowMo)
mp.add_key_binding(nil, "slowmo-zoom-left", function() applyPreset("left", 0.5, -1, 0) end)
mp.add_key_binding(nil, "slowmo-zoom-right", function() applyPreset("right", 0.5, 1, 0) end)