--------------------------------------------------------------------------------
-- MelloUI Oldschool - the moments' art and numbers (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_moments.py (docs/plans/hud-moments-feed.md): do not edit by hand, run the tool again.
--   banners.quest (Quest Complete, Quest Accepted), banners.level (the level line, a new standing): a banner as
--     Kit.BookMoments lays it -- file, size (px of Media/Moments/<file>.tga), rows (its first and last row), tips (the
--     finials' tips), ends (the left and the right end's px from the tips, kept whole); h, the drawn height in units;
--     in units at that height from the left tip and the top: medal (the medallion's middle), room (where the words
--     may start, and how far in from the right tip they must end), cloth and plate (that band's upper and lower row).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth (px of the file).
--   share: of a piece's own side, what is measured (a medallion's ring, a mark's own size); across: the drawn widths.
--   well: the icon frame's well (feed_frame, feed_ring), in units in from its square's left, top, right and bottom.
--   feed: the feed line's band, Media/Moments/feed_band.tga -- size (the file's px), px (the painting's), w and h
--     (its drawn units), rules (the gold rules' rows, units from its top), solid (where it stands solid: units from
--     its left, and in from its right).
--   ring: the progress ring (MOP1) -- files (Media/Moments/<file>.tga, each the same square: base the ring with its
--     well, dim and lit the ring with the well clear, clamp the brass clamp upright in a square of its own), share
--     (the ring's outer edge across, of the square's side), well (the well across, of the side), wellAt (the well's
--     middle from the square's, right and up, of the side), channel (its inner and outer radius, of the side), clamp
--     (the clamp's square in channel widths), rod (the ribbon's rod, of its piece's height from its top).
--   progress: progress.tga and its pieces (prog_badge, prog_plate, prog_ribbon; emblem_kill, emblem_use,
--     emblem_explore, emblem_loot, emblem_quest: the well's picture where the game gives none), as the parts.
--------------------------------------------------------------------------------
local _, ns = ...
ns.MomentsBookData = {
	across = {
		coin_copper = 18,
		coin_gold = 18,
		coin_silver = 18,
		feed_coins = 46,
		feed_frame = 44,
		feed_ring = 44,
		feed_shield = 42,
		feed_skill = 44,
		feed_xp = 43.5,
		mark_done = 39,
		mark_quest = 44,
		medal_done = 63,
		medal_level = 108,
		medal_quest = 63,
	},
	banners = {
		level = {
			file = "banner_level",
			h = 57.3333,
			cloth = { 8.6, 44.6381 },
			ends = { 116.3048, 113.0285 },
			medal = { 97.4667, 31.7381 },
			plate = { 8.6, 44.6381 },
			room = { 157.8714, 55.081 },
			rows = { 0, 115 },
			size = { 1024, 128 },
			tips = { 3.2762, 846.8952 },
		},
		quest = {
			file = "banner_quest",
			h = 68.2003,
			cloth = { 7.7362, 26.873 },
			ends = { 144.9512, 137.215 },
			medal = { 98.5342, 25.6515 },
			plate = { 30.5375, 55.5782 },
			room = { 140.6759, 63.5179 },
			rows = { 0, 136 },
			size = { 1024, 256 },
			tips = { 3.2573, 835.0977 },
		},
	},
	feed = {
		file = "feed_band",
		h = 49.5407,
		w = 480.0889,
		px = { 960, 99 },
		rules = { 2.6074, 46.6074 },
		size = { 1024, 128 },
		solid = { 64.8593, 66.163 },
	},
	parts = {
		coin_copper = { 224, 326, 262, 364, 19.2414, 19.2414, 0, 0 },
		coin_gold = { 181, 326, 220, 365, 19.308, 19.308, 0, 0 },
		coin_silver = { 266, 326, 304, 364, 19.1096, 19.1096, 0, 0 },
		feed_coins = { 101, 227, 195, 321, 47.1795, 47.1795, 0, 0 },
		feed_frame = { 296, 227, 387, 318, 45.7281, 45.7281, 0, 0 },
		feed_ring = { 391, 227, 482, 318, 45.7281, 45.7281, 0, 0 },
		feed_shield = { 2, 227, 97, 322, 47.5691, 47.5691, 0, 0 },
		feed_skill = { 308, 326, 404, 422, 47.8261, 47.8261, 0, 0 },
		feed_xp = { 2, 326, 91, 415, 44.7429, 44.7429, 0, 0 },
		mark_done = { 95, 326, 177, 408, 40.7666, 40.7666, 0, 0 },
		mark_quest = { 199, 227, 292, 320, 46.6044, 46.6044, 0, 0 },
		medal_done = { 365, 2, 498, 135, 66.4908, 66.4908, 0, 0 },
		medal_level = { 2, 2, 223, 223, 110.4545, 110.4545, 0, 0 },
		medal_quest = { 227, 2, 361, 136, 66.8435, 66.8435, 0, 0 },
	},
	progress = {
		parts = {
			emblem_explore = { 2, 2, 133, 133, 65.5541, 65.5541, 0, 0 },
			emblem_kill = { 137, 2, 268, 133, 65.5541, 65.5541, 0, 0 },
			emblem_loot = { 137, 137, 267, 267, 65.1284, 65.1284, 0, 0 },
			emblem_quest = { 272, 2, 403, 133, 65.4122, 65.4122, 0, 0 },
			emblem_use = { 2, 137, 133, 268, 65.4122, 65.4122, 0, 0 },
			prog_badge = { 152, 375, 198, 421, 23.1381, 23.1381, 0, 0 },
			prog_plate = { 2, 375, 148, 425, 72.8282, 25.2353, 0, 0 },
			prog_ribbon = { 2, 272, 369, 371, 183.6265, 49.6618, 0, 0 },
		},
		sheet = { 512, 512 },
	},
	ring = {
		clamp = 1.8,
		rod = 0.1767,
		share = 0.9371,
		well = 0.709,
		channel = { 0.3652, 0.4361 },
		files = {
			base = "ring_base",
			clamp = "ring_clamp",
			dim = "ring_dim",
			lit = "ring_lit",
		},
		wellAt = { -0.0008, 0.0044 },
	},
	share = {
		coin_copper = 0.9355,
		coin_gold = 0.9323,
		coin_silver = 0.9419,
		emblem_explore = 0.961,
		emblem_kill = 0.961,
		emblem_loot = 0.9673,
		emblem_quest = 0.9631,
		emblem_use = 0.9631,
		feed_coins = 0.975,
		feed_frame = 0.9622,
		feed_ring = 0.9622,
		feed_shield = 0.8829,
		feed_skill = 0.92,
		feed_xp = 0.9722,
		mark_done = 0.9567,
		mark_quest = 0.9441,
		medal_done = 0.9475,
		medal_level = 0.9778,
		medal_quest = 0.9425,
		prog_badge = 0.9292,
		prog_plate = 0.9818,
		prog_ribbon = 0.9939,
	},
	sheet = { 512, 512 },
	well = { 5.5831, 5.8489, 5.4502, 5.716 },
}
