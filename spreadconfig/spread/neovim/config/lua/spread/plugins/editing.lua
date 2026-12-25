return {
	{
		-- Queries only; parsers come prebuilt from Guix TREE_SITTER_GRAMMAR_PATH
		-- so no C compiler or :TSInstall build step is needed.
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		config = function(plugin)
			local runtime = plugin.dir .. "/runtime"
			if vim.uv.fs_stat(runtime) then
				vim.opt.rtp:append(runtime)
			end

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
