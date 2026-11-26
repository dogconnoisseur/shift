-- A centred panel with a title, optional subtitle, a selectable list of
-- options and optional footer lines. Shared by the pause, game over and win
-- screens; the main menu uses just its option list. Options can be chosen
-- with the keyboard or by clicking them.
--
-- options = { { label = "Resume", hint = "esc", keys = { "key:escape" }, signal = "unpause" }, ... }
local Constants = require("src.utils.constants")
local Screen = require("src.screen")
local Helpers = require("src.utils.helpers")
local Audio = require("src.audio")

local MenuPanel = {}
MenuPanel.__index = MenuPanel

local ROW_H, ROW_GAP, ROW_W = 40, 6, 300
local PANEL_W = 440
local fonts

local function color(hex, alpha)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, alpha or 1)
end

function MenuPanel.new(options)
	if not fonts then
		fonts = {
			title = love.graphics.newFont(40),
			subtitle = love.graphics.newFont(17),
			option = love.graphics.newFont(20),
			small = love.graphics.newFont(14),
		}
	end

	local controls = {
		up = { "key:up", "key:w" },
		down = { "key:down", "key:s" },
		select = { "key:return", "key:space", "button:a" },
		click = { "mouse:1" },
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
	-- only react to the mouse once it actually moves, so a cursor resting
	-- over a button doesn't steal the keyboard selection when a menu opens
	self.mouseX, self.mouseY = love.mouse.getPosition()
	return self
end

-- Which option row (if any) is under the mouse. Row rectangles are recorded
-- in drawOptions, in virtual screen coordinates.
function MenuPanel:rowUnderMouse()
	if not self.rows then
		return nil
	end
	local mx, my = Screen.toVirtual(love.mouse.getPosition())
	for i, r in ipairs(self.rows) do
		if mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h then
			return i
		end
	end
end

local handCursor
local function setHandCursor(on)
	if handCursor == nil then
		local ok, cursor = pcall(love.mouse.getSystemCursor, "hand")
		handCursor = ok and cursor or false
	end
	if handCursor then
		love.mouse.setCursor(on and handCursor or nil)
	end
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

	-- mouse: hovering selects, clicking chooses
	local hovered = self:rowUnderMouse()
	local mx, my = love.mouse.getPosition()
	if mx ~= self.mouseX or my ~= self.mouseY then
		self.mouseX, self.mouseY = mx, my
		if hovered and hovered ~= self.selected then
			self.selected = hovered
			Audio.play("tick")
		end
	end
	setHandCursor(hovered ~= nil)
	if input:pressed("click") and hovered then
		self.selected = hovered
		setHandCursor(false)
		Audio.play("select")
		return self.options[hovered]
	end

	if input:pressed("select") then
		setHandCursor(false)
		Audio.play("select")
		return self.options[self.selected]
	end
	for i, opt in ipairs(self.options) do
		if opt.keys and input:pressed("option" .. i) then
			setHandCursor(false)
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
	local titleH = 88
	local subtitleH = spec.subtitle and 34 or 0
	local optionsH = #self.options * (ROW_H + ROW_GAP)
	local footerH = #footer > 0 and (18 + #footer * 21) or 0
	local panelH = titleH + subtitleH + optionsH + footerH + 24
	local px, py = (W - PANEL_W) / 2, (H - panelH) / 2

	color(Constants.COLORS.ENTITY.BLUE0)
	love.graphics.rectangle("fill", px, py, PANEL_W, panelH, 12)
	color(spec.titleColor or Constants.COLORS.ENTITY.BLUE2)
	love.graphics.setLineWidth(3)
	love.graphics.rectangle("line", px, py, PANEL_W, panelH, 12)

	love.graphics.setFont(fonts.title)
	color(spec.titleColor or Constants.COLORS.ENTITY.WHITE)
	love.graphics.printf(spec.title, px, py + 22, PANEL_W, "center")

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
		y = y + 18
		color(Constants.COLORS.ENTITY.BLUE2, 0.5)
		love.graphics.setLineWidth(1)
		love.graphics.line(px + 32, y - 9, px + PANEL_W - 32, y - 9)
		color(Constants.COLORS.ENTITY.BLUE3, 0.85)
		for i, line in ipairs(footer) do
			love.graphics.printf(line, px, y + (i - 1) * 21, PANEL_W, "center")
		end
	end
	love.graphics.setLineWidth(1)
end

-- Draw just the option rows (no panel), top-left corner at x, y.
function MenuPanel:drawOptions(rowX, y)
	love.graphics.setFont(fonts.option)
	self.rows = {}
	for i, opt in ipairs(self.options) do
		local ry = y + (i - 1) * (ROW_H + ROW_GAP)
		self.rows[i] = { x = rowX, y = ry, w = ROW_W, h = ROW_H }
		local active = i == self.selected
		if active then
			color(Constants.COLORS.ENTITY.RED1, 0.2 + 0.08 * math.sin(self.time * 5))
			love.graphics.rectangle("fill", rowX, ry, ROW_W, ROW_H, 8)
			color(Constants.COLORS.ENTITY.RED1)
			love.graphics.setLineWidth(2)
			love.graphics.rectangle("line", rowX, ry, ROW_W, ROW_H, 8)
			love.graphics.polygon("fill", rowX + 14, ry + ROW_H / 2 - 7, rowX + 14, ry + ROW_H / 2 + 7, rowX + 23, ry + ROW_H / 2)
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
