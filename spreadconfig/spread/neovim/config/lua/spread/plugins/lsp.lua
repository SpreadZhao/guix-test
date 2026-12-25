return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			local lsp = require("spread.lsp")
			local rust = require("spread.lsp.rust")

			vim.lsp.config("bashls", {
				filetypes = { "bash", "sh", "zsh" },
			})
			vim.lsp.config("yamlls", {
				filetypes = { "yaml" },
			})
			vim.lsp.config("gopls", {
				root_dir = require("spread.lsp.go")(),
			})
			vim.lsp.config("rust_analyzer", {
				root_dir = require("spread.lsp.rust-root"),
				before_init = rust.before_init,
				on_attach = rust.on_attach,
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("spread-lsp-attach", { clear = true }),
				callback = require("spread.lsp.attach"),
			})

			-- Enable only servers whose binaries exist in the current devShell PATH.
			lsp.enable({
				"lua_ls",
				"clangd",
				"nixd",
				"basedpyright",
				"rust_analyzer",
				"bashls",
				"gopls",
				"yamlls",
			})
		end,
	},
}
