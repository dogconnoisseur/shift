local menu = {}

local input
function menu:enter()
  local baton = require("lib.baton")

  input = baton.new({
    controls = {
      start = { "key:return", "button:a" },
    },
    joystick = love.joystick.getJoysticks()[1],
  })
end

function menu:update(dt)
  input:update()
  if input:released("start") then
    Signal.emit("start")
  end
end

function menu:draw()
  local W, H = love.graphics.getWidth(), love.graphics.getHeight()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf("SHIFT", 0, H / 2 - 60, W, "center")
  love.graphics.printf("guide the player out, or shift your attention", 0, H / 2 - 20, W, "center")
  love.graphics.printf("and walk the monster into the spikes", 0, H / 2, W, "center")
  love.graphics.setColor(1, 1, 1, 0.7)
  love.graphics.printf("press enter to start", 0, H / 2 + 50, W, "center")
end

return menu
