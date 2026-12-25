local keys = require("config.utils.keymaps")

local M = {}

local function bangle(fn)
	return function()
		require("config.utils.bangle")[fn]()
	end
end

-- Archivos JavaScript de una app de Bangle.js 2 (config.utils.bangle)
function M.setup(buf)
	keys.buffer_group(buf, "n", "<localleader>r", "[r]un Bangle.js")

	keys.buffer(buf, "n", "<localleader>rr", bangle("run"), "[r]un on watch (resend on save)")
	keys.buffer(buf, "n", "<localleader>ri", bangle("install"), "[i]nstall on watch")
	keys.buffer(buf, "n", "<localleader>re", bangle("emulator"), "open [e]mulator")

	keys.buffer(buf, "n", "<localleader>rs", bangle("console"), "[s]tart watch console")
	keys.buffer(buf, "n", "<localleader>rq", bangle("close"), "[q]uit watch console")

	keys.buffer(buf, "n", "<localleader>rl", bangle("send_line"), "run [l]ine")
	keys.buffer(buf, "x", "<localleader>rl", bangle("send_selection"), "run selected [l]ines")
	keys.buffer(buf, "n", "<S-Enter>", bangle("send_line"), "run current line")
end

-- Consola del reloj. En una terminal todas las teclas van al programa, también
-- <Esc> y <C-h>, así que hay que reservarlas aquí
function M.setup_console(buf)
	keys.buffer(buf, "t", "<Esc>", "<C-\\><C-n>", "normal mode")

	-- Cambiar de ventana sin pasar por modo normal; al volver se sigue
	-- escribiendo donde se estaba
	for _, dir in ipairs({ "h", "j", "k", "l" }) do
		keys.buffer(buf, "t", "<C-" .. dir .. ">", function()
			local win = vim.api.nvim_get_current_win()
			vim.cmd.wincmd(dir)
			vim.b[buf].bangle_insert = vim.api.nvim_get_current_win() ~= win
		end, "move to window (" .. dir .. ")")
	end

	vim.api.nvim_create_autocmd("WinEnter", {
		buffer = buf,
		callback = function()
			if vim.b[buf].bangle_insert then
				vim.b[buf].bangle_insert = false
				vim.cmd.startinsert()
			end
		end,
	})

	keys.buffer(buf, "n", "<localleader>rq", bangle("close"), "[q]uit watch console")
end

return M
