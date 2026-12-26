return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = function(plugin)
			if require("spread.treesitter").can_compile() then
				require("lazy").load({ plugins = { plugin.name } })
				local ok = require("nvim-treesitter").update():wait(600000)
				if not ok then
					error("nvim-treesitter update failed for one or more parsers")
				end
			end
		end,
		config = function()
			require("nvim-treesitter").setup({})

			local group = vim.api.nvim_create_augroup("spread-treesitter", { clear = true })
			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				callback = function(event)
					if vim.bo[event.buf].filetype == "bigfile" then
						return
					end
					if pcall(vim.treesitter.start, event.buf) then
						vim.wo[0][0].foldmethod = "expr"
						vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
						vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
					end
				end,
			})
		end,
	},
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {},
	},
	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		event = "VimEnter",
		opts = {
			exclude = {
				buftypes = { "terminal", "quickfix" },
				filetypes = { "", "checkhealth", "help", "lspinfo", "bigfile", "yaml" },
			},
			indent = { char = "│" },
			scope = {
				show_end = false,
				show_exact_scope = true,
				show_start = false,
			},
		},
	},
	{
		"folke/todo-comments.nvim",
		event = "VimEnter",
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = {
			highlight = { exclude = { "bigfile" } },
		},
	},
	{
		"kylechui/nvim-surround",
		event = "VimEnter",
		opts = {},
	},
	{
		"HiPhish/rainbow-delimiters.nvim",
		event = "VimEnter",
	},
	{
		"fei6409/log-highlight.nvim",
		ft = "log",
		opts = {},
	},
}
