local keys = require("config.utils.keymaps")

local M = {}

local function renpy(fn)
	return function()
		require("config.utils.renpy")[fn]()
	end
end

-- Archivos .rpy (config.utils.renpy)
function M.setup(buf)
	keys.buffer_group(buf, "n", "<localleader>r", "[r]un Ren'Py")

	keys.buffer(buf, "n", "<localleader>rr", renpy("run"), "[r]un game")
	keys.buffer(buf, "n", "<localleader>rw", renpy("warp"), "[w]arp to cursor line")
	keys.buffer(buf, "n", "<localleader>rc", renpy("lint"), "[c]heck project (lint)")
	keys.buffer(buf, "n", "<localleader>rq", renpy("stop"), "[q]uit game")
end

return M
