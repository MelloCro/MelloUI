--------------------------------------------------------------------------------
-- MelloUI Oldschool - the role medallions in the Book look (2.1.117: ChatGPT's DCC1 pieces, used as made). Made by
-- Tools/make_book_roles.py (docs/plans/dungeon-call-oldschool.md, docs/plans/design-overhaul.md): do not edit by
-- hand, run the tool again.
--   sheet, parts: Media/Roles/roles.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1,
--     the drawn width and height in units, no ends. Laid by Kit:BookRole (Modules/KitBookWidget.lua).
--------------------------------------------------------------------------------
local _, ns = ...
ns.RolesBookData = {
	parts = {
		role_damager = { 250, 2, 370, 121, 60, 59.5, 0, 0 },
		role_healer = { 2, 2, 122, 122, 60, 60, 0, 0 },
		role_tank = { 126, 2, 246, 122, 60, 60, 0, 0 },
	},
	sheet = { 512, 128 },
}
