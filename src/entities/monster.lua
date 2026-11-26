local Entity = require("src.entity")
local Constants = require("src.utils.constants")

-- The monster's chase AI lives in src/rules.lua (Rules.monsterIntent).
local Monster = {}
Monster.__index = Monster
setmetatable(Monster, Entity)

function Monster:new(sprite)
	return Entity.new(self, Constants.ENTITIES.MONSTER, sprite, Constants.MONSTER_STATES.IDLE)
end

return Monster
