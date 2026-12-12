--------------------------------------------------------------------------------
-- MelloUI Oldschool - the calendar's own art and numbers (2.1.117: ChatGPT's paintings CAL1 and CAL2 of sheet 6's
-- Calendar, used as made). Made by Tools/make_book_calendar.py (docs/plans/calendar-levelup-book.md): do not edit by
-- hand, run the tool again.
--   sheet: Media/Calendar/parts.tga's size in px. parts: name = { x0, y0, x1, y1 (px of the sheet), w, h (the units
--     it is drawn at) } -- cell1..cell<cells> a day's parchment with its ink rule right and bottom (laid in turn),
--     dim another month's day, head a weekday's tile, disc the "31" emblem for the window's ring, today today's gold
--     frame. today: the units from the piece's edges to its gold line's middle (the line lies on the day's edge).
--------------------------------------------------------------------------------
local _, ns = ...
ns.CalendarBookData = {
	cells = 4,
	parts = {
		cell1 = { 147, 2, 283, 138, 91, 91 },
		cell2 = { 287, 2, 423, 138, 91, 91 },
		cell3 = { 2, 147, 138, 283, 91, 91 },
		cell4 = { 142, 147, 278, 283, 91, 91 },
		dim = { 282, 147, 418, 283, 91, 91 },
		disc = { 2, 287, 98, 383, 64, 64 },
		head = { 102, 287, 238, 329, 91, 28 },
		today = { 2, 2, 143, 143, 94.3018, 93.9911 },
	},
	sheet = { 512, 512 },
	today = {
		bottom = 3.7286,
		left = 3.5732,
		right = 3.7286,
		top = 3.2625,
	},
}
