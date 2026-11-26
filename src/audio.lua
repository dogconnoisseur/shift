-- Sound effects, synthesized at startup (no audio files needed).
-- Usage: Audio.play("step")
local Audio = { muted = false, sounds = {} }

local RATE = 44100
local VOLUME = 0.7 -- master volume
local TAU = math.pi * 2

local function square(phase)
	return (phase % 1) < 0.5 and 1 or -1
end

local function triangle(phase)
	local p = phase % 1
	return p < 0.5 and (4 * p - 1) or (3 - 4 * p)
end

local function sine(phase)
	return math.sin(phase * TAU)
end

local function noise()
	return love.math.random() * 2 - 1
end

-- Build a sound from a list of segments played back to back.
-- Each segment: { dur, from, to (Hz, sliding), wave, vol, noise (0..1 mix) }
local function synth(segments)
	local total = 0
	for _, seg in ipairs(segments) do
		total = total + seg.dur
	end
	local n = math.floor(total * RATE)
	local data = love.sound.newSoundData(n, RATE, 16, 1)

	local i, phase = 0, 0
	for _, seg in ipairs(segments) do
		local count = math.floor(seg.dur * RATE)
		local wave = seg.wave or square
		local to = seg.to or seg.from
		for j = 0, count - 1 do
			if i >= n then
				break
			end
			local k = j / count -- 0..1 through this segment
			local freq = seg.from + (to - seg.from) * k
			phase = phase + freq / RATE
			local sample = wave(phase) * (1 - (seg.noise or 0)) + noise() * (seg.noise or 0)
			-- short attack, exponential-ish decay
			local env = math.min(1, j / (RATE * 0.004)) * (1 - k) ^ (seg.decay or 1.5)
			data:setSample(i, sample * env * (seg.vol or 0.3))
			i = i + 1
		end
	end
	return love.audio.newSource(data, "static")
end

local function arpeggio(notes, dur, wave, vol)
	local segs = {}
	for _, f in ipairs(notes) do
		segs[#segs + 1] = { dur = dur, from = f, wave = wave, vol = vol, decay = 0.6 }
	end
	return segs
end

function Audio.load()
	local s = Audio.sounds
	-- moves
	s.step = synth({ { dur = 0.045, from = 300, to = 230, wave = sine, vol = 0.2, decay = 3 } })
	s.monster = synth({ { dur = 0.08, from = 120, to = 85, wave = triangle, vol = 0.28, noise = 0.12, decay = 2.5 } })
	s.wait = synth({ { dur = 0.04, from = 330, wave = triangle, vol = 0.25 } })
	s.bump = synth({ { dur = 0.08, from = 110, to = 80, vol = 0.22, noise = 0.15 } })
	-- shifting control
	s.shift = synth({ { dur = 0.2, from = 280, to = 980, vol = 0.18, decay = 0.8 } })
	s.unshift = synth({ { dur = 0.2, from = 980, to = 280, vol = 0.18, decay = 0.8 } })
	-- outcomes
	s.spike = synth({ { dur = 0.25, from = 220, to = 60, vol = 0.3, noise = 0.7 } })
	s.caught = synth({ { dur = 0.5, from = 420, to = 70, vol = 0.25, decay = 0.9 } })
	s.win = synth(arpeggio({ 523, 659, 784, 1047 }, 0.09, square, 0.18))
	-- menus
	s.tick = synth({ { dur = 0.03, from = 880, wave = triangle, vol = 0.2 } })
	s.select = synth({ { dur = 0.05, from = 660, vol = 0.15 }, { dur = 0.08, from = 990, vol = 0.15 } })

	love.audio.setVolume(Audio.muted and 0 or VOLUME)
end

-- Sounds that play constantly get a small random pitch change each time so
-- they don't sound like the same beep over and over.
local PITCH_VARIATION = { step = 0.08, monster = 0.06, wait = 0.05 }

function Audio.play(name)
	local src = Audio.sounds[name]
	if Audio.muted or not src then
		return
	end
	local vary = PITCH_VARIATION[name]
	if vary then
		src:setPitch(1 + (love.math.random() * 2 - 1) * vary)
	end
	src:stop()
	src:play()
end

-- Mute by turning the master volume down rather than with love.audio.stop():
-- stopping every source at once crashes the browser build (love.js bug
-- "src.bufQueue is undefined"), freezing the game.
function Audio.setMuted(muted)
	Audio.muted = muted
	love.audio.setVolume(muted and 0 or VOLUME)
end

return Audio
