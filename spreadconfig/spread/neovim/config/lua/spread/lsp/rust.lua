return {
	before_init = function(init_params, config)
		if config.settings and config.settings["rust-analyzer"] then
			init_params.initializationOptions = config.settings["rust-analyzer"]
		end
	end,
	on_attach = function(_, bufnr)
		vim.api.nvim_buf_create_user_command(bufnr, "LspCargoReload", function()
			local clients = vim.lsp.get_clients({ bufnr = bufnr, name = "rust_analyzer" })
			for _, client in ipairs(clients) do
				vim.notify("Reloading Cargo Workspace")
				client:request("rust-analyzer/reloadWorkspace", nil, function(err)
					if err then
						error(tostring(err))
					end
					vim.notify("Cargo workspace reloaded")
				end, bufnr)
			end
		end, { desc = "Reload current cargo workspace" })
	end,
}
