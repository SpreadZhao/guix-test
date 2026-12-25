return {
	{
		"stevearc/conform.nvim",
		cmd = "ConformInfo",
		keys = {
			{
				"<leader>cb",
				function()
					require("conform").format({ async = true, lsp_format = "fallback" })
				end,
				mode = "n",
				desc = "Conform Buffer",
			},
		},
		opts = {
			-- Formatters are resolved dynamically from the active project devShell PATH.
			formatters_by_ft = {
				bash = { "shfmt" },
				zsh = { "shfmt" },
				sh = { "shfmt" },
				c = { "clang-format" },
				cpp = { "clang-format" },
				cmake = { "cmake_format" },
				html = { "xmlstarlet" },
				xml = { "xmlstarlet" },
				python = { "ruff_format" },
				rust = { "rustfmt" },
				lua = { "stylua" },
				json = { "jq" },
				nix = { "nixfmt" },
			},
		},
	},
}
