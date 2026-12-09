--------------------------------------------------------------------------------
-- MelloUI Oldschool - the mirror timers' plate and fill (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_timers.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   plate, sheet, box: Media/Timers/<plate>.tga, its size, the plate's px (x0, y0, x1, y1); aspect: its width over
--     its height
--   fill: Media/Timers/<fill>.tga, the whole file the fill (light grey: tinted)
--   channel, strip: where the fill runs and where the word sits (x0, y0, x1, y1 as shares of the plate)
--   word: the word's font size as a share of the plate's height (take 1)
--   tint: each timer's fill colour (the game's timer names), take 1's colours over the grey fill
--------------------------------------------------------------------------------
local _, ns = ...
ns.TimersBookData = {
	aspect = 6.0123,
	fill = "fill",
	plate = "plate",
	word = 0.407,
	box = { 0, 0, 463, 77 },
	channel = { 0.0164, 0.1111, 0.9897, 0.4527 },
	sheet = { 512, 128 },
	strip = { 0.0164, 0.4897, 0.9856, 0.9136 },
	tint = {
		BREATH = { 0.1288, 0.6867, 1 },
		DEATH = { 1, 0.8517, 0.0593 },
		EXHAUSTION = { 1, 0.8517, 0.0593 },
		FEIGNDEATH = { 0.5673, 1, 0.0673 },
	},
}
