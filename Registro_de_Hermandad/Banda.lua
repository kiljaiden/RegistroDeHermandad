-- Registro de Hermandad — banda: sesión, jefes derrotados, asistencia y subastas de botín con GP
local R = RegistroHermandad
local M = R.Miembros
local N = R.Red
local B = {}
R.Banda = B

-------------------------------------------------------------------- sesión de banda
function B.Sesion() return R.G and R.G.sesion end

local function nombresBanda()
	local t = {}
	for _, x in ipairs(M.EnBanda(true)) do if x.online then t[#t + 1] = x.nombre end end
	return t
end
B.NombresBanda = nombresBanda

function B.Iniciar(nombre)
	if not R.G then return end
	if not M.SoyOficial() then R.Print("solo un oficial puede llevar la banda.") return end
	if R.G.sesion then R.Print("ya hay una banda en marcha.") return end
	local zona = GetRealZoneText() or ""
	R.G.sesion = { id = R.NuevoId("b"), inicio = time(), nombre = R.Limpio(nombre) ~= "" and R.Limpio(nombre) or zona,
		jefes = {}, presentes = {}, auto = true, puntual = false }
	R.Anotar("banda", ("Banda iniciada: %s"):format(R.G.sesion.nombre), R.Yo())
	R.Cambio("banda")
	return R.G.sesion
end

function B.Puntualidad()
	local s = B.Sesion()
	if not s or s.puntual then return end
	local v = R.G.reglas.puntual or 0
	local nombres = nombresBanda()
	if v > 0 and #nombres > 0 then
		R.GPm.Dar(nombres, v, "puntual", "Puntualidad · " .. s.nombre, { id = s.id .. ":p", s = s.id })
		B.Decir(("+%d GP de puntualidad para los %d presentes."):format(v, #nombres))
	end
	s.puntual = true
	R.Cambio("banda")
end

function B.PagarJefe(jefe)
	local s = B.Sesion()
	if not s then return end
	local v = R.G.reglas.jefe or 0
	local nombres = nombresBanda()
	if v <= 0 or #nombres == 0 then return end
	local id = s.id .. ":" .. jefe
	if R.G.libro[id] or R.G.libro[id .. ".1"] then return end
	R.GPm.Dar(nombres, v, "jefe", jefe, { id = id, s = s.id })
	B.Decir(("%s derrotado: +%d GP para %d miembros."):format(jefe, v, #nombres))
	for _, j in ipairs(s.jefes) do if j.nombre == jefe then j.pagado = true end end
	R.Cambio("banda")
end

function B.Terminar(pagarCompleta)
	local s = B.Sesion()
	if not s then return end
	if pagarCompleta then
		local v = R.G.reglas.completa or 0
		local nombres = nombresBanda()
		if v > 0 and #nombres > 0 then
			R.GPm.Dar(nombres, v, "completa", "Banda completa · " .. s.nombre, { id = s.id .. ":c", s = s.id })
			B.Decir(("Banda terminada: +%d GP para quienes la acabaron."):format(v))
		end
	end
	s.fin = time()
	table.insert(R.G.sesiones, 1, s)
	while #R.G.sesiones > 60 do table.remove(R.G.sesiones) end
	R.G.sesion = nil
	R.Anotar("banda", ("Banda terminada: %s (%d jefes)"):format(s.nombre, #s.jefes), R.Yo())
	R.Cambio("banda")
end

function B.Decir(texto)
	local canal = GetNumRaidMembers() > 0 and "RAID" or (GetNumPartyMembers() > 0 and "PARTY")
	if canal then SendChatMessage("[GP] " .. texto, canal) else R.Print(texto) end
end

-------------------------------------------------------------------- detección de jefes
local jefes = {}   -- guid -> nombre
local ultimoPago = 0
local function mirar(u)
	if not UnitExists(u) or UnitIsFriend("player", u) or UnitIsDead(u) then return end
	local c = UnitClassification(u)
	if c == "worldboss" or (c == "elite" and UnitLevel(u) == -1) then
		local g = UnitGUID(u)
		if g and not jefes[g] then jefes[g] = UnitName(u) end
	end
end
R.Cada(1, function()
	if not B.Sesion() then return end
	mirar("target") mirar("focus")
	for i = 1, 4 do mirar("boss" .. i) end
	for i = 1, GetNumRaidMembers() do mirar("raid" .. i .. "target") end
end)
R.On("COMBAT_LOG_EVENT_UNFILTERED", function(_, _, sub, _, _, _, dg, dn)
	if sub ~= "UNIT_DIED" or not jefes[dg] then return end
	local s = B.Sesion()
	local nombre = jefes[dg] or dn
	jefes[dg] = nil
	if not s then return end
	-- encuentros con varios jefes (Consejo, Gemelas...) cuentan una vez
	if GetTime() - ultimoPago < 45 then return end
	ultimoPago = GetTime()
	table.insert(s.jefes, { nombre = nombre, t = time() })
	R.Anotar("jefe", ("%s derrotado en %s"):format(nombre, s.nombre))
	if s.auto then B.PagarJefe(nombre) end
	R.Cambio("banda")
end)

-- minutos de presencia (cada minuto, los conectados de la banda)
R.Cada(60, function()
	local s = B.Sesion()
	if not s then return end
	for _, n in ipairs(nombresBanda()) do s.presentes[n] = (s.presentes[n] or 0) + 1 end
end)

-------------------------------------------------------------------- subastas
-- B.sub: la subasta que veo (la lleve yo o no)
local S = {}
B.Subasta = S
S.actual = nil

local function avisarCambio() R.Emitir("RH_SUBASTA", S.actual) end

function S.Iniciar(link, minimo, duracion)
	if not R.G then return end
	if not M.SoyOficial() then R.Print("solo un oficial puede subastar con GP.") return end
	if S.actual and S.actual.mia and not S.actual.terminada then R.Print("ya hay una subasta en marcha.") return end
	link = R.Limpio(link)
	if not link:find("|Hitem:") then R.Print("arrastra o enlaza un objeto (Mayús+clic).") return end
	local reg = R.G.reglas
	local sub = { id = R.NuevoId("s"), link = link, min = math.max(1, tonumber(minimo) or reg.pujaMinima or 1),
		dur = tonumber(duracion) or reg.pujaDuracion or 30, ciega = reg.subastaCiega and true or false,
		quien = R.Yo(), mia = true, pujas = {}, inicio = GetTime() }
	sub.fin = GetTime() + sub.dur
	S.actual = sub
	N.Enviar("U", { id = sub.id, l = link, m = sub.min, d = sub.dur, c = sub.ciega }, "RAID")
	local canal = GetNumRaidMembers() > 0 and ((IsRaidLeader() or IsRaidOfficer()) and "RAID_WARNING" or "RAID") or (GetNumPartyMembers() > 0 and "PARTY")
	if canal then
		SendChatMessage(("[GP] Subasta: %s · mínimo %d GP · %d s · %s"):format(link, sub.min, sub.dur,
			sub.ciega and "pujas secretas" or "pujas a la vista"), canal)
		SendChatMessage("[GP] Puja desde la ventana del Registro o susúrrame la cantidad a " .. R.Yo() .. ".", canal == "RAID_WARNING" and "RAID" or canal)
	end
	R.Sonido("subasta")
	avisarCambio()
	return sub
end

local function respuesta(destino, id, ok, texto)
	if destino == R.Yo() then R.Emitir("RH_SUBASTA_RESP", ok, texto) return end
	N.Enviar("R", { id = id, ok = ok, t = texto }, "WHISPER", destino)
end

-- una puja que me llega como subastador
function S.Pujar(nombre, cantidad, id)
	local sub = S.actual
	if not sub or not sub.mia or sub.terminada then return end
	if id and id ~= sub.id then return end
	cantidad = math.floor(tonumber(cantidad) or 0)
	if not M.porNombre[nombre] and M.completa then respuesta(nombre, sub.id, false, "no eres de la hermandad.") return end
	if cantidad < sub.min then respuesta(nombre, sub.id, false, ("el mínimo es %d GP."):format(sub.min)) return end
	local tengo = R.GPm.Saldo(nombre) + (R.G.reglas.limiteNegativo or 0)
	if cantidad > tengo then respuesta(nombre, sub.id, false, ("no te alcanza: tienes %s."):format(R.GP(R.GPm.Saldo(nombre)))) return end
	if not sub.ciega and sub.top and cantidad <= sub.top.v then
		respuesta(nombre, sub.id, false, ("hay que superar %d GP."):format(sub.top.v)) return
	end
	sub.pujas[nombre] = { v = cantidad, t = GetTime() }
	if not sub.top or cantidad > sub.top.v then sub.top = { n = nombre, v = cantidad } end
	-- sin robos de último segundo
	if sub.fin - GetTime() < 6 then sub.fin = GetTime() + 6 end
	respuesta(nombre, sub.id, true, ("puja de %d GP recibida."):format(cantidad))
	if not sub.ciega then N.Enviar("H", { id = sub.id, n = nombre, v = cantidad, f = math.floor(sub.fin - GetTime()) }, "RAID") end
	avisarCambio()
end

-- mi puja (como jugador)
function S.MiPuja(cantidad)
	local sub = S.actual
	if not sub or sub.terminada then return end
	if sub.mia then S.Pujar(R.Yo(), cantidad, sub.id) return end
	N.Enviar("B", { id = sub.id, v = math.floor(tonumber(cantidad) or 0) }, "WHISPER", sub.quien)
	sub.miPuja = math.floor(tonumber(cantidad) or 0)
	avisarCambio()
end

function S.Terminar(cancelar)
	local sub = S.actual
	if not sub or not sub.mia or sub.terminada then return end
	sub.terminada = true
	if cancelar then
		N.Enviar("C", { id = sub.id }, "RAID")
		B.Decir("Subasta cancelada: " .. sub.link)
		avisarCambio()
		return
	end
	-- gana la puja más alta; en empate, la primera
	local gana
	for n, p in pairs(sub.pujas) do
		if not gana or p.v > gana.v or (p.v == gana.v and p.t < gana.t) then gana = { n = n, v = p.v, t = p.t } end
	end
	sub.ganador = gana
	if gana then
		R.GPm.Dar({ gana.n }, -gana.v, "subasta", sub.link:match("%[(.-)%]") or "objeto", { id = "S:" .. sub.id, o = tonumber(sub.link:match("item:(%d+)")) })
		B.Decir(("%s gana %s por %d GP."):format(gana.n, sub.link, gana.v))
		R.Anotar("botin", ("%s ganó %s por %d GP"):format(M.Color(gana.n), sub.link, gana.v), R.Yo())
	else
		B.Decir("Nadie pujó por " .. sub.link .. ".")
	end
	N.Enviar("Z", { id = sub.id, n = gana and gana.n or "", v = gana and gana.v or 0 }, "RAID")
	R.Sonido("fin")
	avisarCambio()
end

R.Cada(0.5, function()
	local sub = S.actual
	if sub and sub.mia and not sub.terminada and GetTime() >= sub.fin then S.Terminar(false) end
end)

-- pujas por susurro normal ("150", "150 gp")
R.On("CHAT_MSG_WHISPER", function(_, msg, quien)
	local sub = S.actual
	if not sub or not sub.mia or sub.terminada then return end
	local v = msg and msg:match("^%s*(%d+)%s*[gG]?[pP]?%s*$")
	if v then S.Pujar(R.Corto(quien), tonumber(v)) end
end)

N.Tipo("U", { requiereHermandad = false, aplicar = function(d, quien)
	if not d.id or not d.l then return end
	S.actual = { id = d.id, link = d.l, min = d.m or 1, dur = d.d or 30, ciega = d.c, quien = quien, pujas = {},
		inicio = GetTime(), fin = GetTime() + (d.d or 30) }
	R.Sonido("subasta")
	avisarCambio()
end })
N.Tipo("B", { aplicar = function(d, quien) S.Pujar(quien, d.v, d.id) end })
N.Tipo("R", { requiereHermandad = false, aplicar = function(d)
	if S.actual and S.actual.id == d.id then R.Emitir("RH_SUBASTA_RESP", d.ok, d.t) end
end })
N.Tipo("H", { requiereHermandad = false, aplicar = function(d)
	local sub = S.actual
	if not sub or sub.id ~= d.id then return end
	sub.top = { n = d.n, v = d.v }
	if d.f then sub.fin = GetTime() + d.f end
	avisarCambio()
end })
N.Tipo("Z", { requiereHermandad = false, aplicar = function(d)
	local sub = S.actual
	if not sub or sub.id ~= d.id then return end
	sub.terminada = true
	sub.ganador = (d.n and d.n ~= "") and { n = d.n, v = d.v } or nil
	R.Sonido("fin")
	avisarCambio()
end })
N.Tipo("C", { requiereHermandad = false, aplicar = function(d)
	local sub = S.actual
	if not sub or sub.id ~= d.id then return end
	sub.terminada, sub.cancelada = true, true
	avisarCambio()
end })
