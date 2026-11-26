return {
	name = "Dark",
	hint = "You only see what has your attention. Shift to look through its eyes.",
	shifts = 2,
	steerTurns = 2,
	fog = 2,
	tutorial = {
		{
			focus = "player",
			wait = "enter",
			text = "In the dark you only see near whoever you control. SHIFT to see through the monster's eyes and move it out of your way.",
		},
	},
	-- stylua: ignore start
	map = {
		"##########",
		"#M....#..#",
		"#..#.....#",
		"#.##.....#",
		"#P#.#..#E#",
		"#..#.#.###",
		"#.#..^#..#",
		"##..#^##.#",
		"##########",
	},
	-- stylua: ignore end
}
