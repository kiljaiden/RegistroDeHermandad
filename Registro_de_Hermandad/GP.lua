-- Registro de Hermandad — GP (Guild Points), la moneda de la hermandad
-- Cada movimiento es un asiento firmado por un oficial y con id único: todos los miembros guardan el
-- libro entero y el saldo se calcula sumando. Así nadie puede "editar" su saldo y los libros se unen
-- sin conflictos al sincronizar (dos asientos con el mismo id son el mismo).
local R = RegistroHermandad
local M = R.Miembros
local GP = {}
R.GPm = GP

GP.TIPOS = {
	jefe     = { nombre = "Jefe derrotado",   icono = "Interface\\Icons\\Achievement_Boss_LichKing",       color = "4cc38a" },
	puntual  = { nombre = "Puntualidad",      icono = "Interface\\Icons\\INV_Misc_PocketWatch_01",         color = "4cc38a" },
	completa = { nombre = "Banda completa",   icono = "Interface\\Icons\\Achievement_Dungeon_Icecrown_Frostmourne", color = "4cc38a" },
	evento   = { nombre = "Evento",           icono = "Interface\\Icons\\INV_Misc_Note_02",                color = "4cc38a" },
	logro    = { nombre = "Logro",            icono = "Interface\\Icons\\Achievement_General",             color = "4cc38a" },
	premio   = { nombre = "Premio",           icono = "Interface\\Icons\\INV_Misc_Coin_01",                color = "4cc38a" },
	multa    = { nombre = "Sanción",          icono = "Interface\\Icons\\Ability_Warrior_Disarm",          color = "e5484d" },
	subasta  = { nombre = "Subasta",          icono = "Interface\\Icons\\INV_Hammer_15",                   color = "ffa25f" },
	tienda   = { nombre = "Tienda",           icono = "Interface\\Icons\\INV_Misc_Bag_10_Blue",            color = "ffa25f" },
	decay    = { nombre = "Decaimiento",      icono = "Interface\\Icons\\Spell_Nature_TimeStop",           color = "8b93a1" },
	anula    = { nombre = "Anulación",        icono = "Interface\\Icons\\Spell_Holy_DispelMagic",          color = "8b93a1" },
}

-------------------------------------------------------------------- cálculo
local sucio = true
local saldo, ganado, gastado, ultimoMov = {}, {}, {}, {}
local ordenados = {}
local anulados = {}

local function orden(a, b)
	if a.t ~= b.t then return a.t < b.t end
	return a.id < b.id
end

function GP.Recalcular()
	sucio = false
	saldo, ganado, gastado, ultimoMov, ordenados, anulados = {}, {}, {}, {}, {}, {}
	if not R.G then return end
	for _, x in pairs(R.G.libro) do
		ordenados[#ordenados + 1] = x
		if x.k == "anula" and x.r then anulados[x.r] = x end
	end
	table.sort(ordenados, orden)
	for _, x in ipairs(ordenados) do
		if not anulados[x.id] and x.k ~= "anula" then
			if x.k == "decay" then
				local f = (100 - (tonumber(x.v) or 0)) / 100
				for nombre, s in pairs(saldo) do
					if s > 0 then
						local nuevo = math.floor(s * f)
						gastado[nombre] = (gastado[nombre] or 0) + (s - nuevo)
						saldo[nombre] = nuevo
					end
				end
			elseif x.n then
				local v = tonumber(x.v) or 0
				for _, nombre in ipairs(x.n) do
					saldo[nombre] = (saldo[nombre] or 0) + v
					if v >= 0 then ganado[nombre] = (ganado[nombre] or 0) + v
					else gastado[nombre] = (gastado[nombre] or 0) - v end
					ultimoMov[nombre] = x.t
				end
			end
		end
	end
end
local function listo() if sucio then GP.Recalcular() end end
function GP.Sucio() sucio = true R.Cambio("gp") end
R.On("RH_HERMANDAD", function() GP.Sucio() end)

function GP.Saldo(nombre) listo() return saldo[nombre] or 0 end
function GP.Ganado(nombre) listo() return ganado[nombre] or 0 end
function GP.Gastado(nombre) listo() return gastado[nombre] or 0 end
function GP.Anulado(id) listo() return anulados[id] end
function GP.Todos() listo() return ordenados end

-- ranking: lista de {nombre, gp} ordenada (solo miembros actuales, salvo que se pida todos)
function GP.Ranking(incluirExmiembros)
	listo()
	local t = {}
	for nombre, s in pairs(saldo) do
		if incluirExmiembros or M.porNombre[nombre] or not M.completa then t[#t + 1] = { nombre = nombre, gp = s } end
	end
	table.sort(t, function(a, b) if a.gp ~= b.gp then return a.gp > b.gp end return a.nombre < b.nombre end)
	return t
end
function GP.Puesto(nombre)
	for i, x in ipairs(GP.Ranking()) do if x.nombre == nombre then return i end end
end
function GP.Total()
	listo()
	local n = 0
	for nombre, s in pairs(saldo) do if M.porNombre[nombre] or not M.completa then n = n + s end end
	return n
end

-- movimientos que afectan a un jugador (o todos), los más nuevos primero
function GP.Movimientos(nombre, tipo, max)
	listo()
	local t = {}
	for i = #ordenados, 1, -1 do
		local x = ordenados[i]
		local vale = (not tipo or x.k == tipo)
		if vale and nombre then
			vale = x.k == "decay"
			if not vale and x.n then
				for _, n in ipairs(x.n) do if n == nombre then vale = true break end end
			end
		end
		if vale then
			t[#t + 1] = x
			if max and #t >= max then break end
		end
	end
	return t
end

-- asistencia: bandas (sesiones) en las que el jugador cobró algo, sobre el total de bandas del periodo
function GP.Asistencia(nombre, dias)
	listo()
	local desde = time() - (dias or 30) * 86400
	local total, suyas = {}, {}
	for _, x in ipairs(ordenados) do
		if x.s and x.t >= desde and not anulados[x.id] and (x.k == "jefe" or x.k == "puntual" or x.k == "completa") then
			total[x.s] = true
			if x.n then for _, n in ipairs(x.n) do if n == nombre then suyas[x.s] = true end end end
		end
	end
	local nt, ns = R.Contar(total), R.Contar(suyas)
	if nt == 0 then return nil, 0, 0 end
	return math.floor(ns / nt * 100 + 0.5), ns, nt
end

-------------------------------------------------------------------- asientos
local function guardar(x)
	if not R.G or not x or not x.id or R.G.libro[x.id] then return false end
	R.G.libro[x.id] = x
	GP.Sucio()
	return true
end

-- recibir un asiento de la red: solo vale si lo firmó un oficial
function GP.Recibir(x)
	if not R.G or not x or not x.id or R.G.libro[x.id] then return false end
	if M.completa and not M.EsOficial(x.a) then return false end
	local nuevo = guardar(x)
	if nuevo and x.n and x.k ~= "decay" then
		for _, n in ipairs(x.n) do
			if n == R.Yo() then
				local v = tonumber(x.v) or 0
				R.Sonido("moneda")
				R.Emitir("RH_MI_GP", v, x)
				break
			end
		end
	end
	return nuevo
end

local LOTE = 8 -- nombres por asiento (para que quepa en un mensaje)
-- Dar (o quitar, con cantidad negativa) GP a una lista de nombres
-- opts: id (fijo, para que dos oficiales no paguen dos veces lo mismo), s (sesión de banda)
function GP.Dar(nombres, cantidad, tipo, motivo, opts)
	if not R.G then return end
	if not M.SoyOficial() then R.Print("solo los oficiales pueden mover GP.") return end
	cantidad = math.floor(tonumber(cantidad) or 0)
	if cantidad == 0 or #nombres == 0 then return end
	opts = opts or {}
	local base = opts.id or R.NuevoId("g")
	local hechos = 0
	for i = 1, #nombres, LOTE do
		local trozo = {}
		for j = i, math.min(i + LOTE - 1, #nombres) do trozo[#trozo + 1] = nombres[j] end
		local x = { id = (#nombres > LOTE) and (base .. "." .. math.ceil(i / LOTE)) or base, t = time(), a = R.Yo(), k = tipo or "premio",
			v = cantidad, r = R.Limpio(motivo):sub(1, 60), n = trozo, s = opts.s, o = opts.o }
		if guardar(x) then
			hechos = hechos + 1
			if R.Red then R.Red.EnviarAsiento(x) end
		end
	end
	if hechos > 0 then
		for _, n in ipairs(nombres) do if n == R.Yo() then R.Emitir("RH_MI_GP", cantidad) break end end
	end
	return hechos > 0
end

function GP.Decaer(pct)
	pct = tonumber(pct) or (R.G and R.G.reglas.decaimiento) or 0
	if pct <= 0 or pct >= 100 then return end
	if not M.SoyOficial() then R.Print("solo los oficiales pueden aplicar el decaimiento.") return end
	local semana = date("%Y-%W")
	local x = { id = "D:" .. semana, t = time(), a = R.Yo(), k = "decay", v = pct, r = ("Decaimiento semanal %d%%"):format(pct) }
	if not guardar(x) then R.Print("el decaimiento de esta semana ya se aplicó.") return end
	if R.Red then R.Red.EnviarAsiento(x) end
	R.Anotar("gp", ("Decaimiento semanal del %d%% aplicado"):format(pct), R.Yo())
	return true
end
function GP.DecaimientoHecho()
	return R.G and R.G.libro["D:" .. date("%Y-%W")]
end

function GP.Anular(id, motivo)
	if not R.G or not R.G.libro[id] then return end
	if not M.SoyOficial() then return end
	local x = { id = "X:" .. id, t = time(), a = R.Yo(), k = "anula", v = 0, r = id, motivo = R.Limpio(motivo) }
	if guardar(x) and R.Red then R.Red.EnviarAsiento(x) end
end

-------------------------------------------------------------------- logros: GP automático (lo paga el primer oficial que lo ve)
R.On("CHAT_MSG_GUILD_ACHIEVEMENT", function(_, msg, quien)
	if not R.G or not M.SoyOficial() then return end
	local v = tonumber(R.G.reglas.logro) or 0
	if v <= 0 or not quien then return end
	quien = R.Corto(quien)
	local logro = msg and msg:match("|Hachievement:(%d+)")
	if not logro then return end
	-- espera un momento al azar: si otro oficial ya lo pagó, el id coincide y no se repite
	R.Despues(math.random(2, 9), function()
		local id = "L:" .. quien .. ":" .. logro
		if R.G.libro[id] then return end
		local nombre = msg:match("|h%[(.-)%]|h") or ("logro " .. logro)
		GP.Dar({ quien }, v, "logro", nombre, { id = id })
	end)
end)
