-- config/utils/renpy.lua
--
-- Programar juegos de Ren'Py (atajos en config.keymaps.renpy).
--
-- Un proyecto es una carpeta con game/ y al menos un .rpy dentro. El juego se
-- lanza con el SDK oficial (renpy.sh), que se busca en este orden:
--
--   1. Hades.renpy.sdk (lua/config/hades.lua)
--   2. la variable de entorno RENPY_SDK
--   3. la carpeta renpy-*-sdk más nueva de ~ o de /opt
--
-- Resaltado: parser "renpy" de treesitter (lua/plugins/treesitter.lua), con
-- las consultas de queries/renpy. LSP y formato: renpy-language-server, que no
-- está en Mason; lo instala :RenpyInstall con uv.
local M = {}

local uv = vim.uv
local fs = vim.fs

local SERVER = "renpy-language-server"

-- Versión probada con esta configuración (el proyecto está en alfa)
local SERVER_VERSION = "0.3.1"

local function notify(msg, level)
	vim.notify("Ren'Py: " .. msg, level or vim.log.levels.INFO)
end

---------------------------------------------------------------------------
-- Proyecto y SDK
---------------------------------------------------------------------------

-- Carpeta del juego a la que pertenece un archivo o una carpeta (o nil)
function M.root(path)
	if not path or path == "" or path:match("^%w+://") then
		return nil
	end

	path = fs.normalize(path)

	local dirs = { path }
	for dir in fs.parents(path) do
		table.insert(dirs, dir)
	end

	for _, dir in ipairs(dirs) do
		local game = fs.joinpath(dir, "game")

		if vim.fn.isdirectory(game) == 1 and #vim.fn.glob(game .. "/*.rpy", true, true) > 0 then
			return dir
		end
	end
end

local function current_root()
	local root = M.root(vim.api.nvim_buf_get_name(0)) or M.root(vim.fn.getcwd())

	if not root then
		notify("aquí no hay ningún proyecto (falta game/ con algún .rpy)", vim.log.levels.WARN)
	end

	return root
end

-- renpy.sh del SDK (o nil, con aviso)
function M.launcher()
	local dirs = {}

	for _, dir in ipairs({ (Hades.renpy or {}).sdk or "", vim.env.RENPY_SDK or "" }) do
		if dir ~= "" then
			table.insert(dirs, fs.normalize(dir))
		end
	end

	local found = {}
	for _, base in ipairs({ vim.env.HOME, "/opt" }) do
		vim.list_extend(found, vim.fn.glob(base .. "/renpy-*-sdk", true, true))
	end

	local function version(dir)
		return vim.version.parse(fs.basename(dir):match("%d[%d.]*%d") or "0", { strict = false }) or { 0, 0, 0 }
	end

	table.sort(found, function(a, b)
		return vim.version.gt(version(a), version(b))
	end)

	for _, dir in ipairs(vim.list_extend(dirs, found)) do
		local sh = fs.joinpath(dir, "renpy.sh")

		if vim.fn.executable(sh) == 1 then
			return sh
		end
	end

	notify(
		"no encuentro el SDK. Descomprímelo en tu carpeta personal (~/renpy-…-sdk) o indica dónde está en RENPY_SDK",
		vim.log.levels.ERROR
	)
end

---------------------------------------------------------------------------
-- Errores en la lista quickfix
---------------------------------------------------------------------------

local function set_quickfix(title, items)
	vim.fn.setqflist({}, " ", { title = title, items = items })

	if #items > 0 then
		vim.cmd("botright copen")
		vim.cmd.wincmd("p")
	else
		vim.cmd.cclose()
	end
end

-- Errores que Ren'Py deja en errors.txt (sintaxis) y traceback.txt (al
-- ejecutar), si son de esta vez y de archivos del proyecto
local function report_items(root, since)
	local items, seen = {}, {}

	for _, name in ipairs({ "errors.txt", "traceback.txt" }) do
		local path = fs.joinpath(root, name)
		local stat = uv.fs_stat(path)
		local lines = {}

		if stat and stat.mtime.sec >= since then
			for _, line in ipairs(vim.fn.readfile(path)) do
				-- Lo que sigue repite el error con las llamadas internas
				if line:match("^%-%- Full Traceback") then
					break
				end
				table.insert(lines, line)
			end
		end

		-- El mensaje de traceback.txt ("NameError: ...") va en su última línea
		local message = ""
		for _, line in ipairs(lines) do
			if line:match("^[%w_.]+: ") then
				message = line
			end
		end

		for _, line in ipairs(lines) do
			local file, lnum, text = line:match('File "(game/[^"]+)", line (%d+):?%s*(.*)')
			local key = file and file .. ":" .. lnum

			if key and not seen[key] then
				seen[key] = true
				table.insert(items, {
					filename = fs.joinpath(root, file),
					lnum = tonumber(lnum),
					text = name == "errors.txt" and text or message,
					type = "E",
				})
			end
		end
	end

	return items
end

-- Líneas "game/script.rpy:12 mensaje" del informe de lint
local function lint_items(root, output)
	local items = {}

	for line in output:gmatch("[^\r\n]+") do
		local file, lnum, text = line:match("^(game/.-%.rpym?):(%d+)%s+(.*)$")

		if file then
			table.insert(items, {
				filename = fs.joinpath(root, file),
				lnum = tonumber(lnum),
				text = text,
				type = "W",
			})
		end
	end

	return items
end

---------------------------------------------------------------------------
-- Ejecutar y revisar
---------------------------------------------------------------------------

-- Juego en marcha: { process, stopped }
local session = {}

function M.stop()
	if session.process and not session.process:is_closing() then
		session.stopped = true
		session.process:kill("sigterm")
	end

	session = {}
end

local function start(root, args)
	local sh = M.launcher()

	if not sh then
		return
	end

	vim.cmd("silent wall")

	-- Solo un juego a la vez: el anterior se cierra antes
	M.stop()

	local since = os.time()
	local current = {}
	session = current

	current.process = vim.system(
		vim.list_extend({ sh, root }, args),
		{ cwd = root, text = true },
		vim.schedule_wrap(function(result)
			if current.stopped then
				return
			end

			local items = report_items(root, since)

			if #items > 0 then
				set_quickfix("Ren'Py", items)
				notify("el juego ha dado errores (lista quickfix)", vim.log.levels.ERROR)
			elseif result.code ~= 0 then
				notify(
					"ha terminado con código " .. result.code .. "\n" .. vim.trim(result.stderr or ""),
					vim.log.levels.ERROR
				)
			end
		end)
	)
end

function M.run()
	local root = current_root()

	if root then
		start(root, { "run" })
	end
end

-- Arranca el juego justo antes de la línea del cursor
function M.warp()
	local root = current_root()

	if not root then
		return
	end

	local file = fs.normalize(vim.api.nvim_buf_get_name(0))

	if not vim.startswith(file, root .. "/game/") then
		notify("el archivo no está en game/", vim.log.levels.WARN)
		return
	end

	start(root, { "run", "--warp", file:sub(#root + 2) .. ":" .. vim.fn.line(".") })
end

function M.lint()
	local root = current_root()
	local sh = root and M.launcher()

	if not sh then
		return
	end

	vim.cmd("silent wall")
	notify("revisando el proyecto...")

	local since = os.time()

	vim.system(
		{ sh, root, "lint" },
		{ cwd = root, text = true },
		vim.schedule_wrap(function(result)
			local items = lint_items(root, result.stdout or "")
			vim.list_extend(items, report_items(root, since))
			set_quickfix("Ren'Py lint", items)

			if #items > 0 then
				notify(#items .. " avisos (lista quickfix)", vim.log.levels.WARN)
			elseif result.code ~= 0 then
				notify(
					"la revisión ha fallado:\n" .. vim.trim((result.stderr or "") .. (result.stdout or "")),
					vim.log.levels.ERROR
				)
			else
				notify("sin avisos")
			end
		end)
	)
end

---------------------------------------------------------------------------
-- Editor
---------------------------------------------------------------------------

-- Tras una línea acabada en ":" se añade un nivel; si no, se sigue igual
function M.indentexpr()
	local prev = vim.fn.prevnonblank(vim.v.lnum - 1)

	if prev == 0 then
		return 0
	end

	local line = vim.fn.getline(prev)
	local indent = vim.fn.indent(prev)

	if line:match(":%s*$") and not line:match("^%s*#") then
		return indent + vim.fn.shiftwidth()
	end

	return indent
end

function M.attach(buf)
	vim.bo[buf].commentstring = "# %s"
	vim.bo[buf].smartindent = false
	vim.bo[buf].indentexpr = "v:lua.require'config.utils.renpy'.indentexpr()"
	-- Solo al abrir línea: que escribir ":" no mueva la línea actual
	vim.bo[buf].indentkeys = "o,O"

	vim.wo.foldmethod = "indent"
	vim.wo.foldenable = true
	vim.wo.foldlevel = 99

	require("config.keymaps.renpy").setup(buf)
end

-- :RenpyInstall: instala el servidor de lenguaje en la versión probada
function M.install_tools()
	if vim.fn.executable("uv") == 0 then
		notify("falta uv (`sudo pacman -S uv`)", vim.log.levels.ERROR)
		return
	end

	notify("instalando " .. SERVER .. "...")

	vim.system(
		{ "uv", "tool", "install", "--force", SERVER .. "==" .. SERVER_VERSION },
		{ text = true },
		vim.schedule_wrap(function(result)
			if result.code ~= 0 then
				notify("uv falló:\n" .. (result.stderr or ""), vim.log.levels.ERROR)
			elseif vim.fn.executable(SERVER) == 0 then
				notify("instalado, pero ~/.local/bin no está en el PATH", vim.log.levels.WARN)
			else
				vim.lsp.enable("renpy")
				notify(SERVER .. " instalado")
			end
		end)
	)
end

function M.setup()
	vim.filetype.add({
		extension = {
			rpy = "renpy",
			rpym = "renpy",
		},
	})

	vim.lsp.config("renpy", {
		cmd = { SERVER },
		filetypes = { "renpy" },

		root_dir = function(buf, on_dir)
			local name = vim.api.nvim_buf_get_name(buf)
			on_dir(M.root(name) or fs.dirname(name))
		end,
	})

	if vim.fn.executable(SERVER) == 1 then
		vim.lsp.enable("renpy")
	end

	vim.api.nvim_create_user_command("RenpyInstall", M.install_tools, {
		desc = "Ren'Py: instalar el servidor de lenguaje",
	})
end

return M
