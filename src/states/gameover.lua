local gameover = {}

local MESSAGES = {
	caught = "IT GOT YOU",
	player_spiked = "YOU STEPPED ON THE SPIKES",
}

local input
function gameover:enter(previous, outcome)
	self.from = previous
	self.message = MESSAGES[outcome] or "GAME OVER"
	input = require("lib.baton").new({
		controls = {
			restart = { "key:r", "key:return", "key:space", "button:a" },
		},
		joystick = love.joystick.getJoysticks()[1],
	})
end

function gameover:update(dt)
	input:update()
	if input:pressed("restart") then
		Signal.emit("restart")
	end
end

function gameover:draw()
	if self.from and self.from.draw then
		self.from:draw()
	end
	local W, H = love.graphics.getWidth(), love.graphics.getHeight()
	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.rectangle("fill", 0, 0, W, H)
	love.graphics.setColor(1, 0.58, 0.69, 1)
	love.graphics.printf(self.message, 0, H / 2 - 30, W, "center")
	love.graphics.setColor(1, 1, 1, 0.8)
	love.graphics.printf("press R to try again", 0, H / 2 + 10, W, "center")
end

return gameover
