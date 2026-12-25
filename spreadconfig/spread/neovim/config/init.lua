-- Pure Lua Neovim entrypoint (repo-link -> ~/.config/nvim).
-- Core options and keymaps load before lazy.nvim so <leader> is fixed early.

require("spread.core")
require("spread.keymaps")

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local out = vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		"https://github.com/folke/lazy.nvim.git",
		lazypath,
	})
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
		}, true, {})
		return
	end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	spec = {
		{ import = "spread.plugins" },
	},
	lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json",
	install = { colorscheme = { "vscode" } },
	change_detection = { notify = false },
	rocks = { enabled = false },
})
