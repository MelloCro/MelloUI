--------------------------------------------------------------------------------
-- MelloUI Oldschool - the minimap's "Book frame" (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_minimap.py (docs/plans/minimap-rework.md): do not edit by hand, run the tool again.
--   frames.frame (the frame with Services' channel under the map), frames.closed (the frame closing under the map):
--     a painting as Kit.BookHud's sheet lays it (BH.Sheet's data: size, box, row0, line, mid, foot, fade, foot_at,
--     foot_rows -- px of its file, Media/Minimap/<file>.tga) and, px of the same file: open (the opening inside its
--     black line: the map's place; what of it the line encloses holds the frame's shade on the map, its rounded
--     corners the frame as painted -- laid again over the map), label and time (the name label's and the
--     time plate's parchment), channel (the services channel's stone inside its rails), discs.track / discs.clock
--     (a painted corner button: its square's middle and the ring that square holds, BH.ButtonSide's size -- its
--     picture, parts' icon_disc_<name>, is those px of the file).
--   frames.<which>.reach, bar.reach: file px the painting reaches under its rails' lower edge (its brackets).
--   bar: Services' bar standing alone under the closed frame (Services not merged), Media/Minimap/bar.tga, as a
--     frame's painting (BH.Sheet's data; channel: its stone inside its rails), its rails as wide in file px as the
--     frame's.
--   unit: the frames' units a master px at the map's design width (for the record); map_w: that width.
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet: x0, y0, x1, y1, 0, 0).
--------------------------------------------------------------------------------
local _, ns = ...
ns.MinimapBookData = {
	map_w = 268,
	unit = 0.2726,
	bar = {
		fade = 8.6095,
		file = "bar",
		foot = 61.7016,
		foot_at = 150,
		foot_rows = 89,
		line = 2.8698,
		mid = 31.5682,
		reach = 3.6985,
		row0 = 0,
		box = { 11.1206, 2.8698, 747.2346, 137.3936 },
		channel = { 39.4603, 22.9587, 716.0251, 110.4888 },
		size = { 1024, 256 },
	},
	frames = {
		closed = {
			fade = 26.1265,
			file = "frame",
			foot = 611.7925,
			foot_at = 893,
			foot_rows = 74,
			line = 140.0252,
			mid = 611.7925,
			reach = 8.2964,
			row0 = 0,
			box = { 36.6421, 16.3581, 772.7561, 648.3696 },
			discs = {
				clock = { 737.5, 75.5, 126.3636 },
				track = { 71.5, 75.5, 126.3636 },
			},
			label = { 182.5563, 52.3459, 485.508, 115.8153 },
			open = { 83.0991, 140.0252, 726.2991, 611.7925 },
			size = { 1024, 1024 },
			time = { 536.5453, 48.4199, 666.7556, 115.8153 },
		},
		frame = {
			fade = 26.1729,
			file = "frame",
			foot = 667.41,
			foot_at = 767,
			foot_rows = 118,
			line = 140.0252,
			mid = 639.9284,
			reach = 4.728,
			row0 = 0,
			box = { 36.6421, 16.3581, 772.7561, 750.5091 },
			channel = { 71.9756, 627.4962, 738.0769, 721.7188 },
			discs = {
				clock = { 737.5, 75.5, 126.3636 },
				track = { 71.5, 75.5, 126.3636 },
			},
			label = { 182.5563, 52.3459, 485.508, 115.8153 },
			open = { 83.0991, 140.0252, 726.2991, 611.7925 },
			size = { 1024, 1024 },
			time = { 536.5453, 48.4199, 666.7556, 115.8153 },
		},
	},
	parts = {
		icon_b_anvil = { 288, 2, 336, 50, 0, 0 },
		icon_b_anvil_s = { 206, 145, 234, 173, 0, 0 },
		icon_b_bed = { 340, 2, 388, 50, 0, 0 },
		icon_b_bed_s = { 238, 145, 266, 173, 0, 0 },
		icon_b_book = { 392, 2, 440, 50, 0, 0 },
		icon_b_book_s = { 270, 145, 298, 173, 0, 0 },
		icon_b_chest = { 444, 2, 492, 50, 0, 0 },
		icon_b_chest_s = { 302, 145, 330, 173, 0, 0 },
		icon_b_envelope = { 496, 2, 544, 50, 0, 0 },
		icon_b_envelope_s = { 334, 145, 362, 173, 0, 0 },
		icon_b_gavel = { 548, 2, 596, 50, 0, 0 },
		icon_b_gavel_s = { 366, 145, 394, 173, 0, 0 },
		icon_b_gear = { 600, 2, 648, 50, 0, 0 },
		icon_b_gear_s = { 398, 145, 426, 173, 0, 0 },
		icon_b_helmet = { 652, 2, 700, 50, 0, 0 },
		icon_b_helmet_s = { 430, 145, 458, 173, 0, 0 },
		icon_b_horn = { 704, 2, 752, 50, 0, 0 },
		icon_b_horn_s = { 462, 145, 490, 173, 0, 0 },
		icon_b_horseshoe = { 756, 2, 804, 50, 0, 0 },
		icon_b_horseshoe_s = { 494, 145, 522, 173, 0, 0 },
		icon_b_minus = { 106, 145, 152, 191, 0, 0 },
		icon_b_minus_s = { 718, 145, 744, 171, 0, 0 },
		icon_b_mirror = { 808, 2, 856, 50, 0, 0 },
		icon_b_mirror_s = { 526, 145, 554, 173, 0, 0 },
		icon_b_plus = { 156, 145, 202, 191, 0, 0 },
		icon_b_plus_s = { 748, 145, 774, 171, 0, 0 },
		icon_b_pouch = { 860, 2, 908, 50, 0, 0 },
		icon_b_pouch_s = { 558, 145, 586, 173, 0, 0 },
		icon_b_ring = { 912, 2, 960, 50, 0, 0 },
		icon_b_ring_s = { 590, 145, 618, 173, 0, 0 },
		icon_b_scroll = { 964, 2, 1012, 50, 0, 0 },
		icon_b_scroll_s = { 622, 145, 650, 173, 0, 0 },
		icon_b_tongs = { 2, 145, 50, 193, 0, 0 },
		icon_b_tongs_s = { 654, 145, 682, 173, 0, 0 },
		icon_b_wing = { 54, 145, 102, 193, 0, 0 },
		icon_b_wing_s = { 686, 145, 714, 173, 0, 0 },
		icon_disc_clock = { 2, 2, 141, 141, 0, 0 },
		icon_disc_track = { 145, 2, 284, 141, 0, 0 },
	},
	sheet = { 1024, 512 },
}
