local palette = {
	lineNumber = "#a6adc8",
	comment = "#6A9955",
	keyword = "#47A2ED",
	static = "#FFC66D",
	type = "#47CCB1",
	["function"] = "#E6E6AA",
	error = "#F44747",
	string = "#CD9069",
}

return {
	{
		"Mofiqul/vscode.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("vscode").setup({
				transparent = true,
				italic_inlayhints = true,
				underline_links = true,
				group_overrides = {
					Comment = { fg = palette.comment },
					Keyword = { fg = palette.keyword },
					StorageClass = { fg = palette.static },
					Type = { fg = palette.type },
					Function = { fg = palette["function"] },
					DiagnosticError = { fg = palette.error, bold = true },
					String = { fg = palette.string },
					Constant = { fg = palette.static },
				},
			})
			require("vscode").load()
			vim.api.nvim_set_hl(0, "LineNrAbove", { fg = palette.lineNumber })
			vim.api.nvim_set_hl(0, "LineNrBelow", { fg = palette.lineNumber })
		end,
	},
	{ "nvim-tree/nvim-web-devicons", lazy = true },
	{
		"j-hui/fidget.nvim",
		event = "LspAttach",
		opts = {},
	},
	{
		"nvim-lualine/lualine.nvim",
		event = "VimEnter",
		config = function()
			require("spread.statusline")()
		end,
	},
}
