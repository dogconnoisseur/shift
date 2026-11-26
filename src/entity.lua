local Constants = require("src.utils.constants")

local Entity = {}
Entity.__index = Entity

function Entity.new(self, name, sprite, initialState)
	local instance = setmetatable({}, self)

	instance.name = name
	instance.sight = nil
	instance.x, instance.y = 0, 0
	if sprite then
		instance.sprite = sprite
	end
	if initialState then
		instance.state = initialState
	end
	instance.currentFrame = 1
	instance.animTimer = 0
	instance.frameDuration = 0.5

	instance:applyStateSprite()

	instance.facing = Constants.ENTITY_DIRECTION_IDS.DOWN

	return instance
end

function Entity:setState(newState)
	if self.state == newState then
		return
	end

	self.state = newState
	self:applyStateSprite()
end

-- Snap to a pixel position (cell center).
function Entity:placeAt(x, y)
	self.x, self.y = x, y
	self.tween = nil
end

-- Slide to a pixel position over `duration` seconds.
function Entity:moveTo(x, y, duration)
	self.tween = { fromX = self.x, fromY = self.y, toX = x, toY = y, t = 0, d = duration }
end

function Entity:isMoving()
	return self.tween ~= nil
end

function Entity:update(dt)
	if self.tween then
		local tw = self.tween
		tw.t = tw.t + dt
		local k = math.min(1, tw.t / tw.d)
		k = 1 - (1 - k) * (1 - k) -- ease out
		self.x = tw.fromX + (tw.toX - tw.fromX) * k
		self.y = tw.fromY + (tw.toY - tw.fromY) * k
		if tw.t >= tw.d then
			self.tween = nil
		end
	end

	self.animTimer = self.animTimer + dt
	if self.animTimer >= self.frameDuration then
		self.animTimer = self.animTimer - self.frameDuration
		self.currentFrame = self.currentFrame + 1
		if self.currentFrame > #self.quads[self.facing] then
			self.currentFrame = 1
		end
	end
end

function Entity:draw(x, y)
	x, y = x or self.x, y or self.y
	local b = self.brightness or 1
	love.graphics.setColor(b, b, b, 1)
	if self.currentFrame > #self.quads[self.facing] then
		self.currentFrame = 1
	end
	local _, _, qWidth, qHeight = self.quads[self.facing][self.currentFrame]:getViewport()

	love.graphics.draw(
		self.spriteSheet,
		self.quads[self.facing][self.currentFrame],
		x,
		y,
		0,
		1,
		1,
		qWidth / 2,
		qHeight / 2
	)
end

function Entity:setFacing(d)
	self.facing = d
end

function Entity:getStateSprite()
	return self.sprite[self.state]
end

function Entity:applyStateSprite()
	local currentStateSprite = self:getStateSprite()
	if currentStateSprite then
		self.spriteSheet = currentStateSprite.spriteSheet
		self.quads = currentStateSprite.quads
	end
end

function Entity:__tostring()
	return self.name
end

return Entity
