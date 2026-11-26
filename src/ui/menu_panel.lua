-- A centred panel with a title, optional subtitle, a selectable list of
-- options and optional footer lines. Shared by the pause, game over and win
-- screens.
--
-- options = { { label = "Resume", hint = "esc", keys = { "key:escape" }, signal = "unpause" }, ... }
local Constants = require("src.utils.constants")
local Screen = require("src.screen")
local Helpers = require("src.utils.helpers")
local Audio = require("src.audio")

local MenuPanel = {}
MenuPanel.__index = MenuPanel

local ROW_H, ROW_GAP, ROW_W = 48, 8, 340
local PANEL_W = 520
local fonts

local function color(hex, alpha)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, alpha or 1)
end

function MenuPanel.new(options)
	if not fonts then
		fonts = {
			title = love.graphics.newFont(48),
			subtitle = love.graphics.newFont(20),
			option = love.graphics.newFont(24),
			small = love.graphics.newFont(16),
		}
	end

	local controls = {
		up = { "key:up", "key:w" },
		down = { "key:down", "key:s" },
		select = { "key:return", "key:space", "button:a" },
	}
	for i, opt in ipairs(options) do
		controls["option" .. i] = opt.keys
	end

	local self = setmetatable({ options = options, selected = 1, time = 0 }, MenuPanel)
	self.input = require("lib.baton").new({
		controls = controls,
		joystick = love.joystick.getJoysticks()[1],
	})
	-- keys held from the previous screen (e.g. the Escape that opened this one)
	-- must not count as a fresh press
	self.input:update()
	return self
end

-- Returns the chosen option, or nil.
function MenuPanel:update(dt)
	self.time = self.time + dt
	local input = self.input
	input:update()

	local n = #self.options
	if input:pressed("up") then
		self.selected = (self.selected - 2) % n + 1
		Audio.play("tick")
	elseif input:pressed("down") then
		self.selected = self.selected % n + 1
		Audio.play("tick")
	end

	if input:pressed("select") then
		Audio.play("select")
		return self.options[self.selected]
	end
	for i, opt in ipairs(self.options) do
		if opt.keys and input:pressed("option" .. i) then
			Audio.play("select")
			return opt
		end
	end
end

-- spec = { title, titleColor, subtitle, subtitleColor, footer = { lines } }
function MenuPanel:draw(spec)
	local W, H = Screen.W, Screen.H
	local footer = spec.footer or {}

	love.graphics.setColor(0, 0, 0, 0.6)
	love.graphics.rectangle("fill", 0, 0, W, H)

	-- layout, top to bottom; the panel is sized to fit
	local titleH = 104
	local subtitleH = spec.subtitle and 40 or 0
	local optionsH = #self.options * (ROW_H + ROW_GAP)
	local footerH = #footer > 0 and (20 + #footer * 24) or 0
	local panelH = titleH + subtitleH + optionsH + footerH + 24
	local px, py = (W - PANEL_W) / 2, (H - panelH) / 2

	color(Constants.COLORS.ENTITY.BLUE0)
	love.graphics.rectangle("fill", px, py, PANEL_W, panelH, 12)
	color(spec.titleColor or Constants.COLORS.ENTITY.BLUE2)
	love.graphics.setLineWidth(3)
	love.graphics.rectangle("line", px, py, PANEL_W, panelH, 12)

	love.graphics.setFont(fonts.title)
	color(spec.titleColor or Constants.COLORS.ENTITY.WHITE)
	love.graphics.printf(spec.title, px, py + 28, PANEL_W, "center")

	local y = py + titleH
	if spec.subtitle then
		love.graphics.setFont(fonts.subtitle)
		color(spec.subtitleColor or Constants.COLORS.ENTITY.BLUE3)
		love.graphics.printf(spec.subtitle, px, y - 4, PANEL_W, "center")
		y = y + subtitleH
	end

	self:drawOptions((W - ROW_W) / 2, y)
	y = y + optionsH

	if #footer > 0 then
		love.graphics.setFont(fonts.small)
		y = y + 20
		color(Constants.COLORS.ENTITY.BLUE2, 0.5)
		love.graphics.setLineWidth(1)
		love.graphics.line(px + 40, y - 10, px + PANEL_W - 40, y - 10)
		color(Constants.COLORS.ENTITY.BLUE3, 0.85)
		for i, line in ipairs(footer) do
			love.graphics.printf(line, px, y + (i - 1) * 24, PANEL_W, "center")
		end
	end
	love.graphics.setLineWidth(1)
end

-- Draw just the option rows (no panel), top-left corner at x, y.
function MenuPanel:drawOptions(rowX, y)
	love.graphics.setFont(fonts.option)
	for i, opt in ipairs(self.options) do
		local ry = y + (i - 1) * (ROW_H + ROW_GAP)
		local active = i == self.selected
		if active then
			color(Constants.COLORS.ENTITY.RED1, 0.2 + 0.08 * math.sin(self.time * 5))
			love.graphics.rectangle("fill", rowX, ry, ROW_W, ROW_H, 8)
			color(Constants.COLORS.ENTITY.RED1)
			love.graphics.setLineWidth(2)
			love.graphics.rectangle("line", rowX, ry, ROW_W, ROW_H, 8)
			love.graphics.polygon("fill", rowX + 16, ry + 16, rowX + 16, ry + 32, rowX + 26, ry + 24)
		end
		local textY = ry + (ROW_H - fonts.option:getHeight()) / 2
		color(Constants.COLORS.ENTITY.WHITE, active and 1 or 0.7)
		love.graphics.print(opt.label, rowX + 40, textY)
		if opt.hint then
			color(opt.hintColor or Constants.COLORS.ENTITY.BLUE3, active and 0.9 or 0.45)
			love.graphics.printf(opt.hint, rowX, textY, ROW_W - 16, "right")
		end
	end
	love.graphics.setLineWidth(1)
end

MenuPanel.ROW_W = ROW_W
MenuPanel.ROW_H = ROW_H
MenuPanel.ROW_GAP = ROW_GAP

return MenuPanel
