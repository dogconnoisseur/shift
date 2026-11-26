local Constants = require("src.utils.constants")
local Helpers = require("src.utils.helpers")
local Rules = require("src.rules")
local levels = require("src.levels")
local Player = require("src.entities.player")
local Monster = require("src.entities.monster")
local Map = require("src.map")
local Audio = require("src.audio")

local play = {}
play.levelIndex = 1
play.tutorialSeen = {}
play.cleared = {} -- levels beaten this session, shown in level select

local STEP_TIME = 0.14 -- seconds per animated move
local LABEL_TIME_START = 2 -- "YOU" / "MONSTER" labels at level start...
local LABEL_TIME_SHIFT = 1.5 -- ...and after every shift
local LABEL_FADE = 0.5 -- labels fade out over the last half second
local BRACKET_SPEED = 14 -- how fast the bracket flies to whoever you control
local DIM = 0.85 -- brightness of the character the AI is driving (1 = no dimming)
local DIM_SPEED = 8
local FACING = {
	up = Constants.ENTITY_DIRECTION_IDS.UP,
	down = Constants.ENTITY_DIRECTION_IDS.DOWN,
	left = Constants.ENTITY_DIRECTION_IDS.LEFT,
	right = Constants.ENTITY_DIRECTION_IDS.RIGHT,
}

local input
local player
local monster
local map

local function color(hex, alpha)
	local r, g, b = Helpers.hexToRGB(hex)
	love.graphics.setColor(r, g, b, alpha or 1)
end

function play:loadAssets()
	if self.assets then
		return
	end
	local fw, fh = 16, 16
	local function sheet(path)
		local img = love.graphics.newImage(path)
		return { spriteSheet = img, quads = play.getQuads(fw, fh, img) }
	end
	local function optionalImage(path)
		if love.filesystem.getInfo(path) then
			return love.graphics.newImage(path)
		end
	end
	self.assets = {
		player = {
			[Constants.PLAYER_STATES.IDLE] = sheet("shift-assets/player-idle-Sheet.png"),
			[Constants.PLAYER_STATES.WALKING] = sheet("shift-assets/player-walking-Sheet.png"),
		},
		monster = {
			[Constants.MONSTER_STATES.IDLE] = sheet("shift-assets/monster-idle-Sheet.png"),
		},
		tiles = {
			wall = optionalImage("shift-assets/wall-Sheet.png"),
			door = optionalImage("shift-assets/door-Sheet.png"),
			spikes = optionalImage("shift-assets/spikes-Sheet.png"),
		},
	}
	if love.filesystem.getInfo("shift-assets/monster-walking-Sheet.png") then
		self.assets.monster[Constants.MONSTER_STATES.WALKING] = sheet("shift-assets/monster-walking-Sheet.png")
	end
	self.font = love.graphics.newFont(18)
	self.labelFont = love.graphics.newFont(14)
	self.bigFont = love.graphics.newFont(28)
	self.gridCanvas = love.graphics.newCanvas()
end

function play:enter()
	self:loadAssets()
	input = require("lib.baton").new({
		controls = {
			left = { "key:left", "key:a" },
			right = { "key:right", "key:d" },
			up = { "key:up", "key:w" },
			down = { "key:down", "key:s" },
			wait = { "key:space" },
			shift = { "key:lshift", "key:rshift", "key:e" },
			restart = { "key:r" },
			pause = { "key:escape" },
			confirm = { "key:return", "key:space", "button:a" },
			skip = { "key:tab" },
		},
		joystick = love.joystick.getJoysticks()[1],
	})
	self:loadLevel(self.levelIndex)
end

function play:loadLevel(n)
	self.levelIndex = n
	self.L = Rules.newLevel(levels[n])
	self.s = Rules.newState(self.L)
	self.queue = {}
	self.wait = 0
	self.time = 0
	self.shiftFlash = 0
	self.labelTimer = LABEL_TIME_START
	-- tutorials only play the first time you reach a level, not on restarts
	self.tutorial = not play.tutorialSeen[n] and levels[n].tutorial or nil
	self.tutorialStep = 1
	play.tutorialSeen[n] = true
	-- swallow keys still held from the previous screen (e.g. space on "level clear")
	if input then
		input:update()
	end

	player = Player:new(self.assets.player)
	monster = Monster:new(self.assets.monster)

	map = Map:new()
	map:init(self.L, self.gridCanvas, self.assets.tiles)

	local pc, mc = map.grid:getCellCenter(self.s.p), map.grid:getCellCenter(self.s.m)
	player:placeAt(pc.x, pc.y)
	monster:placeAt(mc.x, mc.y)

	-- who has your attention on screen. Follows the event queue rather than
	-- the rules state, so the bracket moves when you see the shift happen.
	self.viewMode = self.s.mode
	self.bracketX, self.bracketY = player.x, player.y
	player.brightness, monster.brightness = 1, DIM
end

function play:isBusy()
	return #self.queue > 0 or self.wait > 0 or player:isMoving() or monster:isMoving()
end

function play:readAction()
	for _, a in ipairs({ "up", "down", "left", "right", "wait", "shift" }) do
		if input:pressed(a) then
			return a
		end
	end
end

function play:update(dt)
	self.time = self.time + dt
	self.shiftFlash = math.max(0, self.shiftFlash - dt)
	if self:tutorialCurrent() then
		-- keep the labels up for the whole tutorial, then fade after it ends
		self.labelTimer = math.max(self.labelTimer, LABEL_TIME_SHIFT)
	else
		self.labelTimer = math.max(0, self.labelTimer - dt)
	end
	input:update()
	player:update(dt)
	monster:update(dt)
	self:updateAttention(dt)

	if input:pressed("pause") then
		Signal.emit("pause")
		return
	end
	if input:pressed("restart") then
		self:loadLevel(self.levelIndex)
		return
	end

	if self:isBusy() then
		self:runQueue(dt)
		return
	end

	local step = self:tutorialCurrent()
	if step then
		if input:pressed("skip") then
			self.tutorial = nil
			return
		end
		if step.wait == "enter" then
			if input:pressed("confirm") then
				self.tutorialStep = self.tutorialStep + 1
				Audio.play("tick")
			end
			return
		end
	end

	local action = self:readAction()
	-- a tutorial step that asks for a specific key ignores every other key
	if action and step and step.wait ~= "play" and action ~= step.wait then
		action = nil
	end
	if action then
		local ns, events = Rules.step(self.L, self.s, action)
		if ns then
			self.s = ns
			self.queue = events
			if step then
				self.tutorialStep = self.tutorialStep + 1
			end
		else
			-- walked into a wall, or SHIFT with no charges left
			Audio.play("bump")
		end
	end
end

function play:tutorialShowing()
	return self:tutorialCurrent() ~= nil and not self:isBusy()
end

function play:tutorialCurrent()
	return self.tutorial and self.tutorial[self.tutorialStep]
end

-- Screen rectangles for whatever a tutorial step points at.
function play:tutorialRects(focus)
	local W = love.graphics.getWidth()
	local rects = {}
	local function cell(i)
		rects[#rects + 1] = map:cellRect(i)
	end
	local function entity(e)
		rects[#rects + 1] = map:pointRect(e.x, e.y)
	end
	if focus == "player" then
		entity(player)
	elseif focus == "monster" then
		entity(monster)
	elseif focus == "intent" then
		cell(self.s.intent)
	elseif focus == "exit" and self.L.exit then
		cell(self.L.exit)
	elseif focus == "spikes" then
		for i, t in ipairs(self.L.tiles) do
			if t == Rules.TILE.TRAP then
				cell(i)
			end
		end
	elseif focus == "shifts" then
		rects[#rects + 1] = { x = W - 230, y = 12, w = 222, h = 60 }
	end
	return rects
end

-- Name tags under the two characters, shown briefly so you always know who
-- you're controlling. The one you control is bright, the other dim.
function play:drawLabels(steering)
	if self.labelTimer <= 0 then
		return
	end
	local fade = math.min(1, self.labelTimer / LABEL_FADE)
	local focus = steering and self.s.m or self.s.p
	local fx, fy = Rules.toXY(self.L, focus)
	love.graphics.setFont(self.labelFont)
	local textH = self.labelFont:getHeight()

	local function label(text, entity, index, hex, active)
		-- never reveal a character hidden in the fog
		if self.L.fog then
			local x, y = Rules.toXY(self.L, index)
			if math.abs(x - fx) + math.abs(y - fy) > self.L.fog then
				return
			end
		end
		local r = map:pointRect(entity.x, entity.y)
		local w = self.labelFont:getWidth(text) + 14
		local lx = math.floor(r.x + r.w / 2 - w / 2)
		local ly = math.floor(r.y + r.h + 2)
		local alpha = fade * (active and 1 or 0.45)
		color(Constants.COLORS.ENTITY.BLUE0, 0.85 * alpha)
		love.graphics.rectangle("fill", lx, ly, w, textH + 4, 4)
		color(hex, alpha)
		love.graphics.printf(text, lx, ly + 2, w, "center")
	end

	label("YOU", player, self.s.p, Constants.COLORS.ENTITY.BLUE2, not steering)
	label("MONSTER", monster, self.s.m, Constants.COLORS.ENTITY.RED1, steering)
end

function play:drawTutorial()
	if not self:tutorialShowing() then
		return
	end
	local step = self:tutorialCurrent()
	local W, H = love.graphics.getWidth(), love.graphics.getHeight()
	local rects = self:tutorialRects(step.focus)
	local pad = 6

	-- dim everything except the highlighted things
	if step.wait ~= "play" then
		love.graphics.stencil(function()
			for _, r in ipairs(rects) do
				love.graphics.rectangle("fill", r.x - pad, r.y - pad, r.w + pad * 2, r.h + pad * 2, 6)
			end
		end, "replace", 1)
		love.graphics.setStencilTest("equal", 0)
		love.graphics.setColor(0, 0, 0, 0.65)
		love.graphics.rectangle("fill", 0, 0, W, H)
		love.graphics.setStencilTest()
	end

	color(Constants.COLORS.ENTITY.WHITE, 0.6 + 0.4 * math.sin(self.time * 6))
	love.graphics.setLineWidth(3)
	for _, r in ipairs(rects) do
		love.graphics.rectangle("line", r.x - pad, r.y - pad, r.w + pad * 2, r.h + pad * 2, 6)
	end
	love.graphics.setLineWidth(1)

	self:drawLabels(self.s.mode == Rules.MODE.STEER)

	-- text box: away from whatever is highlighted
	local font = self.font
	love.graphics.setFont(font)
	local boxW = 600
	local _, lines = font:getWrap(step.text, boxW - 40)
	local lineH = font:getHeight()
	local boxH = #lines * lineH + 64
	local boxX = (W - boxW) / 2
	local boxY = H - boxH - 90
	local r = rects[1]
	if r and r.y + r.h / 2 > H / 2 then
		boxY = 90
	end

	color(Constants.COLORS.ENTITY.BLUE0, 0.95)
	love.graphics.rectangle("fill", boxX, boxY, boxW, boxH, 8)
	color(Constants.COLORS.ENTITY.BLUE2)
	love.graphics.setLineWidth(2)
	love.graphics.rectangle("line", boxX, boxY, boxW, boxH, 8)
	love.graphics.setLineWidth(1)

	color(Constants.COLORS.ENTITY.WHITE)
	love.graphics.printf(step.text, boxX + 20, boxY + 16, boxW - 40, "left")

	local prompt = ({ enter = "enter to continue", shift = "press SHIFT", play = "your move" })[step.wait]
		or ("press " .. step.wait:upper())
	color(Constants.COLORS.ENTITY.RED1)
	love.graphics.printf(prompt, boxX + 20, boxY + boxH - lineH - 12, boxW - 40, "right")
	color(Constants.COLORS.ENTITY.WHITE, 0.5)
	love.graphics.printf(
		("%d/%d   tab skip"):format(self.tutorialStep, #self.tutorial),
		boxX + 20,
		boxY + boxH - lineH - 12,
		boxW - 40,
		"left"
	)
end

-- Play back the events from Rules.step one at a time so you can see the
-- AI react to your move.
function play:runQueue(dt)
	if self.wait > 0 then
		self.wait = self.wait - dt
		return
	end
	if player:isMoving() or monster:isMoving() then
		return
	end
	player:setState(Constants.PLAYER_STATES.IDLE)
	monster:setState(Constants.MONSTER_STATES.IDLE)

	local ev = table.remove(self.queue, 1)
	if not ev then
		return
	end

	if ev.type == "move" then
		local e = ev.who == "player" and player or monster
		local dir = ev.dir or self:dirBetween(ev.from, ev.to)
		if FACING[dir] then
			e:setFacing(FACING[dir])
		end
		if ev.from ~= ev.to then
			local c = map.grid:getCellCenter(ev.to)
			e:moveTo(c.x, c.y, STEP_TIME)
			e:setState(ev.who == "player" and Constants.PLAYER_STATES.WALKING or Constants.MONSTER_STATES.WALKING)
			Audio.play(ev.who == "player" and "step" or "monster")
		else
			self.wait = STEP_TIME * 0.5
			Audio.play("wait")
		end
	elseif ev.type == "shift" then
		self.shiftFlash = 0.25
		self.viewMode = ev.mode
		self.labelTimer = LABEL_TIME_SHIFT
		Audio.play(ev.mode == Rules.MODE.STEER and "shift" or "unshift")
	elseif ev.type == "outcome" and ev.outcome then
		if ev.outcome == "monster_spiked" or ev.outcome == "player_spiked" then
			Audio.play("spike")
		end
		if Rules.isWin(ev.outcome) then
			Audio.play("win")
			Signal.emit("win", ev.outcome, self.levelIndex == #levels)
		else
			Audio.play("caught")
			Signal.emit("gameover", ev.outcome)
		end
	end
end

-- Slide the bracket toward whoever you control, and slightly dim the other.
function play:updateAttention(dt)
	local steering = self.viewMode == Rules.MODE.STEER
	local focus = steering and monster or player
	local k = math.min(1, dt * BRACKET_SPEED)
	self.bracketX = self.bracketX + (focus.x - self.bracketX) * k
	self.bracketY = self.bracketY + (focus.y - self.bracketY) * k

	local d = math.min(1, dt * DIM_SPEED)
	local pTarget, mTarget = steering and DIM or 1, steering and 1 or DIM
	player.brightness = player.brightness + (pTarget - player.brightness) * d
	monster.brightness = monster.brightness + (mTarget - monster.brightness) * d
end

function play:dirBetween(from, to)
	local fx, fy = Rules.toXY(self.L, from)
	local tx, ty = Rules.toXY(self.L, to)
	if tx > fx then
		return "right"
	elseif tx < fx then
		return "left"
	elseif ty > fy then
		return "down"
	elseif ty < fy then
		return "up"
	end
end

function play:draw()
	local s = self.s
	local steering = s.mode == Rules.MODE.STEER
	local W, H = love.graphics.getWidth(), love.graphics.getHeight()

	color(Constants.COLORS.ENTITY.BLUE0)
	love.graphics.rectangle("fill", 0, 0, W, H)

	map:draw({
		player = player,
		monster = monster,
		state = s,
		time = self.time,
		fog = self.L.fog,
		focusIndex = steering and s.m or s.p,
		bracket = {
			x = self.bracketX,
			y = self.bracketY,
			color = self.viewMode == Rules.MODE.STEER and Constants.COLORS.ENTITY.RED1 or Constants.COLORS.ENTITY.BLUE2,
		},
		showIntent = not self:isBusy(),
	})

	-- during a tutorial the labels are drawn above its dimming instead
	if not self:tutorialShowing() then
		self:drawLabels(steering)
	end

	-- red frame while your attention is on the monster
	if steering or self.shiftFlash > 0 then
		color(Constants.COLORS.ENTITY.RED1, steering and 0.9 or self.shiftFlash * 3)
		love.graphics.setLineWidth(8)
		love.graphics.rectangle("line", 4, 4, W - 8, H - 8)
		love.graphics.setLineWidth(1)
	end

	-- top HUD
	love.graphics.setFont(self.bigFont)
	color(Constants.COLORS.ENTITY.WHITE)
	love.graphics.print(("%d. %s"):format(self.levelIndex, self.L.name), 24, 18)

	local status
	if steering then
		color(Constants.COLORS.ENTITY.RED1)
		status = ("MONSTER: %d %s LEFT"):format(s.steer, s.steer == 1 and "MOVE" or "MOVES")
	else
		color(Constants.COLORS.ENTITY.BLUE3)
		status = "YOU"
	end
	love.graphics.printf(status, 0, 18, W, "center")

	-- shift charges
	love.graphics.setFont(self.font)
	color(Constants.COLORS.ENTITY.WHITE)
	love.graphics.printf("SHIFTS", W - 220, 24, 100, "right")
	if self.L.shifts > 0 then
		color(Constants.COLORS.ENTITY.WHITE, 0.6)
		love.graphics.printf(("%d moves each"):format(self.L.steerTurns), W - 220, 48, 196, "right")
		color(Constants.COLORS.ENTITY.WHITE)
	end
	for i = 1, self.L.shifts do
		if i <= s.shifts then
			color(Constants.COLORS.ENTITY.RED1)
			love.graphics.circle("fill", W - 100 + (i - 1) * 26, 35, 9)
		else
			color(Constants.COLORS.ENTITY.WHITE, 0.4)
			love.graphics.circle("line", W - 100 + (i - 1) * 26, 35, 9)
		end
	end

	-- bottom HUD
	color(Constants.COLORS.ENTITY.BLUE3)
	if self.L.hint then
		love.graphics.printf(self.L.hint, 24, H - 62, W - 48, "center")
	end
	color(Constants.COLORS.ENTITY.WHITE, 0.6)
	love.graphics.printf(
		"arrows/WASD move    space wait    shift control monster    R restart    esc pause",
		24,
		H - 32,
		W - 48,
		"center"
	)

	self:drawTutorial()
end

function play.getQuads(frameWidth, frameHeight, spriteSheet)
	local quads = {}
	local sheetWidth, sheetHeight = spriteSheet:getDimensions()

	local columns = sheetWidth / frameWidth

	for i = 1, columns / 2 do
		quads[i] = {}
		quads[i][1] = love.graphics.newQuad((i - 1) * frameWidth, 16, frameWidth, frameHeight, sheetWidth, sheetHeight)

		quads[i][2] = love.graphics.newQuad((i + 3) * frameWidth, 16, frameWidth, frameHeight, sheetWidth, sheetHeight)
	end
	return quads
end

return play
