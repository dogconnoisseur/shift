return {
	name = "Bait",
	hint = "No exit here. It won't step on spikes by itself: lead it close, then shift.",
	shifts = 1,
	steerTurns = 2,
	tutorial = {
		{
			focus = "spikes",
			wait = "enter",
			text = "The monster is too far from the spikes to reach them in 2 moves. Lead it next to them first, then SHIFT.",
		},
	},
	-- stylua: ignore start
	map = {
		"#########",
		"#M......#",
		"#.#####.#",
		"#.#.P.#.#",
		"#...^...#",
		"#########",
	},
	-- stylua: ignore end
}
