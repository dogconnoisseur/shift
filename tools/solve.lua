-- Level checker: run from the project root with `luajit tools/solve.lua`.
-- For every level prints the shortest winning solution, and whether the level
-- can also be beaten with fewer shifts than it gives you.
package.path = "./?.lua;./?/init.lua;" .. package.path

local Rules = require("src.rules")
local levels = require("src.levels")

local ok = true
for n, def in ipairs(levels) do
	local L = Rules.newLevel(def)
	local path, outcome = Rules.solve(L)
	io.write(string.format("level %d %-22s ", n, '"' .. L.name .. '"'))
	if not path then
		ok = false
		print("UNSOLVABLE")
	else
		io.write(string.format("%2d moves (%s): %s", #path, outcome, table.concat(path, " ")))
		for k = 0, L.shifts - 1 do
			local easier = Rules.solve(L, { maxShifts = k })
			if easier then
				io.write(string.format("  [only needs %d shifts: %d moves]", k, #easier))
				break
			end
		end
		print()
	end
end
os.exit(ok and 0 or 1)
