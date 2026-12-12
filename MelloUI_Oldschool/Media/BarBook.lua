--------------------------------------------------------------------------------
-- MelloUI Oldschool - the action bars' art in the Book's look (2.1.117), as ChatGPT painted it. Made by
-- Tools/make_book_bar.py from ChatGPT's paintings (docs/plans/design-overhaul.md): do not edit by hand, run the tool
-- again.
--   frame                   Media/Bar/frame.tga (its size: sheet), at half the painting's px
--     parts[name] = { x0, y0, x1, y1 }   bf_tl / tr / bl / br: a corner block whole (block px a side, its ends fading
--                           over the strip under it); bf_top / bottom / left / right: that side between its two blocks
--                           as painted (depth px deep: the rail, rail px, and the stone's shaded edge)
--     lap                   where a side's strip starts, px from the frame's corner
--     bf_itl / itr / ibl / ibr   an inner corner whole (named by the quadrant that is empty there): the rail's turn,
--                           iout px of the two rails from the outline's corner and depth px into the frame; ilap:
--                           where a side's strip stops before it
--     cuts.across / .down   a strip's cuts between its rivets, px from its start (its ends too); rivets: their middles
--     stone = { w, h }      Media/Bar/stone.tga: the frame's stone, one copy, laid turned over
--   parts                   Media/Bar/parts.tga (sheet): boxes[name] = { x0, y0, x1, y1 } -- bslot_empty / edge / lit
--                           / pressed / checked (a button's slot whole), bxp_trough / bxp_ticks (a trough's 7th
--                           and 8th number: its pointed ends' px, BH.LayThree)
--   slot                    opening, outer = { l, t, r, b }: the edge's opening and its brass's outer edge, shares
--                           of the slot's square from each side; px = the square's side in the file
--                           Media/Bar/swipe.tga: a cooldown's swipe over the slot's square, white on the face alone
--                           (the edge's opening in its shape, nothing on the brass)
--   xp                      tip = a pointed end's px, high = the trough's px; open = { l, t, r, b }: the trough's
--                           opening inside its brass, shares of the trough's HEIGHT from each side
--     fill                  Media/Bar/fill.tga (its size): the fill strip whole, a neutral grey the game colours.
--                           gain = one over its mean grey: a colour times it (no channel past 1) shows on the strip
--                           about as bright as the colour itself; tint = { r, g, b }: the colour under which the
--                           strip shows the concept's experience purple
--------------------------------------------------------------------------------
local _, ns = ...
ns.BarBookData = {
	frame = {
		block = 42,
		cuts = {
			across = { 0, 66, 132, 197, 265, 332, 398, 466, 533, 594, 651, 714, 781, 847, 912, 978 },
			down = { 0, 25, 67, 116 },
		},
		depth = 29,
		ilap = 20,
		iout = 25,
		lap = 37,
		parts = {
			bf_bl = { 300, 2, 342, 44 },
			bf_bottom = { 2, 122, 980, 151 },
			bf_br = { 346, 2, 388, 44 },
			bf_ibl = { 68, 2, 122, 56 },
			bf_ibr = { 126, 2, 180, 56 },
			bf_itl = { 184, 2, 238, 56 },
			bf_itr = { 242, 2, 296, 56 },
			bf_left = { 2, 2, 31, 118 },
			bf_right = { 35, 2, 64, 118 },
			bf_tl = { 392, 2, 434, 44 },
			bf_top = { 2, 155, 980, 184 },
			bf_tr = { 438, 2, 480, 44 },
		},
		rail = 15,
		rivets = {
			across = { 33, 100, 164, 229, 301, 364, 432, 500, 566, 622, 681, 748, 814, 880, 944 },
			down = { 6, 44, 90 },
		},
		sheet = { 1024, 256 },
		stone = { 512, 128 },
	},
	parts = {
		boxes = {
			bslot_checked = { 2, 2, 140, 140 },
			bslot_edge = { 144, 2, 282, 140 },
			bslot_empty = { 286, 2, 424, 140 },
			bslot_lit = { 428, 2, 566, 140 },
			bslot_pressed = { 570, 2, 708, 140 },
			bxp_ticks = { 2, 179, 852, 209, 0, 0, 38, 38 },
			bxp_trough = { 2, 144, 852, 175, 0, 0, 38, 38 },
		},
		sheet = { 1024, 256 },
	},
	slot = {
		opening = { 0.123, 0.13, 0.13, 0.123 },
		outer = { 0.007, 0.014, 0.007, 0.014 },
		px = 138,
	},
	xp = {
		fill = {
			gain = 2,
			size = { 1024, 32 },
			tint = { 0.9, 0.44, 1 },
		},
		high = 31,
		open = { 0.481, 0.169, 0.481, 0.182 },
		tip = 38,
	},
}
