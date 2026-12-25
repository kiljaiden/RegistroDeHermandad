-- Registro de Hermandad — vida de la hermandad: eventos, tienda de GP, profesiones y reclutamiento
local R = RegistroHermandad
local M = R.Miembros
local N = R.Red

local function mas_nuevo(viejo, nuevo) return not viejo or (nuevo.ts or 0) > (viejo.ts or 0) end

-- =====================================================================================
-- EVENTOS
-- =====================================================================================
local E = {}
R.Eventos = E

E.TIPOS = {
	banda   = { nombre = "Banda",    icono = "Interface\\Icons\\Achievement_Dungeon_Icecrown_IcecrownEntrance" },
	mazmorra = { nombre = "Mazmorras", icono = "Interface\\Icons\\INV_Misc_Key_14" },
	jcj     = { nombre = "JcJ",      icono = "Interface\\Icons\\Achievement_BG_winWSG" },
	social  = { nombre = "Social",   icono = "Interface\\Icons\\INV_Drink_04" },
	reunion = { nombre = "Reunión",  icono = "Interface\\Icons\\INV_Misc_Book_09" },
	otro    = { nombre = "Otro",     icono = "Interface\\Icons\\INV_Misc_QuestionMark" },
}
E.TIPOS_ORDEN = { "banda", "mazmorra", "jcj", "social", "reunion", "otro" }
E.ESTADOS = {
	si    = { nombre = "Voy",          color = "4cc38a" },
	tarde = { nombre = "Llego tarde",  color = "ffa25f" },
	quiza = { nombre = "Tal vez",      color = "e0b252" },
	no    = { nombre = "No puedo",     color = "e5484d" },
}
E.ROLES = {
	tanque  = { nombre = "Tanque",  icono = "Interface\\Icons\\Ability_Defend" },
	sanador = { nombre = "Sanador", icono = "Interface\\Icons\\Spell_Holy_FlashHeal" },
	dps     = { nombre = "Daño",    icono = "Interface\\Icons\\Ability_DualWield" },
}

function E.Lista(incluirPasados)
	local t = {}
	if not R.G then return t end
	local limite = time() - 6 * 3600
	for _, ev in pairs(R.G.eventos) do
		if not ev.borrado and (incluirPasados or (ev.t or 0) >= limite) then t[#t + 1] = ev end
	end
	table.sort(t, function(a, b)
		if incluirPasados then return (a.t or 0) > (b.t or 0) end
		return (a.t or 0) < (b.t or 0)
	end)
	return t
end
function E.Apuntados(id)
	R.G.apuntes[id] = R.G.apuntes[id] or {}
	return R.G.apuntes[id]
end
function E.Cuenta(id)
	local c = { si = 0, tarde = 0, quiza = 0, no = 0, tanque = 0, sanador = 0, dps = 0 }
	for _, a in pairs(E.Apuntados(id)) do
		c[a.e] = (c[a.e] or 0) + 1
		if (a.e == "si" or a.e == "tarde") and a.r then c[a.r] = (c[a.r] or 0) + 1 end
	end
	return c
end
function E.Mio(id) return E.Apuntados(id)[R.Yo()] end

function E.Guardar(d)
	if not M.SoyOficial() then R.Print("solo los oficiales crean eventos.") return end
	local ev = R.G.eventos[d.id or ""] or { id = R.NuevoId("e"), a = R.Yo() }
	ev.titulo = R.Limpio(d.titulo):sub(1, 40)
	ev.tipo = E.TIPOS[d.tipo] and d.tipo or "banda"
	ev.t = d.t
	ev.nota = R.Limpio(d.nota):sub(1, 90)
	ev.gp = tonumber(d.gp) or R.G.reglas.evento
	ev.cupo = tonumber(d.cupo) or 0
	ev.ts = time()
	R.G.eventos[ev.id] = ev
	N.Enviar("E", ev, "GUILD")
	R.Cambio("eventos")
	return ev
end
function E.Borrar(id)
	local ev = R.G.eventos[id]
	if not ev or not M.SoyOficial() then return end
	ev.borrado, ev.ts = true, time()
	N.Enviar("E", { id = ev.id, ts = ev.ts, borrado = true, t = ev.t, titulo = ev.titulo, a = ev.a }, "GUILD")
	R.Cambio("eventos")
end
function E.Apuntarme(id, estado, rol)
	local a = { e = estado, r = rol, ts = time() }
	E.Apuntados(id)[R.Yo()] = a
	N.Enviar("S", { id = id, n = R.Yo(), e = estado, r = rol or "", ts = a.ts }, "GUILD")
	R.Cambio("eventos")
end
-- pasar lista: paga el GP del evento a los presentes (una sola vez por evento)
function E.PasarLista(id, nombres)
	local ev = R.G.eventos[id]
	if not ev or not M.SoyOficial() then return end
	local v = tonumber(ev.gp) or 0
	if v > 0 and #nombres > 0 then
		R.GPm.Dar(nombres, v, "evento", ev.titulo, { id = "E:" .. id })
	end
	ev.pagado, ev.ts = true, time()
	N.Enviar("E", ev, "GUILD")
	R.Anotar("evento", ("Lista pasada en «%s»: %d presentes"):format(ev.titulo, #nombres), R.Yo())
	R.Cambio("eventos")
end

N.Tipo("E", {
	aplicar = function(d, quien)
		if not d.id or (M.completa and not M.EsOficial(quien) and not M.EsOficial(d.a)) then return end
		if mas_nuevo(R.G.eventos[d.id], d) then
			local nuevo = not R.G.eventos[d.id]
			R.G.eventos[d.id] = d
			if nuevo and not d.borrado and (d.t or 0) > time() and R.C.avisoEventos then
				R.Print(("nuevo evento: |cffe0b252%s|r · %s. Apúntate en /rh."):format(d.titulo or "?", R.Fecha(d.t, true)))
				R.Sonido("aviso")
			end
			R.Cambio("eventos")
		end
	end,
	todo = function(desde, enviar)
		for _, ev in pairs(R.G.eventos) do if (ev.ts or 0) >= desde then enviar("E", ev) end end
	end,
})
N.Tipo("S", {
	aplicar = function(d, quien)
		if not d.id or not d.n then return end
		if d.n ~= quien and M.completa and not M.EsOficial(quien) then return end
		local l = E.Apuntados(d.id)
		local nuevo = { e = d.e, r = (d.r ~= "" and d.r) or nil, ts = d.ts or 0 }
		if mas_nuevo(l[d.n], nuevo) then l[d.n] = nuevo R.Cambio("eventos") end
	end,
	todo = function(desde, enviar)
		for id, l in pairs(R.G.apuntes) do
			local ev = R.G.eventos[id]
			if ev and not ev.borrado then
				for n, a in pairs(l) do
					if (a.ts or 0) >= desde then enviar("S", { id = id, n = n, e = a.e, r = a.r or "", ts = a.ts }) end
				end
			end
		end
	end,
})

-- recordatorio 15 minutos antes de los eventos a los que voy
R.Cada(30, function()
	if not R.G or not R.C.avisoEventos then return end
	local ahora = time()
	for _, ev in ipairs(E.Lista()) do
		local mio = E.Mio(ev.id)
		local falta = (ev.t or 0) - ahora
		if mio and (mio.e == "si" or mio.e == "tarde") and falta > 0 and falta <= 900 and not R.G.avisados[ev.id] then
			R.G.avisados[ev.id] = true
			RaidNotice_AddMessage(RaidWarningFrame, ("%s empieza en %d minutos"):format(ev.titulo, math.ceil(falta / 60)), ChatTypeInfo["RAID_WARNING"])
			R.Print(("|cffe0b252%s|r empieza en %d minutos."):format(ev.titulo, math.ceil(falta / 60)))
			R.Sonido("aviso")
		end
	end
end)

-- =====================================================================================
-- TIENDA DE GP
-- =====================================================================================
local T = {}
R.Tienda = T

function T.Objetos()
	local t = {}
	if not R.G then return t end
	for _, o in pairs(R.G.tienda) do if not o.borrado then t[#t + 1] = o end end
	table.sort(t, function(a, b) if (a.cat or "") ~= (b.cat or "") then return (a.cat or "") < (b.cat or "") end return (a.coste or 0) < (b.coste or 0) end)
	return t
end
T.CATEGORIAS = { "Objetos", "Servicios", "Privilegios", "Oro", "Otros" }

function T.Guardar(d)
	if not M.SoyOficial() then R.Print("solo los oficiales llevan la tienda.") return end
	local o = R.G.tienda[d.id or ""] or { id = R.NuevoId("i"), a = R.Yo() }
	o.nombre = R.Limpio(d.nombre):sub(1, 40)
	o.desc = R.Limpio(d.desc):sub(1, 70)
	o.coste = math.max(1, math.floor(tonumber(d.coste) or 1))
	o.stock = math.floor(tonumber(d.stock) or -1)
	o.cat = d.cat or "Otros"
	o.item = tonumber(d.item) or nil
	o.icono = d.icono
	o.ts = time()
	R.G.tienda[o.id] = o
	N.Enviar("I", o, "GUILD")
	R.Cambio("tienda")
	return o
end
function T.Borrar(id)
	local o = R.G.tienda[id]
	if not o or not M.SoyOficial() then return end
	o.borrado, o.ts = true, time()
	N.Enviar("I", { id = id, ts = o.ts, borrado = true, nombre = o.nombre, coste = o.coste }, "GUILD")
	R.Cambio("tienda")
end

function T.Pedidos(soloPendientes)
	local t = {}
	if not R.G then return t end
	for _, p in pairs(R.G.pedidos) do
		if not soloPendientes or p.estado == "pendiente" then t[#t + 1] = p end
	end
	table.sort(t, function(a, b) return (a.t or 0) > (b.t or 0) end)
	return t
end
function T.Reservado(nombre)
	local n = 0
	for _, p in pairs(R.G.pedidos) do if p.n == nombre and p.estado == "pendiente" then n = n + (p.coste or 0) end end
	return n
end

function T.Canjear(id, nota)
	local o = R.G.tienda[id]
	if not o or o.borrado then return end
	if o.stock == 0 then R.Print("agotado.") return end
	local yo = R.Yo()
	local libre = R.GPm.Saldo(yo) - T.Reservado(yo)
	if libre < o.coste then R.Print(("no te alcanza: tienes %s libres y cuesta %s."):format(R.GP(libre), R.GP(o.coste))) return end
	local p = { id = R.NuevoId("p"), n = yo, obj = id, nombre = o.nombre, coste = o.coste, estado = "pendiente",
		nota = R.Limpio(nota):sub(1, 60), t = time(), ts = time() }
	R.G.pedidos[p.id] = p
	N.Enviar("P", p, "GUILD")
	R.Print(("pedido enviado: |cffe0b252%s|r por %s. Un oficial te lo entregará."):format(o.nombre, R.GP(o.coste)))
	R.Cambio("tienda")
end
function T.Resolver(id, aprobar)
	local p = R.G.pedidos[id]
	if not p or p.estado ~= "pendiente" or not M.SoyOficial() then return end
	if aprobar then
		local o = R.G.tienda[p.obj]
		R.GPm.Dar({ p.n }, -(p.coste or 0), "tienda", p.nombre, { id = "P:" .. id, o = o and o.item })
		if o and (o.stock or -1) > 0 then
			o.stock, o.ts = o.stock - 1, time()
			N.Enviar("I", o, "GUILD")
		end
		R.Anotar("tienda", ("%s canjeó %s por %s"):format(M.Color(p.n), p.nombre, R.GP(p.coste)), R.Yo())
	end
	p.estado, p.por, p.ts = aprobar and "entregado" or "rechazado", R.Yo(), time()
	N.Enviar("P", p, "GUILD")
	R.Cambio("tienda")
end
function T.Cancelar(id)
	local p = R.G.pedidos[id]
	if not p or p.n ~= R.Yo() or p.estado ~= "pendiente" then return end
	p.estado, p.ts = "cancelado", time()
	N.Enviar("P", p, "GUILD")
	R.Cambio("tienda")
end

N.Tipo("I", {
	aplicar = function(d, quien)
		if not d.id or (M.completa and not M.EsOficial(quien) and not M.EsOficial(d.a)) then return end
		if mas_nuevo(R.G.tienda[d.id], d) then R.G.tienda[d.id] = d R.Cambio("tienda") end
	end,
	todo = function(desde, enviar)
		for _, o in pairs(R.G.tienda) do if (o.ts or 0) >= desde then enviar("I", o) end end
	end,
})
N.Tipo("P", {
	aplicar = function(d, quien)
		if not d.id or not d.n then return end
		local viejo = R.G.pedidos[d.id]
		-- crear o cancelar: el propio jugador; entregar/rechazar: un oficial
		if M.completa then
			if d.estado == "pendiente" or d.estado == "cancelado" then
				if d.n ~= quien and not M.EsOficial(quien) then return end
			elseif not (M.EsOficial(quien) or M.EsOficial(d.por)) then return end
		end
		if mas_nuevo(viejo, d) then
			R.G.pedidos[d.id] = d
			if d.estado == "pendiente" and not viejo and M.SoyOficial() then
				R.Print(("%s pide |cffe0b252%s|r (%s). Revísalo en la Tienda."):format(M.Color(d.n), d.nombre or "?", R.GP(d.coste)))
				R.Sonido("aviso")
			elseif d.n == R.Yo() and viejo and viejo.estado == "pendiente" and d.estado ~= "pendiente" then
				R.Print(("tu pedido |cffe0b252%s|r fue %s."):format(d.nombre or "?", d.estado == "entregado" and "|cff4cc38aaprobado|r" or "|cffe5484drechazado|r"))
			end
			R.Cambio("tienda")
		end
	end,
	todo = function(desde, enviar)
		for _, p in pairs(R.G.pedidos) do if (p.ts or 0) >= desde then enviar("P", p) end end
	end,
})

-- =====================================================================================
-- PROFESIONES
-- =====================================================================================
local F = {}
R.Profesiones = F

local HECHIZOS = { 2259, 2018, 7411, 4036, 45357, 25229, 2108, 2575, 8613, 3908, 2550, 3273, 7620, 2366 }
local CONOCIDAS = {}
for _, id in ipairs(HECHIZOS) do
	local n = GetSpellInfo(id)
	if n then CONOCIDAS[n] = true end
end
CONOCIDAS["Herboristería"] = true
CONOCIDAS["Herbalism"] = true
F.ICONOS = {
	["Alquimia"] = "Trade_Alchemy", ["Herrería"] = "Trade_BlackSmithing", ["Encantamiento"] = "Trade_Engraving",
	["Ingeniería"] = "Trade_Engineering", ["Inscripción"] = "INV_Inscription_Tradeskill01", ["Joyería"] = "INV_Misc_Gem_01",
	["Peletería"] = "Trade_LeatherWorking", ["Minería"] = "Trade_Mining", ["Desuello"] = "INV_Misc_Pelt_Wolf_01",
	["Sastrería"] = "Trade_Tailoring", ["Cocina"] = "INV_Misc_Food_15", ["Primeros auxilios"] = "Spell_Holy_SealOfSacrifice",
	["Pesca"] = "Trade_Fishing", ["Herboristería"] = "Trade_Herbalism",
}
function F.Icono(nombre)
	return "Interface\\Icons\\" .. (F.ICONOS[nombre] or "INV_Misc_Note_01")
end

function F.Leer()
	local t = {}
	local cab = ""
	for i = 1, GetNumSkillLines() do
		local nombre, esCab, _, nivel, _, _, max = GetSkillLineInfo(i)
		if esCab then cab = nombre or ""
		elseif nombre and (CONOCIDAS[nombre] or cab == TRADE_SKILLS or (SECONDARY_SKILLS and cab == SECONDARY_SKILLS:gsub(":$", ""))) and (max or 0) >= 75 then
			t[#t + 1] = { p = nombre, nv = nivel or 0, max = max or 0 }
		end
	end
	return t
end
function F.Publicar()
	if not R.G then return end
	local lista = {}
	for _, x in ipairs(F.Leer()) do
		local esp = R.Limpio(R.G.especialidad[x.p] or ""):gsub("[|~]", "/"):sub(1, 40)
		lista[#lista + 1] = x.p .. "~" .. x.nv .. "~" .. esp
	end
	local rec = { n = R.Yo(), ts = time(), l = lista }
	R.G.profesiones[R.Yo()] = rec
	if #lista > 0 then N.Enviar("F", rec, "GUILD") end
	R.Cambio("profesiones")
end
-- todas: { [profesión] = { {n, nv, esp}, ... } }
function F.Directorio()
	local d = {}
	if not R.G then return d end
	for n, rec in pairs(R.G.profesiones) do
		if not M.completa or M.porNombre[n] then
			for _, s in ipairs(rec.l or {}) do
				local p, nv, esp = s:match("^(.-)~(%d*)~(.*)$")
				if p then
					d[p] = d[p] or {}
					table.insert(d[p], { n = n, nv = tonumber(nv) or 0, esp = esp })
				end
			end
		end
	end
	for _, l in pairs(d) do table.sort(l, function(a, b) if a.nv ~= b.nv then return a.nv > b.nv end return a.n < b.n end) end
	return d
end
N.Tipo("F", {
	aplicar = function(d, quien)
		if not d.n or d.n ~= quien then return end
		if mas_nuevo(R.G.profesiones[d.n], d) then R.G.profesiones[d.n] = d R.Cambio("profesiones") end
	end,
	todo = function(desde, enviar)
		local mio = R.G.profesiones[R.Yo()]
		if mio then enviar("F", mio) end
	end,
})
R.On("RH_HERMANDAD", function() R.Despues(20, F.Publicar) end)
R.On("SKILL_LINES_CHANGED", function()
	if F.programado then return end
	F.programado = true
	R.Despues(30, function() F.programado = false F.Publicar() end)
end)

-- =====================================================================================
-- REGLAS (las cambia un oficial y llegan a todos)
-- =====================================================================================
function R.GuardarReglas()
	if not M.SoyOficial() then return end
	R.G.reglas.ts = time()
	N.Enviar("G", R.G.reglas, "GUILD")
	R.Cambio("reglas")
end
N.Tipo("G", {
	aplicar = function(d, quien)
		if M.completa and not M.EsOficial(quien) then return end
		if (d.ts or 0) > (R.G.reglas.ts or 0) then
			for k, v in pairs(d) do if R.REGLAS_BASE[k] ~= nil or k == "ts" then R.G.reglas[k] = v end end
			R.Cambio("reglas")
		end
	end,
	todo = function(desde, enviar)
		if (R.G.reglas.ts or 0) > 0 and M.SoyOficial() then enviar("G", R.G.reglas) end
	end,
})

-- =====================================================================================
-- RECLUTAMIENTO
-- =====================================================================================
local RC = {}
R.Reclutar = RC

local CLAVES = { "busco herman", "busco guild", "busco clan", "buscando herman", "buscando guild", "alguna herman",
	"alguna guild", "algun clan", "algún clan", "sin herman", "lf guild", "lfguild", "looking for guild", "lf a guild",
	"quiero entrar a una herman", "me invitan a una herman", "acepto herman", "recluten" }

function RC.Analizar(msg)
	local m = (msg or ""):lower()
	for _, c in ipairs(CLAVES) do if m:find(c, 1, true) then return true end end
	return false
end
local function detectar(msg, quien, canal)
	if not R.G or not R.C.reclutar.detectar or not quien then return end
	quien = R.Corto(quien)
	if quien == R.Yo() or M.porNombre[quien] then return end
	if not RC.Analizar(msg) then return end
	for i, x in ipairs(R.G.reclutas) do
		if x.n == quien then table.remove(R.G.reclutas, i) break end
	end
	table.insert(R.G.reclutas, 1, { n = quien, msg = R.Limpio(msg):sub(1, 200), t = time(), canal = canal })
	while #R.G.reclutas > 120 do table.remove(R.G.reclutas) end
	R.Cambio("reclutas")
end
R.On("CHAT_MSG_CHANNEL", function(_, msg, quien, _, _, _, _, _, _, canal) detectar(msg, quien, canal) end)
R.On("CHAT_MSG_WHISPER", function(_, msg, quien) detectar(msg, quien, "susurro") end)
R.On("CHAT_MSG_SAY", function(_, msg, quien) detectar(msg, quien, "decir") end)
R.On("CHAT_MSG_YELL", function(_, msg, quien) detectar(msg, quien, "gritar") end)

function RC.Canales()
	local t = {}
	local l = { GetChannelList() }
	for i = 1, #l, 2 do t[#t + 1] = { id = l[i], nombre = l[i + 1] } end
	return t
end
function RC.Anunciar()
	local c = R.C.reclutar
	local msg = R.Limpio(c.mensaje)
	if msg == "" then R.Print("escribe primero el anuncio en Reclutamiento.") return end
	if (c.canal or 0) <= 0 then R.Print("elige un canal para el anuncio.") return end
	SendChatMessage(msg:sub(1, 255), "CHANNEL", nil, c.canal)
	c.ultimo = time()
	R.Cambio("reclutas")
end
function RC.Susurrar(nombre)
	local c = R.C.reclutar
	local guild = GetGuildInfo("player") or "la hermandad"
	local txt = R.Limpio(c.susurro)
	if txt == "" then txt = ("¡Hola! Vi que buscas hermandad. En <%s> estamos reclutando, ¿te interesa?"):format(guild) end
	SendChatMessage(txt:gsub("{hermandad}", guild):sub(1, 255), "WHISPER", nil, nombre)
end
function RC.Invitar(nombre)
	if not M.Puede("invitar") then R.Print("tu rango no puede invitar.") return end
	GuildInvite(nombre)
	for _, x in ipairs(R.G.reclutas) do if x.n == nombre then x.invitado = time() end end
	R.Anotar("reclutar", ("Invitación enviada a %s"):format(nombre), R.Yo())
	R.Cambio("reclutas")
end
R.Cada(30, function()
	local c = R.C and R.C.reclutar
	if not c or not c.auto or not R.G then return end
	if time() - (c.ultimo or 0) >= (c.minutos or 15) * 60 then RC.Anunciar() end
end)
