--
-- ~/.config/nvim/lua/config/autocmds.lua

local augroup = vim.api.nvim_create_augroup

local general = augroup("General", {
	clear = true,
})

-- Highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
	group = general,

	callback = function()
		vim.highlight.on_yank()
	end,
})

-- Remove trailing whitespace before saving
vim.api.nvim_create_autocmd("BufWritePre", {
	group = general,
	pattern = "*",

	callback = function()
		local view = vim.fn.winsaveview()

		vim.cmd([[%s/\s\+$//e]])

		vim.fn.winrestview(view)
	end,
})

---------------------------------------------------------------------------
-- Filetype-specific configuration
---------------------------------------------------------------------------

vim.api.nvim_create_autocmd("FileType", {
	group = general,

	callback = function(args)
		local buf = args.buf
		local ft = vim.bo[buf].filetype

		-- Generic folding keymaps
		require("config.keymaps.folding").setup(buf)

		-- Markdown-style section folding
		if ft == "markdown" or ft == "quarto" or ft == "rmd" then
			require("config.utils.markdown_folding").setup()

			-- Texto: líneas partidas por palabras, ortografía, formato, índice
			require("config.utils.prose").setup(buf)

			-- Listas: continuar, anidar y renumerar solas
			require("config.utils.lists").setup(buf)
		end

		-- R
		if ft == "r" then
			-- Convención de R (tidyverse, air, lintr): 2 espacios
			vim.bo[buf].shiftwidth = 2
			vim.bo[buf].tabstop = 2
			vim.bo[buf].softtabstop = 2

			require("config.keymaps.r").setup(buf)

			-- Code actions propias (líneas largas, llaves en funciones)
			require("config.utils.r_actions").attach(buf)

		-- Quarto / R Markdown
		elseif ft == "quarto" or ft == "rmd" then
			require("config.keymaps.quarto").setup(buf)

			-- Code actions de R dentro de los bloques ```{r}
			require("config.utils.r_actions").attach(buf)

		-- Markdown
		elseif ft == "markdown" then
			require("config.keymaps.markdown").setup(buf)

		-- JavaScript: solo si es de una app de Bangle.js
		elseif ft == "javascript" then
			require("config.utils.bangle").attach(buf)

		-- Ren'Py
		elseif ft == "renpy" then
			require("config.utils.renpy").attach(buf)
		end
	end,
})
