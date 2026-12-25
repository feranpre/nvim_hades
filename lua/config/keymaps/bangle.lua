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

return M
