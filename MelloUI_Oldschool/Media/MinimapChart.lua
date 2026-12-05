--------------------------------------------------------------------------------
-- MelloUI Oldschool - the minimap's Cartographer's chart: its numbers (2.1.116). Made by Tools/make_minimap_chart.py
-- from ChatGPT's empty pieces (docs/plans/minimap-oldschool.md): do not edit by hand, run the tool again.
--   p (Parchment on), s (off): the frame, ONE texture each (Media/Minimap/chart_<look>.tga), cut by the client
--     (SetTextureSliceMargins, Tiled): w, h the piece (px), u, v its share of the file, scale its own (UI units a px),
--     margins (left, top, right, bottom px). In UI units from the frame's edges: open (the map's opening: left, top,
--     right, bottom), least (the smallest frame: its corners), label (the name's text area: l, r in from the sides, y
--     its middle down from the top), time (the time box's middle: x in from the right, y down from the top; w its
--     width), line (the coordinates' line: y its middle up from the foot; l, r in from the sides), caps (the brass
--     caps' middles, where the corner buttons sit: top x, y; foot x, y up from the foot); ink: its text in dark ink
--   buttons: the corner buttons (tracking, calendar, mail, zoom in, zoom out) in a cell px grid, rows rest / lit /
--     pressed; size the cell, body the button's body (UI units)
--   rail: the Services rail (cut as the frames); pad its slots in from its edges, rowGap between two rows, drop under
--     the frame (UI units)
--   slot: one Services slot, cells rest / lit / pressed; size the cell, body its body (UI units), icon an icon's side
--     over the body
--   preview: the Square Border picker's tile
--------------------------------------------------------------------------------
local _, ns = ...
ns.MinimapChartData = {
	buttons = {
		body = 26,
		cell = 112,
		file = "chart_buttons",
		h = 512,
		size = 28.08,
		w = 1024,
		kinds = { "track", "clock", "mail", "zoomIn", "zoomOut" },
	},
	p = {
		file = "chart_p",
		h = 350,
		ink = true,
		scale = 0.25,
		u = 0.5957,
		v = 0.6836,
		w = 610,
		caps = {
			foot = { 6.136, 8.26 },
			top = { 6.136, 6.372 },
		},
		label = {
			l = 35.4,
			r = 80.24,
			y = 18.408,
		},
		least = { 129.8, 64.664 },
		line = {
			l = 16.992,
			r = 16.992,
			y = 13.216,
		},
		margins = { 170, 151, 349, 108 },
		open = { 16.992, 37.76, 16.992, 26.904 },
		time = {
			w = 52.864,
			x = 38.94,
			y = 18.408,
		},
	},
	preview = {
		file = "chart_preview",
	},
	rail = {
		drop = 2,
		file = "chart_rail",
		h = 197,
		pad = 7.5,
		rowGap = 4.7,
		scale = 0.25,
		u = 0.9492,
		v = 0.7695,
		w = 243,
		margins = { 76, 76, 76, 76 },
	},
	s = {
		file = "chart_s",
		h = 307,
		ink = false,
		scale = 0.25,
		u = 0.5312,
		v = 0.5996,
		w = 544,
		caps = {
			foot = { 6.372, 7.552 },
			top = { 6.372, 6.372 },
		},
		label = {
			l = 26.668,
			r = 80.24,
			y = 18.172,
		},
		least = { 113.28, 53.808 },
		line = {
			l = 9.44,
			r = 9.44,
			y = 12.272,
		},
		margins = { 123, 126, 330, 90 },
		open = { 9.44, 31.388, 9.44, 22.42 },
		time = {
			w = 52.628,
			x = 38.586,
			y = 17.936,
		},
	},
	slot = {
		body = 26,
		cell = 110,
		file = "chart_slot",
		h = 128,
		icon = 0.72,
		size = 27.5884,
		w = 512,
	},
}
