local win = {}

local MESSAGES = {
	monster_spiked = "THE MONSTER HIT THE SPIKES",
	escaped = "YOU ESCAPED",
}

local input
function win:enter(previous, outcome, isLastLevel)
	self.from = previous
	self.message = MESSAGES[outcome] or "LEVEL CLEAR"
	self.isLastLevel = isLastLevel
	input = require("lib.baton").new({
		controls = {
			next = { "key:return", "key:space", "button:a" },
			restart = { "key:r" },
		},
		joystick = love.joystick.getJoysticks()[1],
	})
end

function win:update(dt)
	input:update()
	if input:pressed("next") then
		Signal.emit("nextlevel")
	elseif input:pressed("restart") then
		Signal.emit("restart")
	end
end

function win:draw()
	if self.from and self.from.draw then
		self.from:draw()
	end
	local W, H = love.graphics.getWidth(), love.graphics.getHeight()
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.rectangle("fill", 0, 0, W, H)
	love.graphics.setColor(0.59, 0.7, 0.99, 1)
	love.graphics.printf(self.message, 0, H / 2 - 30, W, "center")
	love.graphics.setColor(1, 1, 1, 0.8)
	local next = self.isLastLevel and "you beat every level! enter for the menu" or "enter for the next level"
	love.graphics.printf(next .. "    R replay", 0, H / 2 + 10, W, "center")
end

return win
