return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		-- the main branch only reads install_dir from setup(), so parsers are
		-- installed explicitly here (no-op for parsers that are already present)
		require("nvim-treesitter").install({
			"vimdoc",
			"javascript",
			"python",
			"cpp",
			"html",
			"css",
			"java",
			"c",
			"lua",
			"vim",
			"query",
			"markdown",
			"markdown_inline",
		})
	end,
}
