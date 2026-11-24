-- show a plain label for nvim-tree instead of its buffer name
local nvim_tree = {
	filetypes = { "NvimTree" },
	sections = { lualine_a = {
		function()
			return "nvim-tree"
		end,
	} },
	inactive_sections = { lualine_c = {
		function()
			return "nvim-tree"
		end,
	} },
}

-- tokyonight theme, but with the editor background behind the statusline body
-- so it blends in instead of drawing a dark bar across the bottom
local function tokyonight_theme()
	local colors = require("tokyonight.colors").setup({ style = "night" })
	local theme = require("lualine.themes.tokyonight")

	for _, mode in pairs(theme) do
		if mode.c then
			mode.c.bg = colors.bg
		end
		if mode.inactive then
			for _, section in pairs(mode.inactive) do
				section.bg = colors.bg
			end
		end
	end

	return theme
end

return {
	"nvim-lualine/lualine.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	opts = function()
		return {
			options = {
				theme = tokyonight_theme(),
				component_separators = "",
				section_separators = "",
				globalstatus = true,
			},
			sections = {
				lualine_c = { { "filename", path = 4 } }, -- parent dir + filename
				lualine_x = { "filetype" }, -- default minus encoding and fileformat
			},
			extensions = { nvim_tree },
		}
	end,
}
