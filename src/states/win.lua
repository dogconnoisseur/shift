local Constants = require("src.utils.constants")
local MenuPanel = require("src.ui.menu_panel")

local win = {}

local MESSAGES = {
	monster_spiked = "The monster hit the spikes",
	escaped = "You escaped",
}

function win:enter(previous, outcome, isLastLevel)
	self.from = previous
	self.isLastLevel = isLastLevel

	local turns = previous and previous.s and previous.s.turns
	self.message = (MESSAGES[outcome] or "Level clear") .. (turns and (" in %d %s."):format(turns, turns == 1 and "move" or "moves") or ".")

	local options = {}
	if isLastLevel then
		options[#options + 1] = { label = "Back to menu", hint = "enter", signal = "nextlevel" }
	else
		options[#options + 1] = { label = "Next level", hint = "enter", signal = "nextlevel" }
	end
	options[#options + 1] = { label = "Replay level", hint = "R", keys = { "key:r" }, signal = "restart" }
	if not isLastLevel then
		options[#options + 1] = { label = "Main menu", hint = "M", keys = { "key:m", "key:escape" }, signal = "tomenu" }
	end
	self.panel = MenuPanel.new(options)
end

function win:update(dt)
	local chosen = self.panel:update(dt)
	if chosen then
		Signal.emit(chosen.signal)
	end
end

function win:draw()
	if self.from and self.from.draw then
		self.from:draw()
	end
	self.panel:draw({
		title = self.isLastLevel and "YOU MADE IT" or "LEVEL CLEAR",
		titleColor = Constants.COLORS.ENTITY.BLUE2,
		subtitle = self.message,
		footer = self.isLastLevel and { "Thanks for playing!" } or nil,
	})
end

return win
