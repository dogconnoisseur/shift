return {
	name = "Around",
	hint = "It always steps toward you. Lead it around the pillars. Space waits a turn.",
	shifts = 0,
	tutorial = {
		{
			focus = "intent",
			wait = "enter",
			text = "The monster always steps toward you. Lead it around the pillars to get past it. Space waits one turn without moving.",
		},
	},
	-- stylua: ignore start
	map = {
		"#########",
		"#P......#",
		"#.##.##.#",
		"#.##M##.#",
		"#.......#",
		"####E####",
	},
	-- stylua: ignore end
}
