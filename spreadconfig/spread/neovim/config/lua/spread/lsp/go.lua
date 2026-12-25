return function()
	return function(bufnr, on_dir)
		if not require("spread.lsp").available("gopls") then
			return
		end
		local source = vim.api.nvim_get_runtime_file("lsp/gopls.lua", false)[1]
		if not source then
			return
		end
		-- Re-evaluate per query so GOROOT/GOMODCACHE state does not leak between roots.
		return dofile(source).root_dir(bufnr, on_dir)
	end
end
