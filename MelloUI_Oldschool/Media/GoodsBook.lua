--------------------------------------------------------------------------------
-- MelloUI Oldschool - the goods windows' own pieces on the Book window shell (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_goods.py (docs/plans/windows-sheet3.md): do not edit by hand, run the tool again.
--   sheet, parts_file, parts: the parts' sheet (Media/Goods/<parts_file>.tga; its name carries its content's hash) and
--     its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn width and depth (units), then a
--     band's two ends (px of the file; a standing band's top and foot; a nine's corner; 0 for a round piece): the item
--     card at rest and lit, the money plate, the ring, the trade's divider (standing) and swap medallion, the accepted
--     side's glow (a nine, its middle empty) and tick.
--   share: of a piece's own side (a band's depth) the part the game's own region covers -- the ring's dark inside
--     (ring: the portrait's disc), the money plate's brass box (money); glow_out: units from the glow's outer edge to
--     its bright line (the line on the panel's edge).
--------------------------------------------------------------------------------
local _, ns = ...
ns.GoodsBookData = {
	parts_file = "parts_f796dbc9",
	parts = {
		goods_card_lit = { 131, 196, 413, 296, 141.0053, 50, 15, 24 },
		goods_card_rest = { 2, 325, 284, 425, 141.0053, 50, 15, 24 },
		goods_divider = { 2, 2, 23, 192, 10.5556, 95.1389, 22, 24 },
		goods_glow = { 179, 2, 356, 128, 88.6667, 63.1667, 19, 19 },
		goods_money = { 288, 325, 431, 375, 71.534, 24.932, 20, 20 },
		goods_ring = { 27, 2, 175, 150, 73.9835, 73.9835, 0, 0 },
		goods_swap = { 435, 325, 483, 373, 23.8889, 23.8889, 0, 0 },
		goods_tick = { 2, 429, 34, 461, 15.8203, 15.8203, 0, 0 },
		window_emblem_auction = { 360, 2, 485, 127, 62.6126, 62.6126, 0, 0 },
		window_emblem_bank = { 2, 196, 127, 321, 62.6024, 62.6024, 0, 0 },
	},
	share = {
		glow_out = 2.1667,
		money = 0.9626,
		ring = 0.8146,
	},
	sheet = { 512, 512 },
}
