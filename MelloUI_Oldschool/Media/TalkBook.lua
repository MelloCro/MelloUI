--------------------------------------------------------------------------------
-- MelloUI Oldschool - the NPC talk scroll's art and numbers (2.1.117: ChatGPT's paintings of the scroll, used as
-- made). Made by Tools/make_book_talk.py (docs/plans/npc-talk-scroll.md, docs/plans/design-overhaul.md): do not edit
-- by hand, run the tool again.
--   Every size in UI units; a box is px of its file (Media/Talk/<file>.tga, `atlas` its size).
--   scroll.paper (Parchment on), scroll.dark (off): w, h = the painting's box (the sheet between the middles of its
--     torn edges; from the top caps' upper edge to the bottom caps' foot), roller = the top roller's depth; three
--     pieces of the one painting, each x from the box's left --
--       top: the upper roller, its ribbons and the sheet's first rows, whole (y: its upper edge under the box's top);
--       sheet: the sheet under it, shown from its top down as far as the scroll is unrolled (y the same);
--       foot: the lower roller with the sheet's torn end, whole (up: its upper edge over the box's foot, its first
--         `fade` units fading onto the sheet).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file). A piece named
--     icon_talk_<name> is a row's icon in its frame (BH.Icon's "talk_<name>"; <name>_s its small copy).
--   open: what a frame's picture and the ring's portrait fill -- a share of the piece's size in from each edge.
--   tag: the small scroll beside an NPC (the piece talk_tag, whole): x, y = its sheet's corner inside the piece (the
--     middle of its torn edge; the caps' upper edge), w, h = the sheet's box, line = its words' middle under y.
--   seal: the wax seal's size, and its flat field's share of it.
--   scroll.*.tail: where the upper roller's ribbons end under the box's top (the page starts under them);
--     scroll.*.base: the lower roller's upper edge over the box's foot (the page ends over it).
--------------------------------------------------------------------------------
local _, ns = ...
ns.TalkBookData = {
	open = {
		frame = 0.115,
		ring = 0.105,
	},
	parts = {
		icon_talk_auction = { 541, 156, 605, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_auction_s = { 570, 421, 610, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_bank = { 609, 156, 673, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_bank_s = { 614, 421, 654, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_battle = { 677, 156, 741, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_battle_s = { 658, 421, 698, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_coins = { 745, 156, 809, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_coins_s = { 702, 421, 742, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_farewell = { 813, 156, 877, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_farewell_s = { 746, 421, 786, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_flight = { 881, 156, 945, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_flight_s = { 790, 421, 830, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_guild = { 949, 156, 1013, 220, 36.7742, 36.7742, 0, 0 },
		icon_talk_guild_s = { 834, 421, 874, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_inn = { 2, 227, 66, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_inn_s = { 878, 421, 918, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_quest = { 70, 227, 134, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_quest_s = { 922, 421, 962, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_repair = { 138, 227, 202, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_repair_s = { 966, 421, 1006, 461, 36.7742, 36.7742, 0, 0 },
		icon_talk_speech = { 206, 227, 270, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_speech_s = { 2, 480, 42, 520, 36.7742, 36.7742, 0, 0 },
		icon_talk_spirit = { 274, 227, 338, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_spirit_s = { 46, 480, 86, 520, 36.7742, 36.7742, 0, 0 },
		icon_talk_stable = { 342, 227, 406, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_stable_s = { 90, 480, 130, 520, 36.7742, 36.7742, 0, 0 },
		icon_talk_trainer = { 410, 227, 474, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_trainer_s = { 134, 480, 174, 520, 36.7742, 36.7742, 0, 0 },
		icon_talk_turnin = { 478, 227, 542, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_turnin_s = { 178, 480, 218, 520, 36.7742, 36.7742, 0, 0 },
		icon_talk_vendor = { 546, 227, 610, 291, 36.7742, 36.7742, 0, 0 },
		icon_talk_vendor_s = { 222, 480, 262, 520, 36.7742, 36.7742, 0, 0 },
		talk_band = { 2, 295, 713, 357, 355.335, 31.0174, 57, 57 },
		talk_cap = { 475, 480, 513, 517, 19.0916, 18.5342, 0, 0 },
		talk_coinplate = { 517, 480, 619, 513, 51.227, 16.6415, 21, 21 },
		talk_coins_copper = { 291, 421, 364, 465, 36.7469, 22.1488, 0, 0 },
		talk_coins_gold = { 368, 421, 439, 465, 35.5118, 22.058, 0, 0 },
		talk_coins_silver = { 443, 421, 515, 465, 35.9236, 22.1069, 0, 0 },
		talk_frame = { 603, 2, 679, 78, 38.2452, 37.951, 0, 0 },
		talk_goldrule = { 2, 524, 577, 557, 287.2737, 16.5563, 0, 0 },
		talk_label = { 266, 480, 471, 518, 102.4462, 19.2294, 28, 28 },
		talk_main = { 683, 2, 859, 69, 87.8226, 33.3871, 33, 33 },
		talk_main_down = { 2, 156, 178, 223, 87.8226, 33.3871, 33, 33 },
		talk_main_lit = { 182, 156, 356, 223, 87.0968, 33.3871, 33, 33 },
		talk_main_off = { 360, 156, 537, 223, 88.3065, 33.3871, 33, 33 },
		talk_panel = { 2, 361, 415, 417, 206.4566, 27.9353, 19, 19 },
		talk_plate = { 419, 361, 832, 417, 206.4566, 27.9353, 38, 38 },
		talk_quiet = { 836, 361, 977, 416, 70.4191, 27.3268, 27, 27 },
		talk_quiet_down = { 2, 421, 143, 476, 70.4191, 27.3268, 27, 27 },
		talk_quiet_lit = { 147, 421, 287, 476, 70.2089, 27.3268, 27, 27 },
		talk_ring = { 2, 2, 152, 152, 74.8412, 74.8412, 0, 0 },
		talk_rule = { 702, 524, 979, 544, 138.5574, 9.8157, 0, 0 },
		talk_seal = { 496, 2, 599, 104, 51.383, 50.8511, 0, 0 },
		talk_tag = { 156, 2, 492, 125, 167.76, 61.56, 0, 0 },
		talk_thumb = { 983, 524, 1019, 537, 18.2488, 6.3594, 7, 7 },
		talk_track = { 581, 524, 698, 545, 58.6175, 10.4147, 20, 20 },
		talk_xp = { 519, 421, 566, 463, 23.5829, 21.192, 0, 0 },
	},
	scroll = {
		dark = {
			base = 47.5962,
			file = "scroll_dark",
			h = 530.7692,
			roller = 51.9231,
			tail = 62.0192,
			w = 300,
			atlas = { 1024, 1024 },
			foot = {
				fade = 6.4904,
				h = 59.1346,
				up = 53.3654,
				w = 354.8077,
				x = -27.0433,
				box = { 484, 107, 1016, 196 },
			},
			sheet = {
				h = 413.2212,
				w = 318.75,
				x = -9.0144,
				y = 64.1827,
				box = { 2, 2, 480, 622 },
			},
			top = {
				h = 67.0673,
				w = 354.8077,
				x = -27.0433,
				y = -2.8846,
				box = { 484, 2, 1016, 103 },
			},
		},
		paper = {
			base = 47.4576,
			file = "scroll",
			h = 512.8814,
			roller = 46.7797,
			tail = 56.2712,
			w = 300,
			atlas = { 1024, 1024 },
			foot = {
				fade = 6.1017,
				h = 55.5932,
				up = 51.8644,
				w = 344.4068,
				x = -19.661,
				box = { 482, 95, 999, 178 },
			},
			sheet = {
				h = 403.3898,
				w = 317.2881,
				x = -8.8136,
				y = 57.6271,
				box = { 2, 2, 478, 607 },
			},
			top = {
				h = 59.661,
				w = 344.4068,
				x = -19.661,
				y = -2.0339,
				box = { 482, 2, 999, 91 },
			},
		},
	},
	seal = {
		field = 0.62,
		size = 50,
	},
	sheet = { 1024, 1024 },
	tag = {
		h = 58.68,
		line = 42.48,
		w = 130.68,
		x = 17.82,
		y = 0.72,
	},
}
