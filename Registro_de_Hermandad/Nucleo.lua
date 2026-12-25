-- Registro de Hermandad — núcleo: datos, eventos, temporizadores y utilidades
-- Copyright (c) 2026 Don Arequipa - Líder de la Comunidad Wargames. Todos los derechos reservados.

local R = CreateFrame("Frame", "RegistroHermandadNucleo")
RegistroHermandad = R
R.version = "2.0.0"
R.MONEDA = "GP"

-------------------------------------------------------------------- mensajes
local PREFIJO = "|cffe0b252Registro|r|cff8b93a1:|r "
function R.Print(...)
	local t = {}
	for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
	DEFAULT_CHAT_FRAME:AddMessage(PREFIJO .. table.concat(t, " "))
end

-------------------------------------------------------------------- bus de eventos
local manejadores = {}
function R.On(evento, fn)
	if not manejadores[evento] then
		manejadores[evento] = {}
		if not evento:find("^RH_") then R:RegisterEvent(evento) end
	end
	table.insert(manejadores[evento], fn)
end
function R.Emitir(evento, ...)
	local l = manejadores[evento]
	if not l then return end
	for i = 1, #l do
		local ok, err = pcall(l[i], evento, ...)
		if not ok then geterrorhandler()(err) end
	end
end
R:SetScript("OnEvent", function(_, evento, ...) R.Emitir(evento, ...) end)

-------------------------------------------------------------------- temporizadores (OnUpdate, sin librerías)
local tareas = {}
local reloj = CreateFrame("Frame")
reloj:SetScript("OnUpdate", function(_, dt)
	local ahora = GetTime()
	for i = #tareas, 1, -1 do
		local t = tareas[i]
		if ahora >= t.cuando then
			if t.cada then t.cuando = ahora + t.cada else table.remove(tareas, i) end
			local ok, err = pcall(t.fn)
			if not ok then geterrorhandler()(err) end
		end
	end
end)
function R.Despues(seg, fn)
	local t = { cuando = GetTime() + seg, fn = fn }
	tareas[#tareas + 1] = t
	return t
end
function R.Cada(seg, fn)
	local t = { cuando = GetTime() + seg, cada = seg, fn = fn }
	tareas[#tareas + 1] = t
	return t
end
function R.Cancelar(t)
	for i = #tareas, 1, -1 do
		if tareas[i] == t then table.remove(tareas, i) end
	end
end

-------------------------------------------------------------------- utilidades
function R.Limpio(s)
	s = tostring(s or "")
	s = s:gsub("[\t\r\n]", " ")
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
function R.Corto(nombre)
	return nombre and (nombre:gsub("%-.*$", "")) or nombre
end
function R.Yo() return (UnitName("player")) end

local CLASE_LOCAL = {}
for token, nombre in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do CLASE_LOCAL[nombre] = token end
for token, nombre in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do CLASE_LOCAL[nombre] = token end
function R.TokenClase(local_, token)
	if token and RAID_CLASS_COLORS[token] then return token end
	return CLASE_LOCAL[local_ or ""] or token
end
function R.ColorClase(token)
	local c = RAID_CLASS_COLORS[token or ""]
	if not c then return "|cffd0d0d0" end
	return ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255)
end
function R.NombreClase(nombre, token)
	return R.ColorClase(token) .. (nombre or "?") .. "|r"
end

local function plural(n, uno, varios) return n == 1 and uno or varios end
function R.Hace(t)
	if not t or t <= 0 then return "nunca" end
	local d = time() - t
	if d < 60 then return "ahora" end
	if d < 3600 then local m = math.floor(d / 60) return ("hace %d min"):format(m) end
	if d < 86400 then local h = math.floor(d / 3600) return ("hace %d %s"):format(h, plural(h, "hora", "horas")) end
	local dias = math.floor(d / 86400)
	if dias < 60 then return ("hace %d %s"):format(dias, plural(dias, "día", "días")) end
	local meses = math.floor(dias / 30)
	return ("hace %d %s"):format(meses, plural(meses, "mes", "meses"))
end
local DIAS = { "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado" }
local MESES = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" }
function R.Fecha(t, conHora)
	if not t then return "—" end
	local d = date("*t", t)
	local s = ("%s %d %s"):format(DIAS[d.wday], d.day, MESES[d.month])
	if conHora then s = s .. (" · %02d:%02d"):format(d.hour, d.min) end
	return s
end
function R.FechaCorta(t)
	if not t then return "—" end
	return date("%d/%m %H:%M", t)
end
-- "25/12 21:30", "25/12/2026 21:30", "hoy 21:30", "mañana 21:00"
function R.LeerFecha(texto)
	texto = R.Limpio(texto):lower()
	local hoy = date("*t")
	local hh, mm = texto:match("(%d%d?):(%d%d)")
	if not hh then return nil end
	local d, m, a = texto:match("(%d%d?)/(%d%d?)/(%d%d%d?%d?)")
	if not d then d, m = texto:match("(%d%d?)/(%d%d?)") end
	local base
	if d then
		a = tonumber(a) or hoy.year
		if a < 100 then a = a + 2000 end
		base = { year = a, month = tonumber(m), day = tonumber(d) }
	elseif texto:find("mañana") or texto:find("manana") then
		local t = date("*t", time() + 86400)
		base = { year = t.year, month = t.month, day = t.day }
	else
		base = { year = hoy.year, month = hoy.month, day = hoy.day }
	end
	base.hour, base.min, base.sec = tonumber(hh), tonumber(mm), 0
	local ok, t = pcall(time, base)
	return ok and t or nil
end
function R.Numero(n)
	n = math.floor((tonumber(n) or 0) + 0.5)
	local s = tostring(math.abs(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return (n < 0 and "-" or "") .. r
end
function R.GP(n, signo)
	local v = math.floor((tonumber(n) or 0) + 0.5)
	local txt = R.Numero(v)
	if signo and v > 0 then txt = "+" .. txt end
	return txt .. " GP"
end
function R.Copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = R.Copiar(v) end
	return c
end
function R.Contar(t)
	local n = 0
	for _ in pairs(t or {}) do n = n + 1 end
	return n
end
local semilla = 0
function R.NuevoId(base)
	semilla = semilla + 1
	return ("%s%x%x%x"):format(base or "", time(), semilla, math.random(0, 4095))
end

-------------------------------------------------------------------- datos guardados
local CONFIG = {
	escala = 1,
	minimapa = { angulo = 200, oculto = false },
	sonidos = true,
	avisoEventos = true,
	subastaPopup = true,
	reclutar = { mensaje = "", canal = 0, minutos = 15, auto = false, susurro = "", detectar = true },
	inactivoDias = 30,
	gs = { auto = true, tipo = "legacy" },
	pagina = "inicio",
}
local REGLAS = {
	ts = 0,
	jefe = 10,           -- por cada jefe muerto (a toda la banda)
	puntual = 5,         -- por estar al empezar la banda
	completa = 10,       -- por terminar la banda
	evento = 5,          -- por asistir a un evento de la hermandad
	logro = 2,           -- por cada logro conseguido (lo da el primer oficial conectado)
	decaimiento = 10,    -- % semanal
	pujaMinima = 10,
	pujaDuracion = 30,
	subastaCiega = true,
	rangoOficial = 1,    -- rangos 0..N cuentan como oficiales (0 = maestro)
	limiteNegativo = 0,  -- cuánto GP negativo se permite (0 = ninguno)
}
R.REGLAS_BASE = REGLAS

local function rellenar(dst, src)
	for k, v in pairs(src) do
		if dst[k] == nil then dst[k] = R.Copiar(v)
		elseif type(v) == "table" and type(dst[k]) == "table" then rellenar(dst[k], v) end
	end
end

function R.ClaveHermandad()
	local nombre = GetGuildInfo("player")
	if not nombre then return nil end
	return (GetRealmName() or "?") .. " · " .. nombre
end

function R.CargarHermandad()
	local clave = R.ClaveHermandad()
	if not clave then
		R.G = nil
		return
	end
	if R.claveG == clave and R.G then return end
	local H = RegistroHermandadDatos.hermandades
	H[clave] = H[clave] or {}
	local G = H[clave]
	rellenar(G, {
		libro = {}, miembros = {}, registro = {}, eventos = {}, tienda = {}, pedidos = {},
		profesiones = {}, reclutas = {}, sesiones = {}, apuntes = {}, especialidad = {}, avisados = {},
		reglas = R.Copiar(REGLAS), ultimaSync = 0,
	})
	rellenar(G.reglas, REGLAS)
	R.G, R.claveG = G, clave
	R.Emitir("RH_HERMANDAD")
end

R.On("ADDON_LOADED", function(_, nombre)
	if nombre ~= "Registro_de_Hermandad" then return end
	if WargamesPuente then WargamesPuente("RegistroHermandadDatos", "RegistroHermandadLiteDatos", "Registro_de_Hermandad_Lite") end
	if type(RegistroHermandadDatos) ~= "table" or RegistroHermandadDatos.profileKeys then
		RegistroHermandadDatos = {} -- el formato viejo (AceDB) no tenía datos útiles
	end
	local D = RegistroHermandadDatos
	D.version = 2
	D.config = D.config or {}
	rellenar(D.config, CONFIG)
	D.hermandades = D.hermandades or {}
	R.D, R.C = D, D.config
	R.Emitir("RH_CARGADO")
end)

R.On("PLAYER_LOGIN", function()
	if math.randomseed then math.randomseed(time()) end -- el cliente 3.3.5 no la trae
	if IsInGuild() then
		GuildRoster()
		R.CargarHermandad()
	end
	R.Emitir("RH_LISTO")
end)
R.On("PLAYER_GUILD_UPDATE", function()
	if IsInGuild() then R.CargarHermandad() else R.G, R.claveG = nil, nil end
	R.Emitir("RH_CAMBIO", "miembros")
end)

-- avisar a la interfaz de que algo cambió (agrupado para no redibujar 30 veces seguidas)
local pendientes, programado = {}, false
function R.Cambio(que)
	pendientes[que or "todo"] = true
	if programado then return end
	programado = true
	R.Despues(0.15, function()
		programado = false
		local lista = pendientes
		pendientes = {}
		for k in pairs(lista) do R.Emitir("RH_CAMBIO", k) end
	end)
end

function R.Sonido(cual)
	if not (R.C and R.C.sonidos) then return end
	if cual == "moneda" then PlaySoundFile("Sound\\interface\\LootCoinSmall.wav")
	elseif cual == "aviso" then PlaySound("RaidWarning")
	elseif cual == "subasta" then PlaySoundFile("Sound\\Interface\\AuctionWindowOpen.wav")
	elseif cual == "fin" then PlaySoundFile("Sound\\Interface\\AuctionWindowClose.wav")
	elseif cual == "clic" then PlaySound("igMainMenuOptionCheckBoxOn")
	end
end
