-- config/utils/bangle.lua
--
-- Programar para Bangle.js 2 (atajos en config.keymaps.bangle).
--
-- Un proyecto es una carpeta con un metadata.json que nombra BANGLEJS2 (el
-- mismo formato que usa https://github.com/espruino/BangleApps):
--
--   app.js / widget.js   el código
--   app-icon.js          el icono, tal como lo espera el cargador de apps
--   metadata.json        nombre, versión y archivos que van al reloj
--   jsconfig.json        para el LSP (ts_ls): incluye los tipos de .bangle
--   .bangle/             tipos de la API; se enlaza sola y no va a git
--
-- Con el reloj se habla con la herramienta oficial `espruino` (npm), por
-- Bluetooth. Solo puede haber una conexión a la vez, así que cada acción
-- cierra la anterior.
local M = {}

local uv = vim.uv
local fs = vim.fs

local TEMPLATES = fs.joinpath(vim.fn.stdpath("config"), "scripts", "templates", "bangle")
local DATA = fs.joinpath(vim.fn.stdpath("data"), "bangle")
local REPO = fs.joinpath(DATA, "BangleApps")
local TYPES = fs.joinpath(REPO, "typescript", "types")
local CLI = fs.joinpath(DATA, "cli")
local EMULATOR = "https://www.espruino.com/ide/?emulator"

local function notify(msg, level)
	vim.notify("Bangle.js: " .. msg, level or vim.log.levels.INFO)
end

local function exists(path)
	return uv.fs_stat(path) ~= nil
end

local function read(path)
	local fd = io.open(path, "rb")

	if not fd then
		return nil
	end

	local content = fd:read("*a")
	fd:close()

	return content
end

local function write(path, content)
	vim.fn.mkdir(fs.dirname(path), "p")

	local fd = assert(io.open(path, "wb"))
	fd:write(content)
	fd:close()
end

---------------------------------------------------------------------------
-- Proyecto
---------------------------------------------------------------------------

-- Carpeta de la app a la que pertenece un archivo o una carpeta (o nil)
function M.root(path)
	if not path or path == "" or path:match("^%w+://") then
		return nil
	end

	local found = fs.find("metadata.json", { path = path, upward = true, type = "file" })[1]
	local content = found and read(found)

	if content and content:find("BANGLEJS2", 1, true) then
		return fs.dirname(found)
	end
end

local function current_root()
	local root = M.root(vim.api.nvim_buf_get_name(0)) or M.root(vim.fn.getcwd())

	if not root then
		notify("aquí no hay ninguna app (falta metadata.json). <leader>p y Ctrl-n para crear una", vim.log.levels.WARN)
	end

	return root
end

local function metadata(root)
	local ok, app = pcall(vim.json.decode, read(fs.joinpath(root, "metadata.json")), { luanil = { object = true } })

	if not ok or type(app) ~= "table" or not app.id then
		notify("metadata.json no es un JSON válido o le falta el id", vim.log.levels.ERROR)
		return nil
	end

	return app
end

-- Archivos de metadata.json que van a un Bangle.js 2
local function storage_files(app)
	return vim.tbl_filter(function(f)
		return not f.supports or vim.tbl_contains(f.supports, "BANGLEJS2")
	end, app.storage or {})
end

-- Archivo local del programa principal (<id>.app.js); los widgets no tienen
local function main_file(root, app)
	for _, f in ipairs(storage_files(app)) do
		if f.name == app.id .. ".app.js" and f.url then
			return fs.joinpath(root, f.url)
		end
	end
end

---------------------------------------------------------------------------
-- Instalación: tipos de la API y herramienta espruino
---------------------------------------------------------------------------

-- Enlaza los tipos en .bangle/ (si el proyecto los usa y no están)
local function link_types(root)
	local dir = fs.joinpath(root, ".bangle")

	vim.fn.mkdir(dir, "p")
	write(fs.joinpath(dir, ".gitignore"), "*\n")
	write(fs.joinpath(dir, "modulos.d.ts"), read(fs.joinpath(TEMPLATES, "modulos.d.ts")))

	local link = fs.joinpath(dir, "types")

	-- Un enlace roto (proyecto copiado de otro ordenador) se rehace
	if uv.fs_lstat(link) and not exists(link) then
		uv.fs_unlink(link)
	end

	if not exists(link) then
		local ok, err = uv.fs_symlink(TYPES, link, { dir = true })

		if not ok then
			notify("no se pudieron enlazar los tipos: " .. err, vim.log.levels.ERROR)
		end
	end
end

-- Descarga (o actualiza) los tipos oficiales, que están en BangleApps. Solo
-- se baja esa carpeta, no las aplicaciones.
local downloading = false

local function download_types(callback)
	if downloading then
		return
	end

	downloading = true
	vim.fn.mkdir(DATA, "p")

	local steps

	if exists(fs.joinpath(REPO, ".git")) then
		steps = { { "git", "-C", REPO, "pull", "-q", "--depth", "1", "--rebase" } }
	else
		steps = {
			{
				"git",
				"clone",
				"-q",
				"--depth",
				"1",
				"--filter=blob:none",
				"--sparse",
				"https://github.com/espruino/BangleApps",
				REPO,
			},
		}
	end

	table.insert(steps, { "git", "-C", REPO, "sparse-checkout", "set", "typescript/types" })

	local function step(i)
		if not steps[i] then
			downloading = false
			callback()
			return
		end

		vim.system(
			steps[i],
			{ text = true },
			vim.schedule_wrap(function(result)
				if result.code ~= 0 then
					downloading = false
					notify("no se pudieron descargar los tipos:\n" .. (result.stderr or ""), vim.log.levels.ERROR)
					return
				end

				step(i + 1)
			end)
		)
	end

	step(1)
end

-- Al abrir un archivo del proyecto: que estén los tipos
function M.ensure_types(root)
	local jsconfig = read(fs.joinpath(root, "jsconfig.json"))

	if not jsconfig or not jsconfig:find(".bangle/types", 1, true) then
		return
	end

	if exists(TYPES) then
		if not exists(fs.joinpath(root, ".bangle", "types")) then
			link_types(root)
		end
		return
	end

	notify("descargando los tipos de la API...")
	download_types(function()
		link_types(root)
		notify("tipos de la API listos")
	end)
end

local function espruino()
	local own = fs.joinpath(CLI, "node_modules", ".bin", "espruino")

	if vim.fn.executable(own) == 1 then
		return own
	elseif vim.fn.executable("espruino") == 1 then
		return "espruino"
	end

	notify("falta la herramienta espruino. Instálala con :BangleInstall", vim.log.levels.WARN)
end

-- :BangleInstall: instala o actualiza los tipos y la herramienta espruino
function M.install_tools()
	download_types(function()
		notify("tipos de la API actualizados")
	end)

	if vim.fn.executable("npm") == 0 then
		notify("falta npm (p. ej. `sudo pacman -S nodejs npm`)", vim.log.levels.ERROR)
		return
	end

	vim.fn.mkdir(CLI, "p")
	notify("instalando espruino con npm (puede tardar un par de minutos)...")

	vim.system(
		{ "npm", "install", "--prefix", CLI, "--no-audit", "--no-fund", "espruino@latest" },
		{ text = true },
		vim.schedule_wrap(function(result)
			if result.code == 0 then
				notify("herramienta espruino instalada")
			else
				notify("npm falló:\n" .. (result.stderr or ""), vim.log.levels.ERROR)
			end
		end)
	)
end

---------------------------------------------------------------------------
-- Terminal conectada al reloj
---------------------------------------------------------------------------

-- Sesión actual: { job, buf, win, watch = archivo que se reenvía al guardar }
local session = {}

local function running()
	return session.job ~= nil and vim.fn.jobwait({ session.job }, 0)[1] == -1
end

local function open_window(buf)
	if session.win and vim.api.nvim_win_is_valid(session.win) then
		vim.api.nvim_win_set_buf(session.win, buf)
		return
	end

	session.win = vim.api.nvim_open_win(buf, false, {
		split = "right",
		win = -1,
		width = math.floor(vim.o.columns * 0.4),
	})
	vim.wo[session.win].number = false
	vim.wo[session.win].relativenumber = false
	vim.wo[session.win].signcolumn = "no"
end

-- BlueZ (Linux) deja el reloj conectado aunque espruino termine, y si otro
-- programa (el IDE web, por ejemplo) también lo está escuchando, lo que manda
-- el reloj llega repetido: al escribir B sale BB. Se corta toda conexión
-- anterior. Con una dirección tcp:// o en otros sistemas no hace nada.
local function disconnect_watch(wait)
	local device = ((Hades.bangle or {}).device or "Bangle.js"):lower()

	if vim.fn.executable("bluetoothctl") == 0 or device:match("^tcp://") then
		return
	end

	local result = vim.system({ "bluetoothctl", "devices", "Connected" }, { text = true }):wait(2000)

	for line in (result.stdout or ""):gmatch("[^\r\n]+") do
		local address, name = line:match("Device (%x%x:%x%x:%x%x:%x%x:%x%x:%x%x) (.*)")

		if address and (address:lower() == device or name:lower():find(device, 1, true)) then
			local job = vim.system({ "bluetoothctl", "disconnect", address }, { detach = not wait })

			if wait then
				job:wait(5000)
			end
		end
	end
end

function M.stop()
	if running() then
		vim.fn.jobstop(session.job)
		-- Hasta que no acaba, el Bluetooth sigue ocupado
		vim.fn.jobwait({ session.job }, 3000)
		disconnect_watch(false)
	end

	session.job = nil
	session.watch = nil
end

function M.close()
	M.stop()

	if session.win and vim.api.nvim_win_is_valid(session.win) then
		pcall(vim.api.nvim_win_close, session.win, true)
	end

	if session.buf and vim.api.nvim_buf_is_valid(session.buf) then
		vim.api.nvim_buf_delete(session.buf, { force = true })
	end

	session = {}
end

local function device_args()
	local conf = Hades.bangle or {}
	local device = conf.device or "Bangle.js"
	local args = {}

	-- Dirección (aa:bb:cc:dd:ee:ff, tcp://...) o parte del nombre
	if device:match("^%x%x:%x%x:%x%x:%x%x:%x%x:%x%x$") or device:match("^tcp://") then
		vim.list_extend(args, { "-p", device })
	else
		vim.list_extend(args, { "-d", device })
	end

	-- Recién desconectado, el reloj tarda un poco en volver a anunciarse
	vim.list_extend(args, { "--scan-timeout", "10" })

	return vim.list_extend(args, conf.args or {})
end

---@param args string[] argumentos de espruino, además de los del reloj
---@param opts { cwd?: string, watch?: string, on_exit?: fun(output: string) }
local function start(args, opts)
	local bin = espruino()

	if not bin then
		return false
	end

	M.stop()
	disconnect_watch(true)

	local old = session.buf
	local buf = vim.api.nvim_create_buf(false, true)

	require("config.keymaps.bangle").setup_console(buf)

	open_window(buf)

	if old and vim.api.nvim_buf_is_valid(old) then
		vim.api.nvim_buf_delete(old, { force = true })
	end

	local cmd = vim.list_extend({ bin }, device_args())
	vim.list_extend(cmd, args)

	local job
	local seen = "" -- lo último que ha salido; nil cuando ya se ha avisado
	vim.api.nvim_win_call(session.win, function()
		job = vim.fn.jobstart(cmd, {
			term = true,
			cwd = opts.cwd,
			on_stdout = function(_, data)
				-- El aviso de espruino pasa desapercibido, y con dos programas
				-- escuchando todo lo que manda el reloj se ve repetido
				seen = seen and (seen .. table.concat(data, "\n")):sub(-8000)
				if seen and seen:find("Another process is connected", 1, true) then
					seen = nil
					notify(
						"hay otro programa conectado al reloj (¿una pestaña con el IDE web?) y verás las letras "
							.. "y las respuestas repetidas. Ciérralo y pulsa ,rq y ,rs",
						vim.log.levels.WARN
					)
				end
			end,
			on_exit = function()
				vim.schedule(function()
					if opts.on_exit and vim.api.nvim_buf_is_valid(buf) then
						opts.on_exit(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
					end
				end)
			end,
		})
		-- Que la ventana siga la salida
		vim.cmd("normal! G")
	end)

	session.job = job
	session.buf = buf
	session.watch = opts.watch

	return true
end

-- Consola interactiva de JavaScript del reloj
function M.console()
	if running() then
		open_window(session.buf)
	elseif not start({}, {}) then
		return
	end

	vim.api.nvim_set_current_win(session.win)
	vim.cmd.startinsert()
end

---------------------------------------------------------------------------
-- Ejecutar e instalar
---------------------------------------------------------------------------

-- Manda la app a la RAM del reloj y la ejecuta (no queda guardada). La
-- conexión sigue abierta: cada vez que se guarda el archivo se vuelve a mandar.
function M.run()
	local root = current_root()
	local app = root and metadata(root)

	if not app then
		return
	end

	local file = main_file(root, app)

	if not file then
		notify("un widget no se puede ejecutar suelto: instálalo con ,ri", vim.log.levels.WARN)
		return
	end

	if running() and session.watch == file then
		local buf = vim.fn.bufnr(file)

		-- Guardar ya lo reenvía; sin cambios, se toca la fecha del archivo
		if buf ~= -1 and vim.bo[buf].modified then
			vim.cmd("silent wall")
		else
			local now = os.time()
			uv.fs_utime(file, now, now)
		end
		return
	end

	vim.cmd("silent wall")
	start({ "--watch", file }, { cwd = root, watch = file })
end

-- Descompresor heatshrink (ventana 8, lookahead 6), el que usan los iconos
local function heatshrink_decompress(data)
	local out, pos, total = {}, 0, #data * 8

	local function bits(n)
		if pos + n > total then
			return nil
		end

		local value = 0
		for _ = 1, n do
			local byte = data:byte(math.floor(pos / 8) + 1)
			value = value * 2 + math.floor(byte / 2 ^ (7 - pos % 8)) % 2
			pos = pos + 1
		end
		return value
	end

	while true do
		local tag = bits(1)

		if tag == 1 then
			local byte = bits(8)
			if not byte then
				break
			end
			out[#out + 1] = string.char(byte)
		elseif tag == 0 then
			local index = bits(8)
			local count = index and bits(6)
			if not count then
				break
			end
			for _ = 1, count + 1 do
				out[#out + 1] = out[#out - index] or "\0"
			end
		else
			break
		end
	end

	return table.concat(out)
end

-- Archivos "evaluate" de metadata.json (iconos): el .js es una expresión que
-- el cargador de apps evalúa en el reloj. Aquí se entienden las dos formas que
-- genera el conversor de imágenes: atob("...") y heatshrink + atob("...")
local function evaluate(js)
	local before, encoded = js:match("^(.-)atob%(%s*[\"'`]([%w+/=]+)[\"'`]%s*%)")
	local ok, data = pcall(vim.base64.decode, encoded or "?")

	if not ok then
		return nil
	end

	return before:find("heatshrink", 1, true) and heatshrink_decompress(data) or data
end

-- Las fuentes del reloj son Latin-1: los acentos y la ñ van en un byte (es lo
-- que hace espruino con el programa principal)
local function latin1(text)
	return (
		text:gsub("([\194\195])([\128-\191])", function(lead, byte)
			return string.char((lead:byte() - 192) * 64 + byte:byte() - 128)
		end)
	)
end

-- <id>.info: lo que lee el menú del reloj (como hace el cargador de apps)
local function app_info(app, names)
	local info = {
		id = app.id,
		name = app.shortName or app.name,
		type = app.type ~= "app" and app.type or nil,
		sortorder = app.sortorder,
		version = app.version,
		tags = app.tags ~= "" and app.tags or nil,
		files = table.concat(vim.list_extend({ app.id .. ".info" }, names), ","),
	}

	if vim.tbl_contains(names, app.id .. ".app.js") then
		info.src = app.id .. ".app.js"
	end

	if vim.tbl_contains(names, app.id .. ".img") then
		info.icon = app.id .. ".img"
	end

	-- Datos que la app escribe, para que se borren al desinstalarla:
	-- "archivo,archivo;storageFile,storageFile"
	if app.data then
		local files, storage = {}, {}
		for _, d in ipairs(app.data) do
			table.insert(d.storageFile and storage or files, d.name or d.wildcard)
		end
		info.data = table.concat(files, ",") .. (#storage > 0 and ";" .. table.concat(storage, ",") or "")
	end

	return vim.json.encode(info)
end

-- Guarda la app en el reloj, con su icono, para que aparezca en el menú
function M.install()
	vim.cmd("silent wall")

	local root = current_root()
	local app = root and metadata(root)

	if not app then
		return
	end

	local tmp = vim.fn.tempname()
	local args, names = {}, {}
	local main = main_file(root, app)

	for _, f in ipairs(storage_files(app)) do
		local path = f.url and fs.joinpath(root, f.url)
		local content = f.content or (path and read(path))

		if #f.name > 28 then
			notify(f.name .. ": el nombre pasa de 28 caracteres, el máximo del reloj", vim.log.levels.ERROR)
			return
		elseif not content then
			notify("metadata.json nombra " .. (f.url or f.name) .. ", que no existe", vim.log.levels.ERROR)
			return
		end

		if f.evaluate then
			content = evaluate(content)

			if not content then
				notify(f.url .. ' no tiene el formato del conversor de imágenes: atob("...")', vim.log.levels.ERROR)
				return
			end
		end

		table.insert(names, f.name)

		if path and path == main then
			-- El programa principal, con los módulos de require() incluidos
			vim.list_extend(args, { main, "--storage", f.name .. ":-" })
		else
			local copy = fs.joinpath(tmp, f.name)
			write(copy, f.name:match("%.js$") and latin1(content) or content)
			vim.list_extend(args, { "--storage", f.name .. ":" .. copy })
		end
	end

	local info = fs.joinpath(tmp, app.id .. ".info")
	write(info, latin1(app_info(app, names)))
	vim.list_extend(args, { "--storage", app.id .. ".info:" .. info })

	-- Sin programa principal (widgets): volver al reloj para que se cargue
	if not main then
		vim.list_extend(args, { "-e", "load()" })
	end

	start(args, {
		cwd = root,
		on_exit = function(output)
			vim.fn.delete(tmp, "rf")

			-- espruino acaba con código 0 aunque falle: hay que leer la salida
			local upload, after = output:match("^(.-)Upload Complete(.*)$")

			if not upload or upload:find("Uncaught", 1, true) then
				notify("no se ha instalado, mira la salida de la terminal", vim.log.levels.ERROR)
			elseif after:find("Uncaught", 1, true) then
				notify("instalada, pero da un error al arrancar (está en la terminal)", vim.log.levels.WARN)
			else
				notify(("%s %s instalada en el reloj"):format(app.name or app.id, app.version or ""))
			end
		end,
	})
end

-- Manda líneas a la consola abierta
function M.send(lines)
	if not running() then
		notify("no hay conexión con el reloj: ,rs abre la consola", vim.log.levels.WARN)
		return
	end

	vim.api.nvim_chan_send(session.job, table.concat(lines, "\n") .. "\n")
end

function M.send_line()
	M.send({ vim.api.nvim_get_current_line() })
end

function M.send_selection()
	local mode = vim.fn.mode()
	M.send(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode }))
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
end

-- Emulador del IDE web, con el código de la app en el editor. La página no
-- admite direcciones largas: en ese caso el código se copia al portapapeles.
function M.emulator()
	local root = current_root()
	local app = root and metadata(root)

	if not app then
		return
	end

	vim.cmd("silent wall")

	local file = main_file(root, app) or vim.api.nvim_buf_get_name(0)
	local code = read(file)

	if not code then
		return
	end

	local url = EMULATOR
		.. "&code="
		.. vim.uri_encode(code, "rfc2396"):gsub("[&=+#?]", function(c)
			return ("%%%02X"):format(c:byte())
		end)

	if #url > 6000 then
		url = EMULATOR
		vim.fn.setreg("+", code)
		notify("código copiado: pégalo en el editor de la derecha del emulador")
	end

	vim.ui.open(url)
end

---------------------------------------------------------------------------
-- Crear
---------------------------------------------------------------------------

local KINDS = {
	{ id = "app", label = "Aplicación (sale en el menú)" },
	{ id = "reloj", label = "Reloj (esfera)" },
	{ id = "widget", label = "Widget (icono en la barra)" },
}

-- Copia las plantillas que no existan ya, rellenando __ID__, __NOMBRE__...
local function copy_templates(kind, root, vars)
	for _, dir in ipairs(kind and { kind, "comun" } or { "comun" }) do
		for name, type in fs.dir(fs.joinpath(TEMPLATES, dir)) do
			local target = fs.joinpath(root, name)

			if type == "file" and not exists(target) then
				local content = read(fs.joinpath(TEMPLATES, dir, name))

				if not name:match("%.png$") then
					content = content:gsub("__(%u+)__", vars)
				end

				write(target, content)
			end
		end
	end
end

-- Rellena la carpeta `path` con una app nueva y llama a callback(archivo)
function M.create(path, callback)
	vim.ui.select(KINDS, {
		prompt = "Tipo de app de Bangle.js 2",
		format_item = function(k)
			return k.label
		end,
	}, function(kind)
		if not kind then
			return
		end

		local name = fs.basename(path)
		-- El id da nombre a los archivos del reloj (<id>.app.js, 28 como mucho)
		local id = vim.fn.tr(vim.fn.tolower(name), "áéíóúüñ", "aeiouun"):gsub("[^%w]", ""):sub(1, 20)

		if id == "" then
			id = "miapp"
		end

		local author = vim.trim(vim.fn.system({ "git", "config", "user.name" }))

		-- Dentro de una cadena de JSON
		local function json(s)
			return vim.json.encode(s):sub(2, -2)
		end

		copy_templates(kind.id, path, { ID = id, NOMBRE = json(name), AUTOR = json(author) })

		if vim.fn.executable("git") == 1 and not fs.root(path, ".git") then
			vim.system({ "git", "init", "-q" }, { cwd = path }):wait()
		end

		callback(fs.joinpath(path, kind.id == "widget" and "widget.js" or "app.js"))
	end)
end

-- :BangleSetup: prepara el autocompletado en una app que ya existe
function M.setup_project()
	local root = current_root()

	if not root then
		return
	end

	if exists(fs.joinpath(root, "jsconfig.json")) then
		notify("la app ya tiene jsconfig.json")
	else
		write(fs.joinpath(root, "jsconfig.json"), read(fs.joinpath(TEMPLATES, "comun", "jsconfig.json")))
		notify("creado jsconfig.json en " .. vim.fn.fnamemodify(root, ":~"))
	end

	M.ensure_types(root)
end

---------------------------------------------------------------------------
-- Buffers y comandos
---------------------------------------------------------------------------

function M.attach(buf)
	local root = M.root(vim.api.nvim_buf_get_name(buf))

	if not root then
		return
	end

	-- Convención de BangleApps (y de prettier): 2 espacios
	vim.bo[buf].shiftwidth = 2
	vim.bo[buf].tabstop = 2
	vim.bo[buf].softtabstop = 2

	require("config.keymaps.bangle").setup(buf)
	M.ensure_types(root)
end

function M.setup()
	vim.api.nvim_create_user_command("BangleInstall", M.install_tools, {
		desc = "Bangle.js: instalar o actualizar espruino y los tipos de la API",
	})

	vim.api.nvim_create_user_command("BangleSetup", M.setup_project, {
		desc = "Bangle.js: preparar el autocompletado en una app que ya existe",
	})

	-- Al salir de Neovim, soltar el reloj
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = vim.api.nvim_create_augroup("HadesBangle", { clear = true }),
		callback = M.stop,
	})
end

return M
