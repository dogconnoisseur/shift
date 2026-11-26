-- Rendering for the board. Game logic lives in src/rules.lua.
local Constants = require("src.utils.constants")
local Helpers = require("src.utils.helpers")
local Rules = require("src.rules")

local Grid = {}
Grid.__index = Grid

local CW, CH = Constants.CELL_DIMENSIONS.WIDTH, Constants.CELL_DIMENSIONS.HEIGHT

-- Tile sheets (door, spikes) hold three 16x16 frames: frame 1 is drawn on
-- light floor tiles, frame 3 on dark ones (frame 2 is unused).
local TILE_FRAME = { light = 1, dark = 3 }

local function tileQuads(image)
	if not image then
		return nil
	end
	local w, h = image:getDimensions()
	local quads = {}
	for shade, frame in pairs(TILE_FRAME) do
		quads[shade] = love.graphics.newQuad((frame - 1) * CW, 0, CW, CH, w, h)
	end
	return quads
end

-- images = { wall, door, spikes } (any may be nil; shapes are drawn instead)
function Grid:new(level, images)
	images = images or {}
	local instance = setmetatable({}, self)
	instance.L = level
	instance.width = level.width
	instance.height = level.height
	instance.cellWidth = CW
	instance.cellHeight = CH
	instance.wallImage = images.wall
	instance.doorImage, instance.doorQuads = images.door, tileQuads(images.door)
	instance.spikeImage, instance.spikeQuads = images.spikes, tileQuads(images.spikes)
	instance.explored = {}
	return instance
end

local function setHex(hex, alpha)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, alpha or 1)
end

-- Static layer: floor checkerboard, walls, spikes, exit. Drawn once to a canvas.
function Grid:drawGrid()
	local T = Rules.TILE
	for i = 1, self.width * self.height do
		local c = self:getCellCoords(i)
		local x, y = Rules.toXY(self.L, i)
		local tile = self.L.tiles[i]

		local shade = (x + y) % 2 == 0 and "dark" or "light"
		if shade == "dark" then
			setHex(Constants.COLORS.BACKGROUND.DARK)
		else
			setHex(Constants.COLORS.BACKGROUND.LIGHT)
		end
		love.graphics.rectangle("fill", c.x, c.y, CW, CH)

		if tile == T.WALL then
			if self.wallImage then
				love.graphics.setColor(1, 1, 1, 1)
				love.graphics.draw(self.wallImage, c.x, c.y)
			else
				setHex(Constants.COLORS.ENTITY.RED0)
				love.graphics.rectangle("fill", c.x, c.y, CW, CH)
			end
		elseif tile == T.TRAP and self.spikeImage then
			love.graphics.setColor(1, 1, 1, 1)
			love.graphics.draw(self.spikeImage, self.spikeQuads[shade], c.x, c.y)
		elseif tile == T.EXIT and self.doorImage then
			love.graphics.setColor(1, 1, 1, 1)
			love.graphics.draw(self.doorImage, self.doorQuads[shade], c.x, c.y)
		elseif tile == T.TRAP then
			setHex(Constants.COLORS.ENTITY.RED0)
			love.graphics.rectangle("fill", c.x + 1, c.y + 1, CW - 2, CH - 2)
			setHex(Constants.COLORS.ENTITY.RED2)
			for s = 0, 2 do
				local sx = c.x + 2 + s * 4
				love.graphics.polygon("fill", sx, c.y + 13, sx + 2, c.y + 4, sx + 4, c.y + 13)
			end
		elseif tile == T.EXIT then
			setHex(Constants.COLORS.ENTITY.BLUE1)
			love.graphics.rectangle("fill", c.x + 1, c.y + 1, CW - 2, CH - 2)
			setHex(Constants.COLORS.ENTITY.BLUE3)
			love.graphics.rectangle("fill", c.x + 4, c.y + 3, CW - 8, CH - 3)
			setHex(Constants.COLORS.ENTITY.BLUE0)
			love.graphics.rectangle("fill", c.x + 9, c.y + 9, 2, 2)
		end
	end
end

-- Highlight the cell the AI-driven entity has committed to moving into.
function Grid:drawIntent(fromIndex, toIndex, who, time)
	local color = who == "monster" and Constants.COLORS.ENTITY.RED1 or Constants.COLORS.ENTITY.BLUE2
	local pulse = 0.35 + 0.2 * math.sin(time * 6)
	local c = self:getCellCoords(toIndex)
	setHex(color, pulse)
	love.graphics.rectangle("fill", c.x, c.y, CW, CH)
	setHex(color, 0.9)
	love.graphics.setLineWidth(1)
	love.graphics.rectangle("line", c.x + 0.5, c.y + 0.5, CW - 1, CH - 1)

	if fromIndex ~= toIndex then
		local a, b = self:getCellCenter(fromIndex), self:getCellCenter(toIndex)
		local dx, dy = (b.x - a.x) / CW, (b.y - a.y) / CH
		-- small arrow head on the edge between the two cells
		local mx, my = (a.x + b.x) / 2, (a.y + b.y) / 2
		local px, py = -dy, dx
		love.graphics.polygon(
			"fill",
			mx + dx * 3,
			my + dy * 3,
			mx - dx * 2 + px * 3,
			my - dy * 2 + py * 3,
			mx - dx * 2 - px * 3,
			my - dy * 2 - py * 3
		)
	end
end

-- Fog around whichever entity has your attention. Cells you have seen before
-- stay dimly visible; cells never seen are fully dark.
function Grid:drawFog(centerIndex, radius)
	local visible = {}
	for _, i in ipairs(self:getVisibleCells(centerIndex, radius)) do
		visible[i] = true
		self.explored[i] = true
	end
	for i = 1, self.width * self.height do
		if not visible[i] then
			local c = self:getCellCoords(i)
			setHex(Constants.COLORS.ENTITY.BLUE0, self.explored[i] and 0.8 or 1)
			love.graphics.rectangle("fill", c.x, c.y, CW, CH)
		end
	end
end

function Grid:getVisibleCells(index, radius)
	local result = {}
	local cx, cy = Rules.toXY(self.L, index)
	for dy = -radius, radius do
		for dx = -radius, radius do
			if math.abs(dx) + math.abs(dy) <= radius then
				local x, y = cx + dx, cy + dy
				if x >= 1 and x <= self.width and y >= 1 and y <= self.height then
					result[#result + 1] = Rules.toIndex(self.L, x, y)
				end
			end
		end
	end
	return result
end

function Grid:getCellCoords(i)
	local x, y = Rules.toXY(self.L, i)
	return { x = (x - 1) * CW, y = (y - 1) * CH }
end

function Grid:getCellCenter(i)
	local c = self:getCellCoords(i)
	return { x = c.x + CW / 2, y = c.y + CH / 2 }
end

function Grid:getTotalWidth()
	return self.width * CW
end

function Grid:getTotalHeight()
	return self.height * CH
end

return Grid
