-- Pure game rules: no love.* calls, so this can be required from a plain Lua
-- script (see tools/solve.lua) to verify levels are solvable.
--
-- Turn structure:
--   * One entity is CONTROLLED by you, the other is driven by AI.
--   * At the start of every turn the AI commits to its next cell (its "intent")
--     and that intent is shown on screen.
--   * You move (or wait), then the AI executes its intent.
--   * SHIFT spends a charge to steer the monster for `steerTurns` turns while
--     the player AI flees on its own. Pressing SHIFT again ends it early.
--
-- Outcomes: monster on spikes -> win, player on exit -> win,
--           monster reaches player -> lose, player on spikes -> lose.

local Rules = {}

Rules.TILE = { FLOOR = 0, WALL = 3, TRAP = 4, EXIT = 5 }
Rules.MODE = { PLAYER = "player", STEER = "steer" }
Rules.DIRS = {
	up = { 0, -1 },
	right = { 1, 0 },
	down = { 0, 1 },
	left = { -1, 0 },
}
Rules.DIR_ORDER = { "up", "right", "down", "left" }

local INF = math.huge
local unpack = unpack or table.unpack

-- Parse a level definition (rows of characters) into a static level table.
--   .  floor    #  wall    ^  spikes    E  exit
--   P  player   M  monster
function Rules.newLevel(def)
	local L = {
		name = def.name or "",
		hint = def.hint,
		width = #def.map[1],
		height = #def.map,
		tiles = {},
		shifts = def.shifts or 0,
		steerTurns = def.steerTurns or 3,
		fog = def.fog,
	}
	for y, row in ipairs(def.map) do
		assert(#row == L.width, "level row " .. y .. " has wrong width")
		for x = 1, #row do
			local c = row:sub(x, x)
			local i = (y - 1) * L.width + x
			local tile = Rules.TILE.FLOOR
			if c == "#" then
				tile = Rules.TILE.WALL
			elseif c == "^" then
				tile = Rules.TILE.TRAP
			elseif c == "E" then
				tile = Rules.TILE.EXIT
				L.exit = i
			elseif c == "P" then
				L.playerStart = i
			elseif c == "M" then
				L.monsterStart = i
			end
			L.tiles[i] = tile
		end
	end
	assert(L.playerStart and L.monsterStart, "level needs P and M")
	return L
end

function Rules.toXY(L, i)
	return (i - 1) % L.width + 1, math.floor((i - 1) / L.width) + 1
end

function Rules.toIndex(L, x, y)
	return (y - 1) * L.width + x
end

-- The cell one step from i in direction dir, or nil if off-grid or a wall.
function Rules.neighbor(L, i, dir)
	local x, y = Rules.toXY(L, i)
	local d = Rules.DIRS[dir]
	local nx, ny = x + d[1], y + d[2]
	if nx < 1 or nx > L.width or ny < 1 or ny > L.height then
		return nil
	end
	local n = Rules.toIndex(L, nx, ny)
	if L.tiles[n] == Rules.TILE.WALL then
		return nil
	end
	return n
end

-- Breadth-first step distances from `from`, never entering walls or spikes.
local function bfs(L, from)
	local dist = { [from] = 0 }
	local queue, head = { from }, 1
	while queue[head] do
		local cur = queue[head]
		head = head + 1
		for _, dir in ipairs(Rules.DIR_ORDER) do
			local n = Rules.neighbor(L, cur, dir)
			if n and not dist[n] and L.tiles[n] ~= Rules.TILE.TRAP then
				dist[n] = dist[cur] + 1
				queue[#queue + 1] = n
			end
		end
	end
	return dist
end
Rules.bfs = bfs

-- Monster AI: step to the neighbour closest to the player, avoiding spikes.
-- Ties are broken by DIR_ORDER so behaviour is fully deterministic.
function Rules.monsterIntent(L, s)
	local dist = bfs(L, s.p)
	local best, bestD = s.m, dist[s.m] or INF
	for _, dir in ipairs(Rules.DIR_ORDER) do
		local n = Rules.neighbor(L, s.m, dir)
		if n and L.tiles[n] ~= Rules.TILE.TRAP then
			local d = dist[n] or INF
			if d < bestD then
				best, bestD = n, d
			end
		end
	end
	return best
end

-- Player AI: step to the cell furthest from the monster (staying put is an
-- option), never onto spikes or the monster. Ties go toward the exit.
function Rules.playerIntent(L, s)
	local fromMonster = bfs(L, s.m)
	local toExit = L.exit and bfs(L, L.exit) or {}
	local function score(c)
		return fromMonster[c] or INF, toExit[c] or INF
	end
	local best = s.p
	local bestA, bestB = score(s.p)
	for _, dir in ipairs(Rules.DIR_ORDER) do
		local n = Rules.neighbor(L, s.p, dir)
		if n and n ~= s.m and L.tiles[n] ~= Rules.TILE.TRAP then
			local a, b = score(n)
			if a > bestA or (a == bestA and b < bestB) then
				best, bestA, bestB = n, a, b
			end
		end
	end
	return best
end

-- Which entity the AI is driving this turn, and where it will go.
function Rules.refreshIntent(L, s)
	if s.mode == Rules.MODE.PLAYER then
		s.intentWho, s.intent = "monster", Rules.monsterIntent(L, s)
	else
		s.intentWho, s.intent = "player", Rules.playerIntent(L, s)
	end
end

function Rules.newState(L)
	local s = {
		p = L.playerStart,
		m = L.monsterStart,
		mode = Rules.MODE.PLAYER,
		shifts = L.shifts,
		steer = 0,
		turns = 0,
		outcome = nil,
	}
	Rules.refreshIntent(L, s)
	return s
end

function Rules.copy(s)
	local c = {}
	for k, v in pairs(s) do
		c[k] = v
	end
	return c
end

local function resolve(L, s)
	if s.p == s.m then
		s.outcome = "caught"
	elseif L.tiles[s.m] == Rules.TILE.TRAP then
		s.outcome = "monster_spiked"
	elseif L.tiles[s.p] == Rules.TILE.TRAP then
		s.outcome = "player_spiked"
	elseif s.p == L.exit then
		s.outcome = "escaped"
	end
	return s.outcome
end

function Rules.isWin(outcome)
	return outcome == "monster_spiked" or outcome == "escaped"
end

-- Apply one action ("up"/"right"/"down"/"left"/"wait"/"shift").
-- Returns the new state and an ordered list of events for animation,
-- or nil if the action is not allowed (no turn passes).
function Rules.step(L, s, action)
	if s.outcome then
		return nil
	end
	s = Rules.copy(s)
	local events = {}

	if action == "shift" then
		if s.mode == Rules.MODE.PLAYER then
			if s.shifts <= 0 then
				return nil
			end
			s.shifts = s.shifts - 1
			s.mode = Rules.MODE.STEER
			s.steer = L.steerTurns
		else
			s.mode = Rules.MODE.PLAYER
			s.steer = 0
		end
		events[#events + 1] = { type = "shift", mode = s.mode }
		Rules.refreshIntent(L, s)
		return s, events
	end

	local controlledKey = s.mode == Rules.MODE.PLAYER and "p" or "m"
	local aiKey = controlledKey == "p" and "m" or "p"
	local function who(key)
		return key == "p" and "player" or "monster"
	end

	-- 1. Your move.
	local from = s[controlledKey]
	local target = from
	if action ~= "wait" then
		target = Rules.neighbor(L, from, action)
		if not target then
			return nil
		end
	end
	s[controlledKey] = target
	events[#events + 1] = { type = "move", who = who(controlledKey), from = from, to = target, dir = action }
	s.turns = s.turns + 1

	-- 2. The AI executes the intent it committed to before your move.
	if not resolve(L, s) then
		local aiFrom = s[aiKey]
		s[aiKey] = s.intent
		events[#events + 1] = { type = "move", who = who(aiKey), from = aiFrom, to = s.intent }
		resolve(L, s)
	end

	-- 3. Count down steering.
	if not s.outcome and s.mode == Rules.MODE.STEER then
		s.steer = s.steer - 1
		if s.steer <= 0 then
			s.mode = Rules.MODE.PLAYER
			events[#events + 1] = { type = "shift", mode = s.mode, auto = true }
		end
	end

	if not s.outcome then
		Rules.refreshIntent(L, s)
	end
	events[#events + 1] = { type = "outcome", outcome = s.outcome }
	return s, events
end

-- Breadth-first search over the whole game state. Returns the shortest list
-- of actions that wins, or nil. Used by tools/solve.lua to check levels.
function Rules.solve(L, opts)
	opts = opts or {}
	local maxShifts = opts.maxShifts or L.shifts
	local actions = { "up", "right", "down", "left", "wait", "shift" }
	local function key(s)
		return table.concat({ s.p, s.m, s.mode, s.shifts, s.steer }, ",")
	end
	local start = Rules.newState(L)
	start.shifts = math.min(start.shifts, maxShifts)
	local seen = { [key(start)] = true }
	local queue, head = { { s = start, path = {} } }, 1
	while queue[head] do
		local node = queue[head]
		head = head + 1
		for _, a in ipairs(actions) do
			local ns = Rules.step(L, node.s, a)
			if ns then
				local path = { unpack(node.path) }
				path[#path + 1] = a
				if Rules.isWin(ns.outcome) then
					return path, ns.outcome
				end
				local k = key(ns)
				if not ns.outcome and not seen[k] then
					seen[k] = true
					queue[#queue + 1] = { s = ns, path = path }
				end
			end
		end
	end
	return nil
end

return Rules
