local Constants = require("src.utils.constants")
local MenuPanel = require("src.ui.menu_panel")

local gameover = {}

local MESSAGES = {
	caught = "The monster got you.",
	player_spiked = "You stepped on the spikes.",
}

function gameover:enter(previous, outcome)
	self.from = previous
	self.message = MESSAGES[outcome] or "You didn't make it."
	self.panel = MenuPanel.new({
		{ label = "Try again", hint = "R", keys = { "key:r" }, signal = "restart" },
		{ label = "Main menu", hint = "M", keys = { "key:m", "key:escape" }, signal = "tomenu" },
	})
end

function gameover:update(dt)
	local chosen = self.panel:update(dt)
	if chosen then
		Signal.emit(chosen.signal)
	end
end

function gameover:draw()
	if self.from and self.from.draw then
		self.from:draw()
	end
	self.panel:draw({
		title = "GAME OVER",
		titleColor = Constants.COLORS.ENTITY.RED1,
		subtitle = self.message,
		footer = { "Tip: never end your move on the red square." },
	})
end

return gameover
