return {
	name = "Run",
	hint = "Arrows move. Reach the exit. The red mark is where the monster steps next.",
	shifts = 0,
	tutorial = {
		{ focus = "player", wait = "enter", text = "This is you." },
		{ focus = "monster", wait = "enter", text = "This is the monster. Every time you move, it moves too." },
		{
			focus = "intent",
			wait = "enter",
			text = "The red square is where the monster will step next. If you are standing there after your move, it gets you.",
		},
		{ focus = "exit", wait = "enter", text = "Reach the door to escape. Move with the arrow keys or WASD." },
	},
	-- stylua: ignore start
	map = {
		"#########",
		"#.......#",
		"#.P...#E#",
		"#.....#.#",
		"#M......#",
		"#########",
	},
	-- stylua: ignore end
}
