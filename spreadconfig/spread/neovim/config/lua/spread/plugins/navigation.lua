return {
	{
		"stevearc/oil.nvim",
		event = "VimEnter",
		cmd = "Oil",
		opts = {
			delete_to_trash = true,
			cleanup_delay_ms = 10000,
		},
	},
	{
		"folke/which-key.nvim",
		event = "VimEnter",
		opts = { delay = 0 },
	},
	{
		"folke/flash.nvim",
		opts = {
			label = { uppercase = false },
			modes = { char = { enabled = false } },
		},
		keys = {
			{
				"<leader>;",
				function()
					require("flash").jump()
				end,
				desc = "Jump to target",
			},
		},
	},
	{
		"ibhagwan/fzf-lua",
		cmd = "FzfLua",
		init = function()
			local default_select = vim.ui.select
			vim.ui.select = function(...)
				vim.ui.select = default_select
				require("lazy").load({ plugins = { "fzf-lua" } })
				return vim.ui.select(...)
			end
		end,
		config = function()
			local fzf = require("fzf-lua")
			fzf.setup({
				winopts = {
					fullscreen = true,
					preview = {
						vertical = "up:65%",
						layout = "vertical",
					},
				},
			})
			fzf.register_ui_select()
		end,
	},
	{
		"hedyhli/outline.nvim",
		cmd = {
			"Outline",
			"OutlineOpen",
			"OutlineClose",
			"OutlineFocus",
			"OutlineFocusCode",
			"OutlineFocusOutline",
			"OutlineStatus",
			"OutlineFollow",
			"OutlineRefresh",
		},
		opts = {},
	},
	{
		"christoomey/vim-tmux-navigator",
		lazy = false,
	},
}
