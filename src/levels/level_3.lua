return {
	name = "Shift",
	hint = "Press SHIFT to control the monster for 2 moves. Walk it onto the spikes.",
	shifts = 1,
	steerTurns = 2,
	tutorial = {
		{
			focus = "shifts",
			wait = "enter",
			text = "This is a SHIFT. Using one moves your control to the monster for 2 moves. You only get a few, so use them carefully.",
		},
		{
			focus = "spikes",
			wait = "enter",
			text = "Spikes kill whatever steps on them, including you. The monster will never walk onto them by itself, but you can make it.",
		},
		{ focus = "monster", wait = "shift", text = "Press SHIFT to take control of the monster." },
		{
			focus = "intent",
			wait = "enter",
			text = "You are the monster now. While you control it, the player moves on its own: the blue square shows where it goes next.",
		},
		{ focus = "spikes", wait = "play", text = "Walk the monster down onto the spikes." },
	},
	-- stylua: ignore start
	map = {
		"##########",
		"#P.....M.E",
		"#######^##",
		"##########",
	},
	-- stylua: ignore end
}
