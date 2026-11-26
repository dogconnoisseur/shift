-- The attention bracket: four corner pieces around a 16x16 cell, drawn in
-- board space (before scaling). Coloured so you can tell at a glance who has
-- your attention: blue for the player, pink for the monster.
local Constants = require("src.utils.constants")
local Helpers = require("src.utils.helpers")

local ARM = 5 -- length of each corner arm
local THICK = 1.5 -- thickness of each arm
local HALF = Constants.CELL_DIMENSIONS.WIDTH / 2 + 1

local function corners(x, y, half)
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			local cx, cy = x + sx * half, y + sy * half
			-- horizontal arm, pointing inward from the corner
			love.graphics.rectangle("fill", math.min(cx, cx - sx * ARM), cy - (sy > 0 and THICK or 0), ARM, THICK)
			-- vertical arm
			love.graphics.rectangle("fill", cx - (sx > 0 and THICK or 0), math.min(cy, cy - sy * ARM), THICK, ARM)
		end
	end
end

-- x, y: centre of the cell in board space. hex: colour. pulse: size multiplier.
return function(x, y, hex, pulse)
	local half = HALF * (pulse or 1)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, 1)
	corners(x, y, half)
end
