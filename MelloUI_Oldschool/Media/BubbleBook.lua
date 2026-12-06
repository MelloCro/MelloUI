--------------------------------------------------------------------------------
-- MelloUI Oldschool - the chat bubbles' art and numbers (2.1.116, concept D with the name line). Made by
-- Tools/make_book_bubble.py from ChatGPT's piece sheet (docs/plans/chat-bubbles.md): do not edit by hand, run the
-- tool again.
--   b (Parchment on), c (off); every piece's size in art px, P UI units an art px.
--   A piece: file (Media/Bubble/<file>.tga), w, h (px), u, v (its share of the file). An atlas: W, H and boxes.
--   corners: cs px square, drawn whole; top / bottom / left / right: one repeat of an edge, cs deep, its file
--     exactly one repeat long (the client repeats it between the corners); fill: the paper / stone tile, its file
--     one repeat each way (its own P), `inset` px inside the bubble's box.
--   rule: its ends (an atlas, left / right) whole, its middle (one repeat) between them; ribbon: whole, its own P.
--   layout: UI units (sizes, gaps, the ribbon's width and how far it hangs under the frame).
--------------------------------------------------------------------------------
local _, ns = ...
ns.BubbleBookData = {
	b = {
		P = 0.4,
		cs = 56,
		inset = 9,
		bottom = {
			file = "b_bottom",
			h = 56,
			u = 1,
			v = 0.875,
			w = 128,
		},
		corners = {
			H = 64,
			W = 256,
			file = "b_corners",
			boxes = {
				bl = { 116, 0, 56, 56 },
				br = { 174, 0, 56, 56 },
				tl = { 0, 0, 56, 56 },
				tr = { 58, 0, 56, 56 },
			},
		},
		fill = {
			P = 0.25,
			file = "b_fill",
			h = 128,
			u = 1,
			v = 1,
			w = 512,
		},
		left = {
			file = "b_left",
			h = 32,
			u = 0.875,
			v = 1,
			w = 56,
		},
		right = {
			file = "b_right",
			h = 32,
			u = 0.875,
			v = 1,
			w = 56,
		},
		top = {
			file = "b_top",
			h = 56,
			u = 1,
			v = 0.875,
			w = 128,
		},
	},
	c = {
		P = 0.4,
		cs = 56,
		inset = 9,
		bottom = {
			file = "c_bottom",
			h = 56,
			u = 1,
			v = 0.875,
			w = 128,
		},
		corners = {
			H = 64,
			W = 256,
			file = "c_corners",
			boxes = {
				bl = { 116, 0, 56, 56 },
				br = { 174, 0, 56, 56 },
				tl = { 0, 0, 56, 56 },
				tr = { 58, 0, 56, 56 },
			},
		},
		fill = {
			P = 0.25,
			file = "c_fill",
			h = 128,
			u = 1,
			v = 1,
			w = 512,
		},
		left = {
			file = "c_left",
			h = 32,
			u = 0.875,
			v = 1,
			w = 56,
		},
		right = {
			file = "c_right",
			h = 32,
			u = 0.875,
			v = 1,
			w = 56,
		},
		top = {
			file = "c_top",
			h = 56,
			u = 1,
			v = 0.875,
			w = 128,
		},
	},
	layout = {
		minWidth = 96,
		name = 16.5,
		nameLeft = 23.5,
		nameRule = 5.9,
		padBottom = 14.6,
		padSide = 18,
		padTop = 12.5,
		padTopName = 9.4,
		pitch = 17.1,
		ribbonShow = 19.7,
		ribbonWidth = 16.4,
		ruleSide = 15,
		ruleText = 8.7,
		text = 14.5,
		wrap = 180,
	},
	ribbon = {
		P = 0.1853,
		file = "ribbon",
		h = 173,
		u = 0.7969,
		v = 0.6758,
		w = 102,
	},
	rule = {
		P = 0.2,
		ends = {
			H = 16,
			W = 64,
			file = "rule_ends",
			boxes = {
				left = { 0, 0, 24, 14 },
				right = { 26, 0, 24, 14 },
			},
		},
		mid = {
			file = "rule_mid",
			h = 14,
			u = 1,
			v = 0.875,
			w = 128,
		},
	},
}
