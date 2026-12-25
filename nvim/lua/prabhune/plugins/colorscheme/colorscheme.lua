-- return {
--   "ellisonleao/gruvbox.nvim",
--   priority = 1000,
--   config = true,
--   opts = {
--     transparent_mode = true,
--   },
-- }

return {
	"folke/tokyonight.nvim",
	lazy = false,
	priority = 1000,
	opts = {
		style = "night",
		styles = {
			sidebars = "normal", -- use the editor background for nvim-tree instead of the darker sidebar color
		},
		on_highlights = function(hl, c)
			local separator = c.fg_gutter -- #3b4261
			hl.WinSeparator = { fg = separator, bold = true }
			hl.NvimTreeWinSeparator = { fg = separator, bg = c.none }
			hl.StatusLine = { bg = c.bg, fg = c.fg_sidebar }
			hl.StatusLineNC = { bg = c.bg, fg = c.fg_gutter }
			hl.DiffDelete = { bg = c.diff.delete, fg = c.fg_gutter } -- dim hatching on filler lines
			hl.DiffChange = { bg = c.none }

			local float_bg = c.bg_dark
			local float_border = c.border_highlight
			hl.WhichKeyNormal = { fg = c.fg, bg = float_bg }
			hl.WhichKeyBorder = { fg = float_border, bg = float_bg }
		end,
	},
}

-- return {
--   "catppuccin/nvim",
--   name = "catppuccin",
--   priority = 1000,
--   opts = {
--     flavour = "mocha",
--     transparent_background = true,
--     auto_integrations = true,
--     float = {
--       transparent = true, -- enable transparent floating windows
--     },
--   },
-- }

-- return {
--   "rebelot/kanagawa.nvim"
-- }
