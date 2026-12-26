vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.have_nerd_font = true
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.showmode = false
opt.clipboard = "unnamedplus"
opt.breakindent = true
opt.undofile = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.expandtab = true
opt.smartindent = true
opt.ignorecase = true
opt.smartcase = true
opt.signcolumn = "yes"
opt.updatetime = 250
opt.timeoutlen = 300
opt.splitright = true
opt.splitbelow = true
opt.list = true
opt.cursorline = true
opt.scrollback = 50000
opt.scrolloff = 10
opt.confirm = true
opt.wrap = false
opt.foldlevelstart = 99
opt.backupskip:append({ "/var/tmp/*", "/dev/shm/*" })

vim.api.nvim_create_autocmd("BufReadPost", {
	callback = function(event)
		local lines = vim.api.nvim_buf_line_count(event.buf)
		local bytes = vim.api.nvim_buf_get_offset(event.buf, lines)
		if bytes > 1536 * 1024 or lines > 50000 or bytes > 1000 * lines then
			vim.b[event.buf].completion = false
			vim.cmd.setfiletype("bigfile")
		end
	end,
})

vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
	pattern = { "/tmp/*", "/var/tmp/*", "/dev/shm/*" },
	callback = function(event)
		vim.bo[event.buf].undofile = false
		vim.bo[event.buf].swapfile = false
		-- Global: disables shada writes for the rest of the session.
		vim.opt.shada = ""
	end,
})

local yank_group = vim.api.nvim_create_augroup("highlight-yank", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	group = yank_group,
	callback = function()
		vim.hl.hl_op()
	end,
})
