-- Ventana de la consola de R "fija":
--
-- * La ventana donde está la consola de R (R.nvim) solo muestra la consola.
--   Si algo intenta abrir otro buffer en ella (:e, <S-h>/<S-l>, Telescope,
--   oil...), ese buffer se abre en la otra ventana y la consola vuelve a su
--   sitio.
-- * <leader>bd (M.delete) cierra el buffer sin cerrar ventanas: en su ventana
--   se pone otro buffer (o uno vacío), así la consola de R no se queda sola
--   ni desaparece. Desde la propia consola no hace nada.

local M = {}

local api = vim.api

local function r_buf()
	local ok, term = pcall(require, "r.term.builtin")
	if not ok then
		return nil
	end
	local b = term.get_buf_nr()
	if b and api.nvim_buf_is_valid(b) then
		return b
	end
end

local function is_console(buf)
	return buf ~= nil and buf == r_buf()
end

local function is_float(win)
	return api.nvim_win_get_config(win).relative ~= ""
end

-- Buffer de consola al que está fijada la ventana (o nil)
local function pinned(win)
	local b = vim.w[win].hades_console_buf
	if b and api.nvim_buf_is_valid(b) and vim.bo[b].buftype == "terminal" then
		return b
	end
end

-- ¿Es la ventana de una consola? (fijada o mostrando la de R)
function M.is_console_win(win)
	win = win or api.nvim_get_current_win()
	return pinned(win) ~= nil or is_console(api.nvim_win_get_buf(win))
end

-- Marca las ventanas que muestran la consola de R
local function pin_windows()
	local rb = r_buf()
	if not rb then
		return
	end
	for _, win in ipairs(api.nvim_list_wins()) do
		if not is_float(win) and api.nvim_win_get_buf(win) == rb then
			vim.w[win].hades_console_buf = rb
		end
	end
end

-- Ventana normal (no consola, no flotante) donde abrir buffers: la anterior
-- si vale; si no, la primera que haya; si no hay ninguna, se crea a la
-- izquierda de la consola
local function editor_win(from)
	local function ok(w)
		return w ~= from and api.nvim_win_is_valid(w) and not is_float(w) and not M.is_console_win(w)
	end
	local prev = vim.fn.win_getid(vim.fn.winnr("#"))
	if prev ~= 0 and ok(prev) then
		return prev
	end
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		if ok(w) then
			return w
		end
	end
	return api.nvim_win_call(from, function()
		vim.cmd("noautocmd aboveleft vsplit")
		return api.nvim_get_current_win()
	end)
end

-- Un buffer distinto ha entrado en la ventana de la consola: devolverlo
-- a la ventana de edición y poner la consola otra vez
local function rescue(win, buf)
	local console = pinned(win)
	if not console or buf == console or is_float(win) then
		return
	end
	vim.schedule(function()
		if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win) ~= buf then
			return
		end
		if not api.nvim_buf_is_valid(console) then
			vim.w[win].hades_console_buf = nil
			return
		end
		local cursor = api.nvim_win_get_cursor(win)
		local target = editor_win(win)
		api.nvim_win_set_buf(target, buf)
		pcall(api.nvim_win_set_cursor, target, cursor)
		api.nvim_win_set_buf(win, console)
		api.nvim_set_current_win(target)
		vim.cmd("stopinsert")
	end)
end

-- Si se está en la consola, pasar antes a la ventana de edición (para
-- <S-h>/<S-l>: cambiar de buffer desde la consola cambia el del editor)
function M.focus_editor()
	local win = api.nvim_get_current_win()
	if M.is_console_win(win) and not is_float(win) then
		vim.cmd("stopinsert")
		api.nvim_set_current_win(editor_win(win))
	end
end

-- Cerrar el buffer actual sin tocar las ventanas
function M.delete(opts)
	opts = opts or {}
	local win = api.nvim_get_current_win()
	if M.is_console_win(win) then
		vim.notify("Esta es la consola de R: <leader>bd no la cierra", vim.log.levels.INFO)
		return
	end
	require("snacks").bufdelete(vim.tbl_extend("force", { buf = api.nvim_win_get_buf(win) }, opts))
end

-- Para bufferline: cerrar un buffer concreto sin tocar las ventanas
function M.delete_buf(buf)
	if is_console(buf) then
		return
	end
	require("snacks").bufdelete({ buf = buf, force = true })
end

function M.setup()
	local group = api.nvim_create_augroup("hades_console_win", { clear = true })

	api.nvim_create_autocmd({ "WinEnter", "BufWinEnter" }, {
		group = group,
		callback = function(ev)
			pin_windows()
			if ev.event == "BufWinEnter" then
				rescue(api.nvim_get_current_win(), ev.buf)
			end
		end,
	})

	-- R.nvim abre la terminal y después guarda su número de buffer
	api.nvim_create_autocmd("TermOpen", {
		group = group,
		callback = function()
			vim.defer_fn(pin_windows, 200)
		end,
	})
end

return M
