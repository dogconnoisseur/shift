-- The game is always drawn at a fixed virtual size (W x H, 800x600 so it
-- shows 1:1 and sharp in an 800x600 itch.io frame) onto an offscreen
-- canvas, which is then scaled to fit the real window with bars on the sides.
-- Code that lays things out should use Screen.W / Screen.H, never the window
-- size, so everything looks the same at any window size.
local Screen = { W = 800, H = 600 }

local BAR_COLOR = { 0.14, 0.11, 0.25 } -- letterbox bars, darker than the game background

function Screen.init()
	Screen.canvas = love.graphics.newCanvas(Screen.W, Screen.H)

	-- On a desktop whose screen is too small for the window (plus title
	-- bar and taskbar), start with a smaller window instead.
	if love.system.getOS() ~= "Web" then
		local dw, dh = love.window.getDesktopDimensions()
		local fit = math.min((dw - 80) / Screen.W, (dh - 120) / Screen.H, 1)
		if fit < 1 then
			local _, _, flags = love.window.getMode()
			love.window.setMode(math.floor(Screen.W * fit), math.floor(Screen.H * fit), flags)
		end
	end
end

-- Scale and offset that fit the virtual screen into the window.
function Screen.transform()
	local ww, wh = love.graphics.getDimensions()
	local scale = math.min(ww / Screen.W, wh / Screen.H)
	return scale, math.floor((ww - Screen.W * scale) / 2), math.floor((wh - Screen.H * scale) / 2)
end

-- Convert a window position (e.g. the mouse) to virtual screen coordinates.
function Screen.toVirtual(x, y)
	local scale, ox, oy = Screen.transform()
	return (x - ox) / scale, (y - oy) / scale
end

-- Run drawGame onto the virtual canvas, then draw that canvas to the window.
function Screen.draw(drawGame)
	love.graphics.push("all")
	love.graphics.setCanvas({ Screen.canvas, stencil = true })
	love.graphics.clear(0, 0, 0, 1)
	drawGame()
	love.graphics.pop()

	local scale, x, y = Screen.transform()
	-- smooth when shrinking (keeps text readable), crisp when growing
	Screen.canvas:setFilter(scale < 1 and "linear" or "nearest", scale < 1 and "linear" or "nearest")
	love.graphics.clear(BAR_COLOR)
	love.graphics.setColor(1, 1, 1, 1)
	love.graphics.draw(Screen.canvas, x, y, 0, scale, scale)
end

return Screen
