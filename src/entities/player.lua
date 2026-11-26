local Entity = require("src.entity")
local Constants = require("src.utils.constants")

-- The player's flee AI (used while you steer the monster) lives in
-- src/rules.lua (Rules.playerIntent).
local Player = {}
Player.__index = Player
setmetatable(Player, Entity)

function Player:new(sprite)
	return Entity.new(self, Constants.ENTITIES.PLAYER, sprite, Constants.PLAYER_STATES.IDLE)
end

return Player
