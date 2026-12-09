--------------------------------------------------------------------------------
-- MelloUI Oldschool - the durability figure (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_durability.py (docs/plans/durability-battleground-book.md): do not edit by hand, run the tool again.
--   file, sheet: Media/Durability/<file>.tga and its size; plaque: the plaque's px (W, H); k: UI units a px (the
--   plaque as tall as the game's frame)
--   slots: the game's armour slots in INVENTORY_ALERT_STATUS_SLOTS' order (1-8)
--   fists: the right fist's and the left one's middles on the plaque (px); grips[state]: a sword's grip in its piece
--     at its scale (px), for the off hand's sword (the piece mirrored, its grip on the left fist)
--   parts[name] = { x0, y0, x1, y1 (px of the sheet), left, top (px on the plaque), scale (its px over a plaque px) }:
--     base (the iron knight on his plaque), <slot>_worn / <slot>_broken, hands_iron, sword_<state>, shield_<state>
--------------------------------------------------------------------------------
local _, ns = ...
ns.DurabilityBookData = {
	file = "figure",
	k = 0.5,
	fists = { 22.1625, 82.4724, 80.9628, 82.4033 },
	grips = {
		broken = { 12.6563, 5.9716 },
		iron = { 12.5495, 5.8836 },
		worn = { 12.7233, 5.9911 },
	},
	parts = {
		base = { 2, 2, 104, 152, 0, 0, 1 },
		chest_broken = { 193, 156, 226, 190, 35, 33, 1 },
		chest_worn = { 2, 156, 38, 195, 35, 30, 1 },
		feet_broken = { 344, 2, 401, 43, 24, 100, 1 },
		feet_worn = { 268, 2, 340, 45, 23, 100, 1 },
		hands_broken = { 2, 199, 76, 218, 15, 74, 1 },
		hands_iron = { 422, 156, 497, 176, 14, 73, 1 },
		hands_worn = { 80, 199, 156, 218, 14, 74, 1 },
		head_broken = { 230, 156, 253, 186, 40, 10, 1 },
		head_worn = { 257, 156, 280, 186, 40, 10, 1 },
		legs_broken = { 171, 2, 215, 46, 30, 70, 1 },
		legs_worn = { 219, 2, 264, 46, 29, 70, 1 },
		shield_broken = { 405, 2, 429, 43, 68.4117, 74.6918, 1 },
		shield_iron = { 433, 2, 457, 43, 68.4117, 74.6918, 1 },
		shield_worn = { 461, 2, 485, 43, 68.6849, 74.6918, 1 },
		shoulders_broken = { 355, 156, 418, 179, 21, 31, 1 },
		shoulders_worn = { 284, 156, 351, 180, 18, 31, 1 },
		sword_broken = { 108, 2, 125, 47, 9.5061, 76.5008, 1 },
		sword_iron = { 129, 2, 146, 47, 9.613, 76.5888, 1 },
		sword_worn = { 150, 2, 167, 47, 9.4391, 76.4813, 1 },
		waist_broken = { 197, 199, 229, 214, 36, 63, 1 },
		waist_worn = { 160, 199, 193, 215, 36, 62, 1 },
		wrists_broken = { 119, 156, 189, 191, 17, 48, 1 },
		wrists_worn = { 42, 156, 115, 192, 15, 48, 1 },
	},
	plaque = { 102, 150 },
	sheet = { 512, 256 },
	slots = { "head", "shoulders", "chest", "waist", "legs", "feet", "wrists", "hands" },
}
