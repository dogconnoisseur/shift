local MenuPanel = require("src.ui.menu_panel")
local Audio = require("src.audio")

local pause = {}

local RULES = {
	"Move with arrows / WASD. Space waits a turn.",
	"Red square: where the monster steps next.",
	"SHIFT: control the monster for a few moves.",
	"Win: reach the door, or walk the monster onto spikes.",
}

function pause:enter(previous)
	self.from = previous
	self.panel = MenuPanel.new({
		{ label = "Resume", hint = "esc", keys = { "key:escape", "button:start" }, signal = "unpause" },
		{ label = "Restart level", hint = "R", keys = { "key:r" }, signal = "restart" },
		{ label = "Sound", hint = Audio.muted and "off" or "on", toggle = "sound" },
		{ label = "Main menu", hint = "M", keys = { "key:m" }, signal = "tomenu" },
	})
end

function pause:update(dt)
	local chosen = self.panel:update(dt)
	if chosen and chosen.toggle == "sound" then
		Audio.setMuted(not Audio.muted)
		chosen.hint = Audio.muted and "off" or "on"
	elseif chosen then
		Signal.emit(chosen.signal)
	end
end

function pause:draw()
	if self.from and self.from.draw then
		self.from:draw()
	end
	self.panel:draw({ title = "PAUSED", footer = RULES })
end

return pause
