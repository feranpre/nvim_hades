-- Listas en markdown / Quarto / R Markdown
--
--   Enter (insert)       nuevo elemento con la misma viñeta o el número
--                        siguiente; en un elemento vacío termina la lista
--                        (o lo saca un nivel si estaba anidado)
--   o / O (normal)       nuevo elemento debajo / encima
--   Tab / S-Tab (insert) anidar / desanidar el elemento
--   ,mn                  renumerar la lista del cursor
--
-- Las listas numeradas se renumeran solas al añadir, borrar, mover o
-- anidar elementos (se respeta el número con el que empieza cada lista).
-- Las casillas `- [ ]` / `- [x]` continúan como `- [ ]`.
-- Dentro de los bloques de código (```) no se hace nada.

local M = {}

---------------------------------------------------------------------------
-- Análisis de líneas
---------------------------------------------------------------------------

---@class ListItem
---@field indent string   sangría tal cual (espacios / tabuladores)
---@field width integer   ancho de la sangría
---@field ordered boolean
---@field bullet string?  "-", "*" o "+"
---@field num integer?
---@field delim string?   "." o ")"
---@field check string?   contenido de la casilla: " ", "x"...
---@field text string     texto tras la viñeta (y la casilla)
---@field prefix integer  bytes de sangría + viñeta + casilla

---@return ListItem?
function M.parse(line)
	if not line then
		return nil
	end

	local indent, bullet, sp, rest = line:match("^(%s*)([-*+])(%s?)(.*)$")
	local item
	if bullet and (sp ~= "" or rest == "") then
		-- "---" o "***" son líneas horizontales, no listas
		if rest:match("^[-*+%s]*$") and rest:find(bullet, 1, true) then
			return nil
		end
		item = { indent = indent, ordered = false, bullet = bullet, rest = rest, head = #indent + 1 + #sp }
	else
		local num, delim
		indent, num, delim, sp, rest = line:match("^(%s*)(%d+)([.)])(%s?)(.*)$")
		if not num or (sp == "" and rest ~= "") or #num > 9 then
			return nil
		end
		item = {
			indent = indent,
			ordered = true,
			num = tonumber(num),
			delim = delim,
			rest = rest,
			head = #indent + #num + 1 + #sp,
		}
	end

	item.width = vim.fn.strdisplaywidth(item.indent)

	local check, text = item.rest:match("^%[([ xX%-])%]%s?(.*)$")
	if check then
		item.check = check
		item.text = text
		item.prefix = #line - #text
	else
		item.text = item.rest
		item.prefix = item.head
	end
	item.rest, item.head = nil, nil

	return item
end

--- Viñeta (con sangría y casilla) de un elemento
local function marker(item)
	local m = item.ordered and (item.num .. item.delim .. " ") or (item.bullet .. " ")
	if item.check then
		m = m .. "[" .. item.check .. "] "
	end
	return item.indent .. m
end

-- Columna donde empieza el texto (sin casilla): ahí van los hijos
local function content_width(item)
	return item.width + (item.ordered and (#tostring(item.num) + 2) or 2)
end

local function indent_width(line)
	return vim.fn.strdisplaywidth(line:match("^%s*"))
end

local function is_fence(line)
	return line:match("^%s*```") or line:match("^%s*~~~")
end

--- ¿Está la fila (0-based) dentro de un bloque de código?
function M.in_code(bufnr, row)
	local inside = false
	for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, row, false)) do
		if is_fence(line) then
			inside = not inside
		end
	end
	return inside
end

---------------------------------------------------------------------------
-- Renumerar
---------------------------------------------------------------------------

-- Línea que puede formar parte de una lista: un elemento, una línea en
-- blanco o texto sangrado (continuación de un elemento)
local function in_list(line)
	if is_fence(line) then
		return false
	end
	return line:match("^%s*$") or M.parse(line) or line:match("^%s+%S")
end

--- Filas (0-based) de la lista que contiene `row`, o nil
local function list_region(lines, row)
	local i = row + 1
	if not lines[i] or not in_list(lines[i]) then
		return nil
	end

	local first, last = i, i
	while first > 1 and in_list(lines[first - 1]) do
		first = first - 1
	end
	while last < #lines and in_list(lines[last + 1]) do
		last = last + 1
	end

	-- Sin elementos no es una lista
	for j = first, last do
		if M.parse(lines[j]) then
			return first, last
		end
	end
	return nil
end

--- Renumera la lista que contiene la fila `row` (0-based). Devuelve los
--- cambios de longitud por fila para recolocar el cursor. Con `join`, el
--- cambio se une al paso de deshacer anterior (y si no se puede, no se toca).
function M.renumber(bufnr, row, join)
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	local first, last = list_region(lines, row)
	if not first then
		return {}
	end

	local stack = {} -- { width, ordered, delim, next }
	local changes = {}

	for i = first, last do
		local line = lines[i]
		local item = M.parse(line)

		if item then
			while #stack > 0 and stack[#stack].width > item.width do
				table.remove(stack)
			end

			local top = stack[#stack]
			if top and top.width == item.width and top.ordered == item.ordered and top.delim == item.delim then
				if item.ordered then
					if item.num ~= top.next then
						item.num = top.next
						local new = marker(item) .. item.text
						changes[i - 1] = #new - #line
						lines[i] = new
					end
					top.next = top.next + 1
				end
			else
				if top and top.width == item.width then
					table.remove(stack)
				end
				table.insert(stack, {
					width = item.width,
					ordered = item.ordered,
					delim = item.delim,
					next = item.ordered and item.num + 1 or nil,
				})
			end
		elseif line:match("%S") then
			-- Texto sangrado: cierra las listas que empiezan a su altura o más
			-- a la derecha (pertenece al elemento de un nivel superior)
			local w = indent_width(line)
			while #stack > 0 and stack[#stack].width >= w do
				table.remove(stack)
			end
		end
	end

	if join and next(changes) and not pcall(vim.cmd.undojoin) then
		return {}
	end

	for r in pairs(changes) do
		vim.api.nvim_buf_set_lines(bufnr, r, r + 1, false, { lines[r + 1] })
	end

	return changes
end

-- Renumera y mantiene el cursor en su sitio del texto
local function renumber_keep_cursor(bufnr)
	local cur = vim.api.nvim_win_get_cursor(0)
	local changes = M.renumber(bufnr, cur[1] - 1)
	local delta = changes[cur[1] - 1]
	if delta then
		vim.api.nvim_win_set_cursor(0, { cur[1], math.max(cur[2] + delta, 0) })
	end
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------

-- Teclas normales, delante de lo que quede por procesar
local function feed(keys)
	vim.api.nvim_feedkeys(vim.keycode(keys), "ni", false)
end

local function current(bufnr)
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	local line = vim.api.nvim_get_current_line()
	if M.in_code(bufnr, row - 1) then
		return nil
	end
	return M.parse(line), row - 1, col, line
end

-- Elemento hermano (misma sangría) o padre (menos sangría) más cercano
-- por encima de `row`
local function find_above(bufnr, row, pred)
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, row, false)
	for i = #lines, 1, -1 do
		local item = M.parse(lines[i])
		if item and pred(item) then
			return item
		end
		if not in_list(lines[i]) then
			return nil
		end
	end
	return nil
end

--- Elemento de la fila `row` con la sangría cambiada (+1 anida, -1
--- desanida), o nil si no se puede (el primero de una lista no se anida)
local function plan_shift(bufnr, row, dir)
	local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1]
	local item = M.parse(line)
	if not item then
		return nil
	end

	local new
	if dir > 0 then
		-- Hijo del hermano anterior: empieza donde empieza su texto
		local prev = find_above(bufnr, row, function(it)
			return it.width <= item.width
		end)
		if not prev or prev.width ~= item.width then
			return nil
		end
		local width = content_width(prev)
		new = vim.deepcopy(item)
		new.indent = string.rep(" ", width)
		new.width = width
		-- Si ya hay una sublista ahí, se adopta su tipo
		local sibling = find_above(bufnr, row, function(it)
			return it.width <= width
		end)
		if sibling and sibling.width == width then
			new.ordered, new.bullet, new.delim = sibling.ordered, sibling.bullet, sibling.delim
			new.num = sibling.num and sibling.num + 1
		elseif new.ordered then
			new.num = 1
		end
	else
		if item.width == 0 then
			return nil
		end
		local parent = find_above(bufnr, row, function(it)
			return it.width < item.width
		end)
		new = vim.deepcopy(item)
		if parent then
			new.indent, new.width = parent.indent, parent.width
			new.ordered, new.bullet, new.delim = parent.ordered, parent.bullet, parent.delim
			new.num = parent.num and parent.num + 1
		else
			new.indent, new.width = "", 0
		end
	end
	if new.ordered and not new.num then
		new.num, new.delim = 1, new.delim or "."
	end
	if not new.ordered and not new.bullet then
		new.bullet = "-"
	end
	return new
end

--- Cambia la sangría del elemento de la fila `row`: +1 anida, -1 desanida
local function shift(bufnr, row, col, dir)
	local new = plan_shift(bufnr, row, dir)
	if not new then
		return false
	end

	local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1]
	local text = marker(new) .. new.text
	vim.api.nvim_buf_set_lines(bufnr, row, row + 1, false, { text })
	vim.api.nvim_win_set_cursor(0, { row + 1, math.max(col + #text - #line, #marker(new)) })
	renumber_keep_cursor(bufnr)
	return true
end

-- Enter en modo insertar
function M.enter()
	local bufnr = vim.api.nvim_get_current_buf()
	local item, row, col, line = current(bufnr)

	-- Fuera de una lista, o con el cursor sobre la viñeta: Enter normal
	if not item or col < item.prefix then
		return feed("<CR>")
	end

	-- Elemento vacío: sale un nivel o termina la lista
	if item.text:match("^%s*$") then
		if item.width > 0 and shift(bufnr, row, col, -1) then
			return
		end
		vim.api.nvim_buf_set_lines(bufnr, row, row + 1, false, { "" })
		vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
		return
	end

	local before = line:sub(1, col):gsub("%s+$", "")
	local after = line:sub(col + 1):gsub("^%s+", "")

	-- Al final del elemento, el nuevo va detrás de sus líneas de
	-- continuación y sublistas (lo que está más sangrado que su texto)
	local at = row + 1
	if after == "" then
		local child = content_width(item)
		local count = vim.api.nvim_buf_line_count(bufnr)
		local probe = at
		while probe < count do
			local next_line = vim.api.nvim_buf_get_lines(bufnr, probe, probe + 1, false)[1]
			if next_line:match("^%s*$") or indent_width(next_line) < child then
				break
			end
			probe = probe + 1
			at = probe
		end
	end

	local new = vim.deepcopy(item)
	if new.ordered then
		new.num = new.num + 1
	end
	if new.check then
		new.check = " "
	end
	local prefix = marker(new)

	if at == row + 1 then
		vim.api.nvim_buf_set_lines(bufnr, row, row + 1, false, { before, prefix .. after })
	else
		vim.api.nvim_buf_set_lines(bufnr, at, at, false, { prefix })
	end
	vim.api.nvim_win_set_cursor(0, { at + 1, #prefix })
	renumber_keep_cursor(bufnr)
end

-- o / O en modo normal
function M.open(below)
	local bufnr = vim.api.nvim_get_current_buf()
	local item, row = current(bufnr)

	if not item or vim.v.count > 1 then
		return feed((vim.v.count > 1 and vim.v.count or "") .. (below and "o" or "O"))
	end

	local new = vim.deepcopy(item)
	if new.check then
		new.check = " "
	end
	if new.ordered and below then
		new.num = new.num + 1
	end
	local prefix = marker(new)
	local at = below and row + 1 or row

	vim.api.nvim_buf_set_lines(bufnr, at, at, false, { prefix })
	vim.api.nvim_win_set_cursor(0, { at + 1, #prefix })
	M.renumber(bufnr, at)
	vim.cmd("startinsert!")
end

---------------------------------------------------------------------------
-- Para el mapa de teclas de blink.cmp (lua/plugins/completion.lua)
--
-- blink.cmp es dueño de Enter y Tab en modo insertar; estas funciones van
-- en su lista de acciones y devuelven true si se encargan de la tecla. El
-- cambio se hace con vim.schedule porque blink las llama desde un mapeo
-- <expr>, donde no se puede editar el texto.
---------------------------------------------------------------------------

-- Elemento de lista bajo el cursor, en un buffer con listas activas
local function active_item()
	local bufnr = vim.api.nvim_get_current_buf()
	if not vim.b[bufnr].hades_lists then
		return nil
	end
	local item, row, col = current(bufnr)
	if not item or col < item.prefix then
		return nil
	end
	return item, row, col, bufnr
end

function M.blink_enter()
	if not active_item() then
		return false
	end
	vim.schedule(M.enter)
	return true
end

--- `at_marker`: solo con el cursor justo detrás de la viñeta ("2. |"),
--- para que Tab anide aunque esté abierto el menú de completado
function M.blink_tab(dir, at_marker)
	local item, row, col, bufnr = active_item()
	if not item or (at_marker and col ~= item.prefix) or not plan_shift(bufnr, row, dir) then
		return false
	end
	vim.schedule(function()
		local c = vim.api.nvim_win_get_cursor(0)
		shift(bufnr, c[1] - 1, c[2], dir)
	end)
	return true
end

-- Renumerar a mano (,mn)
function M.renumber_current()
	renumber_keep_cursor(vim.api.nvim_get_current_buf())
end

---------------------------------------------------------------------------
-- Activación por buffer
---------------------------------------------------------------------------

function M.setup(bufnr)
	local function map(mode, lhs, fn, desc)
		vim.keymap.set(mode, lhs, fn, { buffer = bufnr, desc = desc })
	end

	-- Enter / Tab / S-Tab en modo insertar: desde blink.cmp (M.blink_*)
	vim.b[bufnr].hades_lists = true

	map("n", "o", function()
		M.open(true)
	end, "Lista: elemento debajo")
	map("n", "O", function()
		M.open(false)
	end, "Lista: elemento encima")

	-- Renumerar tras borrar, pegar o mover líneas en modo normal. Se une al
	-- mismo paso de deshacer; justo después de deshacer no se toca nada
	-- para no estropear el rehacer.
	vim.api.nvim_create_autocmd("TextChanged", {
		buffer = bufnr,
		group = vim.api.nvim_create_augroup("HadesLists" .. bufnr, { clear = true }),
		callback = function()
			local row = vim.api.nvim_win_get_cursor(0)[1] - 1
			if M.in_code(bufnr, row) then
				return
			end
			M.renumber(bufnr, row, true)
			if row > 0 then
				M.renumber(bufnr, row - 1, true)
			end
		end,
	})
end

return M
