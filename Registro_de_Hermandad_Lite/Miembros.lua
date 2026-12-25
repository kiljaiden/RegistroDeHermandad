if RegistroHermandadLite.reposo then return end -- Registro de Hermandad — miembros: lista, permisos y registro de cambios (ingresos, salidas, rangos, notas)
local R = RegistroHermandad
local M = {}
R.Miembros = M

M.lista = {}      -- array de miembros de la última lectura
M.porNombre = {}  -- nombre -> miembro
M.completa = false

-------------------------------------------------------------------- permisos
function M.Rango(nombre)
	local m = M.porNombre[nombre or ""]
	return m and m.rangoIdx
end
function M.EsOficial(nombre)
	if not R.G then return false end
	local idx = M.Rango(nombre)
	return idx ~= nil and idx <= (R.G.reglas.rangoOficial or 1)
end
function M.SoyOficial()
	if not IsInGuild() or not R.G then return false end
	local _, _, idx = GetGuildInfo("player")
	if idx and idx <= (R.G.reglas.rangoOficial or 1) then return true end
	return CanEditOfficerNote() and true or false
end
function M.Puede(que)
	if que == "ascender" then return CanGuildPromote()
	elseif que == "degradar" then return CanGuildDemote()
	elseif que == "expulsar" then return CanGuildRemove()
	elseif que == "invitar" then return CanGuildInvite()
	elseif que == "nota" then return CanEditPublicNote()
	elseif que == "notaOficial" then return CanEditOfficerNote()
	elseif que == "verOficial" then return CanViewOfficerNote()
	elseif que == "motd" then return CanEditMOTD()
	end
	return false
end

-------------------------------------------------------------------- registro de la hermandad
function R.Anotar(tipo, texto, quien)
	if not R.G then return end
	table.insert(R.G.registro, 1, { t = time(), tipo = tipo, texto = texto, quien = quien })
	while #R.G.registro > 1500 do table.remove(R.G.registro) end
	R.Cambio("registro")
end

-- quién hizo qué, sacado de los mensajes del sistema (para firmar los cambios que ve la lectura)
local autor = {}
local function patron(fmt)
	if not fmt then return nil end
	local p = fmt:gsub("%%%d?%$?s", "\001"):gsub("%%%d?%$?d", "\002")
	p = p:gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])", "%%%1")
	p = p:gsub("\001", "(.+)"):gsub("\002", "(%%d+)")
	return "^" .. p .. "$"
end
local P = {
	unir = patron(ERR_GUILD_JOIN_S),
	salir = patron(ERR_GUILD_LEAVE_S),
	expulsar = patron(ERR_GUILD_REMOVE_SS),
	ascender = patron(ERR_GUILD_PROMOTE_SSS),
	degradar = patron(ERR_GUILD_DEMOTE_SSS),
}
R.On("CHAT_MSG_SYSTEM", function(_, msg)
	if not R.G or not msg then return end
	local a, b = nil, nil
	if P.expulsar then a, b = msg:match(P.expulsar) end
	if a then autor[a] = { quien = b, que = "expulsado", t = GetTime() } GuildRoster() return end
	if P.ascender then a, b = msg:match(P.ascender) end
	if a and b then autor[b] = { quien = a, que = "ascendido", t = GetTime() } GuildRoster() return end
	if P.degradar then a, b = msg:match(P.degradar) end
	if a and b then autor[b] = { quien = a, que = "degradado", t = GetTime() } GuildRoster() return end
	if (P.unir and msg:match(P.unir)) or (P.salir and msg:match(P.salir)) then GuildRoster() end
end)
local function firma(nombre)
	local a = autor[nombre]
	if a and GetTime() - a.t < 120 then
		autor[nombre] = nil
		return a.quien
	end
end

-------------------------------------------------------------------- lectura de la lista
local function leer()
	if not IsInGuild() then return end
	if GetGuildRosterShowOffline and not GetGuildRosterShowOffline() then SetGuildRosterShowOffline(true) end
	local total = GetNumGuildMembers(true)
	if not total or total == 0 then return end
	local lista, por = {}, {}
	for i = 1, total do
		local nombre, rango, rangoIdx, nivel, claseL, zona, nota, notaO, online, estado, token = GetGuildRosterInfo(i)
		if nombre then
			nombre = R.Corto(nombre)
			local a, me, d, h = GetGuildRosterLastOnline(i)
			local fuera = 0
			if not online and a then fuera = (((a or 0) * 365 + (me or 0) * 30 + (d or 0)) * 24 + (h or 0)) * 3600 end
			local m = {
				i = i, nombre = nombre, rango = rango, rangoIdx = rangoIdx, nivel = nivel, claseL = claseL,
				clase = R.TokenClase(claseL, token), zona = zona or "", nota = nota or "", notaO = notaO or "",
				online = online and true or false, estado = estado, fuera = fuera,
			}
			lista[#lista + 1] = m
			por[nombre] = m
		end
	end
	M.lista, M.porNombre = lista, por
	M.completa = #lista == total
	return M.completa
end

-- compara con la foto guardada y anota lo que cambió
local function comparar()
	local G = R.G
	if not G or not M.completa then return end
	local foto = G.miembros
	local primera = next(foto) == nil
	local ahora = time()
	for nombre, m in pairs(M.porNombre) do
		local v = foto[nombre]
		if not v then
			if not primera then R.Anotar("ingreso", ("%s entró en la hermandad"):format(R.NombreClase(nombre, m.clase)), firma(nombre)) end
			v = { desde = ahora }
			foto[nombre] = v
		else
			if v.rangoIdx and v.rangoIdx ~= m.rangoIdx then
				local sube = m.rangoIdx < v.rangoIdx
				R.Anotar(sube and "ascenso" or "degradacion", ("%s %s: %s → %s"):format(R.NombreClase(nombre, m.clase),
					sube and "ascendió" or "bajó de rango", v.rango or "?", m.rango or "?"), firma(nombre))
			end
			if v.nivel and m.nivel > v.nivel and m.nivel == 80 then
				R.Anotar("nivel", ("%s llegó a nivel 80"):format(R.NombreClase(nombre, m.clase)))
			end
			if v.nota and v.nota ~= m.nota and m.nota ~= "" then
				R.Anotar("nota", ("Nota de %s: «%s»"):format(R.NombreClase(nombre, m.clase), m.nota))
			end
		end
		v.rango, v.rangoIdx, v.nivel, v.clase, v.nota = m.rango, m.rangoIdx, m.nivel, m.clase, m.nota
		if m.online then v.visto = ahora
		elseif m.fuera > 0 then
			local estimado = ahora - m.fuera
			if not v.visto or estimado > v.visto then v.visto = estimado end
		end
	end
	for nombre, v in pairs(foto) do
		if not M.porNombre[nombre] then
			local quien = firma(nombre)
			R.Anotar("salida", ("%s %s"):format(R.NombreClase(nombre, v.clase), quien and "fue expulsado" or "dejó la hermandad"), quien)
			foto[nombre] = nil
		end
	end
end

local ultimo = 0
R.On("GUILD_ROSTER_UPDATE", function()
	if not R.G then R.CargarHermandad() end
	if leer() then
		comparar()
		R.Cambio("miembros")
	end
end)
R.On("RH_LISTO", function()
	R.Cada(60, function()
		if IsInGuild() and GetTime() - ultimo > 55 then
			ultimo = GetTime()
			GuildRoster()
		end
	end)
end)

-------------------------------------------------------------------- consultas
function M.Online()
	local n = 0
	for _, m in ipairs(M.lista) do if m.online then n = n + 1 end end
	return n, #M.lista
end
function M.Visto(nombre)
	local m = M.porNombre[nombre]
	if m and m.online then return time() end
	local v = R.G and R.G.miembros[nombre]
	return v and v.visto
end
function M.DiasFuera(nombre)
	local m = M.porNombre[nombre]
	if not m then return nil end
	if m.online then return 0 end
	return math.floor(m.fuera / 86400)
end
function M.Clase(nombre)
	local m = M.porNombre[nombre]
	if m then return m.clase end
	local v = R.G and R.G.miembros[nombre]
	return v and v.clase
end
function M.Color(nombre)
	return R.NombreClase(nombre, M.Clase(nombre))
end
function M.Rangos()
	local t = {}
	for i = 1, GuildControlGetNumRanks() do t[i - 1] = GuildControlGetRankName(i) end
	return t
end

-- miembros de la banda/grupo que son de la hermandad
function M.EnBanda(soloHermandad)
	local t = {}
	local n = GetNumRaidMembers()
	if n > 0 then
		for i = 1, n do
			local nombre, _, _, _, _, _, _, online = GetRaidRosterInfo(i)
			if nombre and (not soloHermandad or M.porNombre[R.Corto(nombre)]) then t[#t + 1] = { nombre = R.Corto(nombre), online = online } end
		end
	else
		t[1] = { nombre = R.Yo(), online = true }
		for i = 1, GetNumPartyMembers() do
			local nombre = UnitName("party" .. i)
			if nombre and (not soloHermandad or M.porNombre[nombre]) then t[#t + 1] = { nombre = nombre, online = UnitIsConnected("party" .. i) } end
		end
	end
	return t
end

-------------------------------------------------------------------- acciones
function M.Indice(nombre)
	local m = M.porNombre[nombre]
	if not m then return nil end
	local n = GetGuildRosterInfo(m.i)
	if n and R.Corto(n) == nombre then return m.i end
	for i = 1, GetNumGuildMembers(true) do
		local x = GetGuildRosterInfo(i)
		if x and R.Corto(x) == nombre then return i end
	end
end
function M.PonerNota(nombre, texto, oficial)
	local i = M.Indice(nombre)
	if not i then return end
	texto = R.Limpio(texto):sub(1, 31)
	if oficial then GuildRosterSetOfficerNote(i, texto) else GuildRosterSetPublicNote(i, texto) end
	GuildRoster()
end
