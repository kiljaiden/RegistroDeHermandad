-- Registro de Hermandad — GearScore en la nota pública
-- Cuando inspeccionas a alguien de la hermandad (ventana de inspección o pasando el ratón), GearScore2
-- calcula su puntuación; aquí se escribe en su nota pública ("GS 5823") sin borrar el resto de la nota.
local R = RegistroHermandad
local M = R.Miembros
local GS = {}
R.GearScore = GS

local ultimo = {}      -- nombre -> GetTime() de la última escritura (para no repetir)
local MIN_CAMBIO = 25  -- no reescribir la nota por diferencias pequeñas

local deUnidad -- se define más abajo

function GS.Disponible() return true end -- el cálculo es propio
function GS.ConGearScore2() return type(GS_GetRecord) == "function" end

-- puntuación según el tipo elegido en Ajustes: "legacy" (el GS de siempre) o "gs2"
local function puntuacion(rec)
	if not rec then return nil end
	local tipo = R.C and R.C.gs and R.C.gs.tipo or "legacy"
	local v = (tipo == "gs2" and rec.gs2) or rec.legacy or rec.gs2
	v = tonumber(v)
	if not v or v < 100 then return nil end
	return math.floor(v)
end

-- lee el número de GS que ya hay en una nota ("GS 5800", "gs:5800", "GS5800")
function GS.DeNota(nota)
	local v = (nota or ""):match("[Gg][Ss]%s*[:=]?%s*(%d%d%d%d?)")
	return tonumber(v)
end

-- nota nueva: cambia el GS que hubiera o lo añade al final si cabe (máx. 31 letras)
local function notaCon(nota, v)
	local fmt = ("GS %d"):format(v)
	nota = nota or ""
	if GS.DeNota(nota) then
		return (nota:gsub("[Gg][Ss]%s*[:=]?%s*%d%d%d%d?", fmt, 1))
	end
	nota = R.Limpio(nota)
	if nota == "" then return fmt end
	local junta = nota .. " · " .. fmt
	if #junta <= 31 then return junta end
	junta = nota .. " " .. fmt
	if #junta <= 31 then return junta end
	return nil -- no cabe sin borrar lo que escribió alguien
end

function GS.Aplicar(nombre, v)
	if not R.G or not nombre or not v then return end
	local m = M.porNombre[nombre]
	if not m then return end
	local foto = R.G.miembros[nombre]
	if foto then foto.gs, foto.gsT = v, time() end
	R.Cambio("miembros")
	if not (R.C.gs and R.C.gs.auto) or not CanEditPublicNote() then return end
	if ultimo[nombre] and GetTime() - ultimo[nombre] < 30 then return end
	local actual = GS.DeNota(m.nota)
	if actual and math.abs(actual - v) < MIN_CAMBIO then return end
	local nueva = notaCon(m.nota, v)
	if not nueva then
		if not GS.avisadoLleno then
			GS.avisadoLleno = true
			R.Print(("la nota de %s está llena: no pongo su GS (%d) para no borrar lo que tiene."):format(M.Color(nombre), v))
		end
		return
	end
	if nueva == m.nota then return end
	ultimo[nombre] = GetTime()
	M.PonerNota(nombre, nueva, false)
	m.nota = nueva
	if foto then foto.nota = nueva end
	R.Anotar("gs", ("GS de %s: %d%s"):format(M.Color(nombre), v, actual and (" (antes " .. actual .. ")") or ""), R.Yo())
	if foto and foto.gsPendiente then
		foto.gsPendiente = nil
		R.Print(("GS de %s puesto en su nota: |cffe0b252%d|r."):format(M.Color(nombre), v))
	end
end

local function nombreDeGuid(guid, snap)
	if snap and snap.name then return R.Corto(snap.name) end
	local u = type(GS_ResolveUnitByGUID) == "function" and GS_ResolveUnitByGUID(guid)
	if u then return R.Corto(UnitName(u)) end
end

local function alCalcular(snap)
	if not snap or not snap.guid or not R.G then return end
	-- con GS clásico usamos nuestro cálculo (abajo); GearScore2 solo aporta si se eligió su GS2
	if not (R.C.gs and R.C.gs.tipo == "gs2") then
		local u = snap.unit
		if u and UnitGUID(u) == snap.guid then deUnidad(u) end
		return
	end
	local rec = GS_GetScanRecord(snap.guid)
	local v = puntuacion(rec)
	if not v then return end
	local nombre = nombreDeGuid(snap.guid, snap)
	if nombre and M.porNombre[nombre] then GS.Aplicar(nombre, v) end
end

-- =====================================================================================
-- GearScore propio (la fórmula clásica, código del Registro): no depende de ningún addon
-- puntos de un objeto = ((nivel - A) / B) * peso de la ranura * 1.8618 * escala de calidad
-- =====================================================================================
local FORMULA = {
	alto = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } },               -- nivel > 120
	bajo = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 }, [1] = { 0, 2.25 } },      -- nivel <= 120
}
local PESO = {
	INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1,
	INVTYPE_SHOULDER = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75, INVTYPE_HAND = 0.75,
	INVTYPE_NECK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_TRINKET = 0.5625,
	INVTYPE_2HWEAPON = 2, INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1,
	INVTYPE_SHIELD = 1, INVTYPE_HOLDABLE = 1,
	INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164,
}
GS.PESO = PESO

-- puntos de un objeto (nil si el juego aún no tiene sus datos)
function GS.Objeto(link)
	local nombre, _, calidad, nivel, _, _, _, _, ranura = GetItemInfo(link)
	if not nombre then return nil end
	local peso = PESO[ranura or ""]
	if not peso or not calidad or not nivel then return 0, nivel or 0, ranura end
	local escala = 1
	if calidad == 5 then calidad, escala = 4, 1.3                 -- legendario
	elseif calidad == 7 then calidad, nivel = 3, 187.05           -- reliquia (heirloom)
	elseif calidad <= 1 then calidad, escala = 2, 0.005 end       -- pobre / común
	local t = (nivel > 120 and FORMULA.alto or FORMULA.bajo)[calidad]
	if not t then return 0, nivel, ranura end
	local v = math.floor(((nivel - t[1]) / t[2]) * peso * 1.8618 * escala)
	return math.max(0, v), (nivel == 187.05 and 0 or nivel), ranura
end

-- GearScore de una unidad: total, nivel medio de objeto, completo (todos los objetos tenían datos)
function GS.Calcular(u)
	if not UnitExists(u) then return nil end
	local _, clase = UnitClass(u)
	local total, niveles, cuantos, completo = 0, 0, 0, true
	local puntos, ranuras = {}, {}
	for slot = 1, 18 do
		if slot ~= 4 then
			local link = GetInventoryItemLink(u, slot)
			if link then
				local v, nivel, ranura = GS.Objeto(link)
				if v == nil then
					completo = false
				else
					puntos[slot], ranuras[slot] = v, ranura
					if nivel and nivel > 0 then niveles, cuantos = niveles + nivel, cuantos + 1 end
				end
			end
		end
	end
	-- Empuñadura de titán: dos armas a dos manos cuentan la mitad cada una
	if ranuras[16] == "INVTYPE_2HWEAPON" and ranuras[17] == "INVTYPE_2HWEAPON" then
		puntos[16], puntos[17] = math.floor(puntos[16] * 0.5), math.floor(puntos[17] * 0.5)
	end
	-- cazadores: las armas cuerpo a cuerpo pesan poco y el arma a distancia mucho
	if clase == "HUNTER" then
		if puntos[16] then puntos[16] = math.floor(puntos[16] * 0.3164) end
		if puntos[17] then puntos[17] = math.floor(puntos[17] * 0.3164) end
		if puntos[18] then puntos[18] = math.floor(puntos[18] * 5.3224) end
	end
	for _, v in pairs(puntos) do total = total + v end
	return total, (cuantos > 0 and math.floor(niveles / cuantos) or 0), completo
end

-- calcula y apunta el GS de una unidad de la hermandad; reintenta si faltan datos de objetos
function deUnidad(u, intento)
	if not UnitExists(u) or not UnitIsPlayer(u) then return end
	local nombre = R.Corto(UnitName(u))
	if not nombre or not M.porNombre[nombre] then return end
	local tipo = R.C.gs and R.C.gs.tipo or "legacy"
	local v
	if tipo == "gs2" and type(GS_GetRecord) == "function" then
		v = puntuacion(GS_GetRecord(u))
	end
	if not v then
		local total, _, completo = GS.Calcular(u)
		if not completo and (intento or 0) < 6 then
			R.Despues(0.7, function() deUnidad(u, (intento or 0) + 1) end)
			return
		end
		if total and total >= 100 then v = total end
	end
	if v then GS.Aplicar(nombre, v) end
end
GS.DeUnidad = deUnidad

R.On("RH_LISTO", function()
	if type(GS_BuildRecord) == "function" then
		hooksecurefunc("GS_BuildRecord", function(snap) pcall(alCalcular, snap) end)
	end
	-- la ventana de inspección de Blizzard: un momento después de abrirla ya están los objetos
	R.On("INSPECT_TALENT_READY", function()
		R.Despues(1.5, function()
			local u = (InspectFrame and InspectFrame.unit) or "target"
			pcall(deUnidad, u)
		end)
	end)
	-- mi propio GS, al entrar y al cambiar de equipo
	R.Despues(15, function() pcall(deUnidad, "player") end)
end)
R.On("PLAYER_EQUIPMENT_CHANGED", function()
	if GS.yoProgramado then return end
	GS.yoProgramado = true
	R.Despues(20, function() GS.yoProgramado = false pcall(deUnidad, "player") end)
end)

-- miembros nuevos: recordar al oficial que los inspeccione
R.On("RH_CAMBIO", function(_, que)
	if que ~= "registro" or not R.G or not CanEditPublicNote() then return end
	local e = R.G.registro[1]
	if not e or e.tipo ~= "ingreso" or e.gsVisto then return end
	e.gsVisto = true
	for nombre, foto in pairs(R.G.miembros) do
		if foto.desde and time() - foto.desde < 120 and not GS.DeNota(M.porNombre[nombre] and M.porNombre[nombre].nota) then
			foto.gsPendiente = true
			R.Print(("%s entró en la hermandad: inspecciónalo (o pásale el ratón) y su GS irá solo a su nota pública."):format(M.Color(nombre)))
		end
	end
end)

function GS.De(nombre)
	local foto = R.G and R.G.miembros[nombre]
	if foto and foto.gs then return foto.gs end
	local m = M.porNombre[nombre]
	return m and GS.DeNota(m.nota)
end
