local Constants = require("src.utils.constants")
local Screen = require("src.screen")
local Helpers = require("src.utils.helpers")
local MenuPanel = require("src.ui.menu_panel")
local drawBracket = require("src.ui.bracket")
local Player = require("src.entities.player")
local Monster = require("src.entities.monster")
local levels = require("src.levels")

local menu = {}

local ATTENTION_TIME = 1.3 -- seconds before the bracket hops to the other one
local DEMO_CELLS = 7
local DEMO_SCALE = 5
local CELL = Constants.CELL_DIMENSIONS.WIDTH

local function color(hex, alpha)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, alpha or 1)
end

function menu:enter()
	self.time = 0
	self.attention = "player"
	self.attentionTimer = ATTENTION_TIME
	self.flash = 0

	if not self.titleFont then
		self.titleFont = love.graphics.newFont(64)
		self.tagFont = love.graphics.newFont(22)
		self.smallFont = love.graphics.newFont(16)
		self.labelFont = love.graphics.newFont(14)
	end

	-- reuse the game's sprites for the demo strip
	local play = require("src.states.play")
	play:loadAssets()
	self.assets = play.assets
	self.player = Player:new(play.assets.player)
	self.monster = Monster:new(play.assets.monster)
	self.player:setFacing(Constants.ENTITY_DIRECTION_IDS.RIGHT)
	self.monster:setFacing(Constants.ENTITY_DIRECTION_IDS.LEFT)
	self.player:placeAt(1.5 * CELL, CELL / 2)
	self.monster:placeAt((DEMO_CELLS - 1.5) * CELL, CELL / 2)
	self.bracketX = self.player.x

	self:showMain()
end

function menu:showMain()
	self.screen = "main"
	local options = {
		{ label = "Play", action = "play" },
		{ label = "Select level", action = "levels" },
	}
	-- quitting does nothing in a browser build
	if love.system.getOS() ~= "Web" then
		options[#options + 1] = { label = "Quit", action = "quit" }
	end
	self.panel = MenuPanel.new(options)
end

function menu:showLevels()
	self.screen = "levels"
	local cleared = require("src.states.play").cleared
	local options = {}
	for i, def in ipairs(levels) do
		options[#options + 1] = {
			label = ("%d. %s"):format(i, def.name),
			hint = cleared[i] and "cleared" or nil,
			hintColor = Constants.COLORS.ENTITY.BLUE2,
			action = "start",
			level = i,
		}
	end
	options[#options + 1] = { label = "Back", hint = "esc", keys = { "key:escape" }, action = "back" }
	self.panel = MenuPanel.new(options)
end

function menu:update(dt)
	self.time = self.time + dt
	self.flash = math.max(0, self.flash - dt)
	self.player:update(dt)
	self.monster:update(dt)

	-- the attention bracket hops between the two, like the game's SHIFT
	self.attentionTimer = self.attentionTimer - dt
	if self.attentionTimer <= 0 then
		self.attentionTimer = ATTENTION_TIME
		self.attention = self.attention == "player" and "monster" or "player"
		self.flash = 0.3
	end
	local target = self.attention == "player" and self.player.x or self.monster.x
	self.bracketX = self.bracketX + (target - self.bracketX) * math.min(1, dt * 14)

	local chosen = self.panel:update(dt)
	if not chosen then
		return
	end
	if chosen.action == "play" then
		Signal.emit("start", 1)
	elseif chosen.action == "start" then
		Signal.emit("start", chosen.level)
	elseif chosen.action == "levels" then
		self:showLevels()
	elseif chosen.action == "back" then
		self:showMain()
	elseif chosen.action == "quit" then
		love.event.quit()
	end
end

function menu:drawDemo(cx, y)
	local stripW = DEMO_CELLS * CELL * DEMO_SCALE
	love.graphics.push()
	love.graphics.translate(cx - stripW / 2, y)
	love.graphics.scale(DEMO_SCALE, DEMO_SCALE)

	for i = 0, DEMO_CELLS - 1 do
		if i % 2 == 0 then
			color(Constants.COLORS.BACKGROUND.DARK)
		else
			color(Constants.COLORS.BACKGROUND.LIGHT)
		end
		love.graphics.rectangle("fill", i * CELL, 0, CELL, CELL)
	end

	-- the monster's "next step" mark, like in the game
	color(Constants.COLORS.ENTITY.RED1, 0.35 + 0.2 * math.sin(self.time * 6))
	love.graphics.rectangle("fill", self.monster.x - CELL * 1.5, 0, CELL, CELL)

	local onPlayer = self.attention == "player"
	self.player.brightness = onPlayer and 1 or 0.85
	self.monster.brightness = onPlayer and 0.85 or 1
	self.player:draw()
	self.monster:draw()

	drawBracket(
		self.bracketX,
		CELL / 2,
		onPlayer and Constants.COLORS.ENTITY.BLUE2 or Constants.COLORS.ENTITY.RED1,
		1 + 0.06 * math.sin(self.time * 5)
	)
	love.graphics.pop()

	-- labels under the two characters
	love.graphics.setFont(self.labelFont)
	local function label(text, x, active, hex)
		color(hex, active and 1 or 0.4)
		love.graphics.printf(text, cx - stripW / 2 + x * DEMO_SCALE - 60, y + CELL * DEMO_SCALE + 8, 120, "center")
	end
	label("YOU", self.player.x, self.attention == "player", Constants.COLORS.ENTITY.BLUE2)
	label("MONSTER", self.monster.x, self.attention == "monster", Constants.COLORS.ENTITY.RED1)
end

-- Title: the word CONTROL followed by a SHIFT keycap (SHIFT is the real key
-- you press in the game). The key side takes the colour of whoever has
-- attention, and the key presses down on every shift.
function menu:drawTitle(W, y, accent)
	local font = self.titleFont
	love.graphics.setFont(font)
	local word, key = "CONTROL", "SHIFT"
	local padX, keyH, depth, gap = 30, 104, 12, 28

	local wordW = font:getWidth(word)
	local keyW = font:getWidth(key) + padX * 2
	local x = (W - (wordW + gap + keyW)) / 2
	local textY = y + (keyH - font:getHeight()) / 2

	-- the word, with a shadow in the attention colour
	color(accent, 0.8)
	love.graphics.print(word, x + 4, textY + 4)
	color(Constants.COLORS.ENTITY.WHITE)
	love.graphics.print(word, x, textY)
	x = x + wordW + gap

	-- the SHIFT key
	local off = self.flash > 0 and depth - 3 or 0
	color(accent)
	love.graphics.rectangle("fill", x, y + depth, keyW, keyH, 14)
	color(Constants.COLORS.ENTITY.WHITE)
	love.graphics.rectangle("fill", x, y + off, keyW, keyH, 14)
	color(Constants.COLORS.ENTITY.BLUE0)
	love.graphics.printf(key, x, textY + off, keyW, "center")
end

function menu:draw()
	local W, H = Screen.W, Screen.H
	local accent = self.attention == "player" and Constants.COLORS.ENTITY.BLUE2 or Constants.COLORS.ENTITY.RED1

	color(Constants.COLORS.ENTITY.BLUE0)
	love.graphics.rectangle("fill", 0, 0, W, H)

	-- flash of the frame each time attention shifts
	if self.flash > 0 then
		color(accent, self.flash * 2.5)
		love.graphics.setLineWidth(8)
		love.graphics.rectangle("line", 4, 4, W - 8, H - 8)
		love.graphics.setLineWidth(1)
	end

	self:drawTitle(W, 56, accent)

	love.graphics.setFont(self.tagFont)
	color(Constants.COLORS.ENTITY.BLUE3)
	love.graphics.printf("Shift control. Outwit the monster.", 0, 200, W, "center")

	if self.screen == "main" then
		self:drawDemo(W / 2, 260)
		self.panel:drawOptions((W - MenuPanel.ROW_W) / 2, 440)
	else
		love.graphics.setFont(self.tagFont)
		color(Constants.COLORS.ENTITY.WHITE)
		love.graphics.printf("SELECT LEVEL", 0, 260, W, "center")
		self.panel:drawOptions((W - MenuPanel.ROW_W) / 2, 310)
	end

	love.graphics.setFont(self.smallFont)
	color(Constants.COLORS.ENTITY.WHITE, 0.45)
	love.graphics.printf("arrows to choose    enter to select", 0, H - 40, W, "center")
end

return menu
