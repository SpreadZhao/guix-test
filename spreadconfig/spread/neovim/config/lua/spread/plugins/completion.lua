return {
	{
		"saghen/blink.cmp",
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		opts = function()
			local completion = require("spread.completion")
			return {
				cmdline = {
					completion = {
						menu = { auto_show = true },
					},
				},
				completion = {
					accept = {
						auto_brackets = {
							blocked_filetypes = { "nix" },
						},
					},
					ghost_text = { enabled = true },
					trigger = { show_on_backspace = true },
					menu = {
						direction_priority = completion.direction_priority,
						draw = {
							snippet_indicator = "◦",
							treesitter = { "lsp" },
							columns = {
								{ "label" },
								{ "kind_icon", "kind", gap = 1 },
								{ "source_name", gap = 1 },
							},
							components = {
								kind_icon = {
									text = completion.kind_icon,
									highlight = completion.kind_highlight,
								},
							},
						},
					},
				},
				fuzzy = {
					implementation = "prefer_rust_with_warning",
					sorts = { "exact", "score", "sort_text" },
					prebuilt_binaries = { download = true },
				},
				sources = {
					default = completion.sources,
					providers = {
						path = {
							opts = {
								get_cwd = function()
									return vim.fn.getcwd()
								end,
							},
						},
					},
				},
			}
		end,
	},
}
