local GameState = require("lib.hump.gamestate")
Signal = require("lib.hump.signal")

local menu = require("src.states.menu")
local play = require("src.states.play")
local pause = require("src.states.pause")
local gameover = require("src.states.gameover")
local win = require("src.states.win")
local levels = require("src.levels")
local Audio = require("src.audio")
local Screen = require("src.screen")

local helpers = require("src.utils.helpers")
local constants = require("src.utils.constants")

function love.load()
	love.graphics.setDefaultFilter("nearest", "nearest")
	Audio.load()
	Screen.init()

	GameState.registerEvents()
	GameState.switch(menu)

	Signal.register("start", function(level)
		play.levelIndex = level or 1
		GameState.switch(play)
	end)
	Signal.register("pause", function()
		GameState.push(pause)
	end)
	Signal.register("unpause", function()
		GameState.pop()
	end)
	Signal.register("gameover", function(outcome)
		GameState.push(gameover, outcome)
	end)
	Signal.register("win", function(outcome, isLastLevel)
		play.cleared[play.levelIndex] = true
		GameState.push(win, outcome, isLastLevel)
	end)
	Signal.register("restart", function()
		GameState.pop()
		play:loadLevel(play.levelIndex)
	end)
	Signal.register("tomenu", function()
		GameState.pop()
		GameState.switch(menu)
	end)
	Signal.register("nextlevel", function()
		GameState.pop()
		if play.levelIndex < #levels then
			play:loadLevel(play.levelIndex + 1)
		else
			GameState.switch(menu)
		end
	end)

	-- draw every game state at a fixed 1024x768, scaled to fit the window
	local drawStates = love.draw
	love.draw = function()
		Screen.draw(drawStates)
	end
end
