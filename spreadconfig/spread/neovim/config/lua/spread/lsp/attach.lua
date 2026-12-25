local group = vim.api.nvim_create_augroup("lsp-document-highlight", { clear = true })

local function supports(buf, method, except)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, method = method })) do
		if client.id ~= except then
			return true
		end
	end
	return false
end

local function refresh(buf, departing)
	local methods = vim.lsp.protocol.Methods
	vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
	if supports(buf, methods.textDocument_documentHighlight, departing) then
		vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
			buffer = buf,
			group = group,
			callback = vim.lsp.buf.document_highlight,
		})
		vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
			buffer = buf,
			group = group,
			callback = vim.lsp.buf.clear_references,
		})
	elseif departing then
		vim.api.nvim_buf_call(buf, vim.lsp.buf.clear_references)
	end

	if supports(buf, methods.textDocument_inlayHint, departing) then
		vim.keymap.set("n", "<leader>th", function()
			local filter = { bufnr = buf }
			vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
		end, { buffer = buf, desc = "LSP: Toggle inlay hints" })
	elseif departing then
		pcall(vim.keymap.del, "n", "<leader>th", { buffer = buf })
	end
end

vim.api.nvim_create_autocmd("LspDetach", {
	callback = function(event)
		refresh(event.buf, event.data.client_id)
	end,
})

return function(event)
	local buf = event.buf
	local map = function(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
	end

	map({ "n", "x" }, "gra", "<CMD>FzfLua lsp_code_actions<CR>", "LSP: Code actions")
	map("n", "grr", "<CMD>FzfLua lsp_references<CR>", "LSP: References")
	map("n", "gri", "<CMD>FzfLua lsp_implementations<CR>", "LSP: Implementations")
	map("n", "gd", "<CMD>FzfLua lsp_definitions<CR>", "LSP: Definition")
	map("n", "gD", "<CMD>FzfLua lsp_declarations<CR>", "LSP: Declaration")
	map("n", "<leader>q", "<CMD>FzfLua diagnostics_document<CR>", "LSP: Document diagnostics")
	map("n", "<leader>D", vim.diagnostic.open_float, "LSP: Show diagnostics")

	refresh(buf)
end
