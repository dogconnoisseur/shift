local Grid = require("src.grid")
local drawBracket = require("src.ui.bracket")

local Map = {}
Map.__index = Map

local HUD_TOP = 70
local HUD_BOTTOM = 70

function Map:new()
	return setmetatable({ grid = nil }, self)
end

-- images = { wall, door, spikes }
function Map:init(level, canvas, images)
	self.grid = Grid:new(level, images)
	self.canvas = canvas

	local screenWidth = love.graphics.getWidth()
	local screenHeight = love.graphics.getHeight() - HUD_TOP - HUD_BOTTOM
	local levelWidth = self.grid:getTotalWidth()
	local levelHeight = self.grid:getTotalHeight()

	self.scale = math.max(1, math.floor(math.min(screenWidth / levelWidth, screenHeight / levelHeight)))
	self.offsetX = math.floor((screenWidth - levelWidth * self.scale) / 2)
	self.offsetY = HUD_TOP + math.floor((screenHeight - levelHeight * self.scale) / 2)

	love.graphics.setCanvas(canvas)
	love.graphics.clear()
	self.grid:drawGrid()
	love.graphics.setCanvas()
end

-- Screen-space rectangle of a board cell.
function Map:cellRect(i)
	local c = self.grid:getCellCoords(i)
	return self:pointRect(c.x + self.grid.cellWidth / 2, c.y + self.grid.cellHeight / 2)
end

-- Screen-space rectangle of one cell centred on a board-space point.
function Map:pointRect(x, y)
	local w, h = self.grid.cellWidth * self.scale, self.grid.cellHeight * self.scale
	return {
		x = self.offsetX + x * self.scale - w / 2,
		y = self.offsetY + y * self.scale - h / 2,
		w = w,
		h = h,
	}
end

-- view = { player, monster, state, focusIndex, fog, time, showIntent, bracket = { x, y, color } }
function Map:draw(view)
	local s = view.state
	love.graphics.push()
	love.graphics.translate(self.offsetX, self.offsetY)
	love.graphics.scale(self.scale, self.scale)

	love.graphics.setColor(1, 1, 1, 1)
	love.graphics.draw(self.canvas)

	if view.showIntent and not s.outcome then
		local fromIndex = s.intentWho == "monster" and s.m or s.p
		self.grid:drawIntent(fromIndex, s.intent, s.intentWho, view.time)
	end

	view.player:draw()
	view.monster:draw()

	if view.fog then
		self.grid:drawFog(view.focusIndex, view.fog)
	end

	-- attention bracket frames whoever you're controlling
	if view.bracket then
		drawBracket(view.bracket.x, view.bracket.y, view.bracket.color, 1 + 0.06 * math.sin(view.time * 5))
	end

	love.graphics.pop()
end

return Map
