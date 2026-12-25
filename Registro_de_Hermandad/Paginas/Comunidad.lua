-- Registro de Hermandad — Profesiones, Reclutamiento, Registro y Ajustes
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros

-- (2.0.1) fuente y tamaño de letra de la ventana (Letra.lua, botón «Aa» junto al tamaño de la ventana)
local LT = select(2, ...).Letra
LT.escalaPropia = { leer = function() return R.C and R.C.escala or 1 end, poner = function(v)
	if not R.C then return end
	R.C.escala = v; if R.Ventana and R.Ventana.f then R.Ventana.f:SetScale(v) end
end }
LT:Init(function()
	if not R.C then return nil end
	R.C.letra = R.C.letra or {}
	return R.C.letra
end)
LT:Add("RegistroHermandadVentana")

-- =====================================================================================
-- PROFESIONES
-- =====================================================================================
local PF = {}
function PF.crear(p)
	PF.pub = U.Boton(p, "Publicar mis profesiones", "primario", 190, 28, function() R.Profesiones.Publicar() R.Print("profesiones publicadas.") end)
	PF.pub:SetPoint("TOPLEFT", 20, -14)
	PF.esp = U.Boton(p, "Mi especialidad", "normal", 140, 28, function()
		local campos = {}
		for _, x in ipairs(R.Profesiones.Leer()) do campos[#campos + 1] = { x.p, x.p .. " (" .. x.nv .. ")", R.G.especialidad[x.p] or "", "Ej.: gemas épicas, parches, frascos" } end
		if #campos == 0 then R.Print("no tienes profesiones.") return end
		U.Dialogo({ titulo = "Tu especialidad", campos = campos, aceptar = "Guardar y publicar", alAceptar = function(v)
			for k, t in pairs(v) do R.G.especialidad[k] = R.Limpio(t) end
			R.Profesiones.Publicar()
		end })
	end)
	PF.esp:SetPoint("LEFT", PF.pub, "RIGHT", 8, 0)
	PF.profs = U.Lista(p, {
		{ "Profesión", nil, icono = function(x) return R.Profesiones.Icono(x.p) end, texto = function(x) return x.p end, orden = function(x) return x.p end },
		{ "", 40, "RIGHT", texto = function(x) return U.Pinta(C.tenue, #x.l) end },
	}, 28)
	PF.profs:SetPoint("TOPLEFT", 20, -52) PF.profs:SetPoint("BOTTOMLEFT", 20, 20) PF.profs:SetWidth(240)
	PF.profs.seleccionable = true
	PF.profs.alClic = function(x) PF.elegida = x.p PF.refrescar() end
	PF.gente = U.Lista(p, {
		{ "Artesano", 150, texto = function(x) local m = M.porNombre[x.n] return M.Color(x.n) .. ((m and m.online) and U.Pinta(C.ok, " ●") or "") end, orden = function(x) return x.n end },
		{ "Nivel", 50, "RIGHT", texto = function(x) return x.nv end, orden = function(x) return x.nv end, descendente = true },
		{ "Especialidad", nil, texto = function(x) return U.Pinta(C.tenue, x.esp) end },
	}, 24)
	PF.gente:SetPoint("TOPLEFT", PF.profs, "TOPRIGHT", 12, 0) PF.gente:SetPoint("BOTTOMRIGHT", -20, 20)
	PF.gente.ordenCol, PF.gente.ordenInv = 2, true
	PF.gente.alClic = function(x) ChatFrame_OpenChat("/w " .. x.n .. " Hola, te vi en el registro de profesiones: ") end
end
function PF.refrescar()
	if not PF.profs then return end
	local d = R.Profesiones.Directorio()
	local t = {}
	for p, l in pairs(d) do t[#t + 1] = { p = p, l = l } end
	table.sort(t, function(a, b) return a.p < b.p end)
	PF.profs:Datos(t, "Nadie ha publicado aún sus profesiones.")
	PF.profs.elegido = nil
	for _, x in ipairs(t) do if x.p == PF.elegida then PF.profs.elegido = x end end
	if not PF.profs.elegido then PF.profs.elegido = t[1] PF.elegida = t[1] and t[1].p end
	PF.profs:Pintar()
	PF.gente:Datos(PF.profs.elegido and PF.profs.elegido.l or {}, "Elige una profesión.")
end
R.Pagina({ clave = "profesiones", titulo = "Profesiones", icono = "Interface\\Icons\\Trade_BlackSmithing", orden = 7,
	cambios = { "profesiones", "miembros" }, crear = PF.crear, refrescar = PF.refrescar })

-- =====================================================================================
-- RECLUTAMIENTO
-- =====================================================================================
local RC = {}
function RC.crear(p)
	local c = R.C.reclutar
	local a = U.Tarjeta(p, "Anuncio de reclutamiento", "Interface\\Icons\\INV_Letter_15")
	a:SetPoint("TOPLEFT", 20, -18) a:SetPoint("TOPRIGHT", -20, -18) a:SetHeight(150)
	RC.msg = U.Entrada(a, 400, 26, "<Mi hermandad> recluta para ICC 25: tanques y sanadores. ¡Susurra!")
	RC.msg:SetPoint("TOPLEFT", 14, -34) RC.msg:SetPoint("RIGHT", -14, 0)
	RC.msg.alCambiar = function(t) c.mensaje = t end
	RC.sus = U.Entrada(a, 400, 26, "Susurro a quien busca hermandad ({hermandad} = el nombre)")
	RC.sus:SetPoint("TOPLEFT", RC.msg, "BOTTOMLEFT", 0, -8) RC.sus:SetPoint("RIGHT", -14, 0)
	RC.sus.alCambiar = function(t) c.susurro = t end
	RC.canal = U.Selector(a, 170, {}, function(v) c.canal = v end)
	RC.canal:SetPoint("BOTTOMLEFT", 14, 14)
	RC.min = U.Entrada(a, 50, 26, "min")
	RC.min:SetPoint("LEFT", RC.canal, "RIGHT", 8, 0)
	RC.min.alCambiar = function() c.minutos = math.max(5, RC.min:Numero() or 15) end
	RC.auto = U.Casilla(a, "Repetir cada estos minutos", function(v) c.auto = v end)
	RC.auto:SetPoint("LEFT", RC.min, "RIGHT", 10, 0)
	RC.det = U.Casilla(a, "Detectar a quien busca hermandad", function(v) c.detectar = v end)
	RC.det:SetPoint("LEFT", RC.auto, "RIGHT", 14, 0)
	RC.ya = U.Boton(a, "Anunciar ahora", "primario", 130, 26, function() R.Reclutar.Anunciar() end)
	RC.ya:SetPoint("BOTTOMRIGHT", -14, 14)
	RC.lista = U.Lista(p, {
		{ "Busca hermandad", 130, texto = function(x) return x.n .. (x.invitado and U.Pinta(C.ok, " ✓") or "") end, orden = function(x) return x.n end },
		{ "Mensaje", nil, texto = function(x) return U.Pinta(C.tenue, x.msg) end },
		{ "Cuándo", 90, "RIGHT", texto = function(x) return U.Pinta(C.tenue, R.Hace(x.t)) end, orden = function(x) return x.t end, descendente = true },
	}, 24)
	RC.lista:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, -12) RC.lista:SetPoint("BOTTOMRIGHT", -20, 20)
	RC.lista.alClic = function(x, _, fila)
		U.Menu(fila, { { titulo = true, texto = x.n },
			{ texto = "Susurrar con el mensaje", fn = function() R.Reclutar.Susurrar(x.n) end },
			{ texto = "Invitar a la hermandad", color = C.ok, desactivado = not M.Puede("invitar"), fn = function() R.Reclutar.Invitar(x.n) end },
			{ texto = "Quitar de la lista", fn = function()
				for i, y in ipairs(R.G.reclutas) do if y == x then table.remove(R.G.reclutas, i) break end end
				R.Cambio("reclutas") end } }, 200)
	end
end
function RC.refrescar()
	if not RC.lista then return end
	local c = R.C.reclutar
	RC.msg:Poner(c.mensaje) RC.sus:Poner(c.susurro) RC.min:Poner(tostring(c.minutos))
	RC.auto:Poner(c.auto) RC.det:Poner(c.detectar)
	local op = {}
	for _, x in ipairs(R.Reclutar.Canales()) do op[#op + 1] = { x.id, x.id .. ". " .. x.nombre } end
	RC.canal:Opciones(op)
	RC.canal:Poner(c.canal)
	if (c.canal or 0) == 0 then RC.canal:Texto("Elige canal") end
	RC.lista:Datos(R.G.reclutas, "Aquí saldrá quien diga «busco hermandad» en los canales.")
end
R.Pagina({ clave = "reclutar", titulo = "Reclutamiento", icono = "Interface\\Icons\\Achievement_GuildPerk_MassResurrection", orden = 8,
	cambios = { "reclutas" }, crear = RC.crear, refrescar = RC.refrescar, oficial = true,
	insignia = function()
		local n = 0
		for _, x in ipairs(R.G and R.G.reclutas or {}) do if time() - x.t < 3600 and not x.invitado then n = n + 1 end end
		return n
	end })

-- =====================================================================================
-- REGISTRO
-- =====================================================================================
local RG = {}
local TIPOS = {
	ingreso = { "Ingresos", "Interface\\Icons\\Spell_Holy_ChampionsBond", C.ok }, salida = { "Salidas", "Interface\\Icons\\Spell_Shadow_SacrificialShield", C.peligro },
	ascenso = { "Ascensos", "Interface\\Icons\\Spell_Holy_HealingAura", C.oro }, degradacion = { "Degradaciones", "Interface\\Icons\\Spell_Shadow_CurseOfTounges", C.naranja },
	nivel = { "Nivel 80", "Interface\\Icons\\Achievement_Level_80", C.azul }, nota = { "Notas", "Interface\\Icons\\INV_Misc_Note_01", C.tenue },
	gs = { "GearScore", "Interface\\Icons\\INV_Chest_Plate26", C.azul }, banda = { "Bandas", "Interface\\Icons\\Achievement_Dungeon_Icecrown_IcecrownEntrance", C.oro },
	jefe = { "Jefes", "Interface\\Icons\\Achievement_Boss_LichKing", C.oro }, botin = { "Botín", "Interface\\Icons\\INV_Hammer_15", C.naranja },
	tienda = { "Tienda", "Interface\\Icons\\INV_Misc_Bag_10_Blue", C.naranja }, evento = { "Eventos", "Interface\\Icons\\INV_Misc_Note_02", C.ok },
	gp = { "GP", "Interface\\Icons\\INV_Misc_Coin_02", C.oro }, reclutar = { "Reclutamiento", "Interface\\Icons\\Achievement_GuildPerk_MassResurrection", C.ok },
}
function RG.crear(p)
	local op = { { "", "Todo" } }
	for k, v in pairs(TIPOS) do op[#op + 1] = { k, v[1], v[2] } end
	table.sort(op, function(a, b) if a[1] == "" then return true elseif b[1] == "" then return false end return a[2] < b[2] end)
	RG.sel = U.Selector(p, 180, op, function(v) RG.tipo = v ~= "" and v or nil RG.refrescar() end)
	RG.sel:SetPoint("TOPLEFT", 20, -14)
	RG.sel:Poner("")
	RG.lista = U.Lista(p, {
		{ "Cuándo", 110, texto = function(e) return U.Pinta(C.tenue, R.FechaCorta(e.t)) end },
		{ "Qué pasó", nil, icono = function(e) return (TIPOS[e.tipo] or TIPOS.nota)[2] end, texto = function(e) return e.texto end },
		{ "Por", 110, texto = function(e) return U.Pinta(C.tenue, e.quien or "") end },
	}, 24)
	RG.lista:SetPoint("TOPLEFT", 20, -52) RG.lista:SetPoint("BOTTOMRIGHT", -20, 20)
end
function RG.refrescar()
	if not RG.lista then return end
	local t = {}
	for _, e in ipairs(R.G.registro) do if not RG.tipo or e.tipo == RG.tipo then t[#t + 1] = e end end
	RG.lista:Datos(t, "El registro empieza a llenarse a partir de ahora.")
end
R.Pagina({ clave = "registro", titulo = "Registro", icono = "Interface\\Icons\\INV_Misc_Book_09", orden = 9,
	cambios = { "registro" }, crear = RG.crear, refrescar = RG.refrescar })

-- =====================================================================================
-- AJUSTES
-- =====================================================================================
local AJ = {}
local REGLAS = {
	{ "jefe", "GP por jefe" }, { "puntual", "GP por puntualidad" }, { "completa", "GP por banda completa" }, { "evento", "GP por evento" },
	{ "logro", "GP por logro" }, { "decaimiento", "% de decaimiento semanal" }, { "pujaMinima", "Puja mínima" }, { "pujaDuracion", "Segundos de subasta" },
	{ "limiteNegativo", "GP negativo permitido" }, { "rangoOficial", "Rango máx. de oficial (0 = maestro)" },
}
function AJ.crear(p)
	local i = U.Tarjeta(p, "Interfaz", "Interface\\Icons\\INV_Misc_Gear_01")
	i:SetPoint("TOPLEFT", 20, -18) i:SetPoint("TOPRIGHT", p, "TOP", -6, -18) i:SetHeight(250)
	local y = -36
	local function casilla(texto, get, set)
		local c = U.Casilla(i, texto, set)
		c:SetPoint("TOPLEFT", 14, y)
		c.get = get
		y = y - 26
		return c
	end
	AJ.cas = {
		casilla("Botón en el minimapa", function() return not R.C.minimapa.oculto end, function(v) R.Ventana.Minimapa(v) end),
		casilla("Sonidos", function() return R.C.sonidos end, function(v) R.C.sonidos = v end),
		casilla("Ventana de subasta al empezar una", function() return R.C.subastaPopup end, function(v) R.C.subastaPopup = v end),
		casilla("Avisos de eventos", function() return R.C.avisoEventos end, function(v) R.C.avisoEventos = v end),
		casilla("Poner el GearScore en la nota pública al inspeccionar", function() return R.C.gs.auto end, function(v) R.C.gs.auto = v end),
		casilla("Usar el GS2 de GearScore2 (si no, el GS clásico propio)", function() return R.C.gs.tipo == "gs2" end, function(v) R.C.gs.tipo = v and "gs2" or "legacy" end),
	}
	local esc = U.Texto(i, F.textoM)
	esc:SetPoint("TOPLEFT", 14, y - 6)
	AJ.esc = esc
	local menos = U.Boton(i, "-", "normal", 26, 22, function() R.C.escala = math.max(0.7, R.C.escala - 0.05) R.Ventana.f:SetScale(R.C.escala) AJ.refrescar() end)
	menos:SetPoint("LEFT", esc, "RIGHT", 10, 0)
	local mas = U.Boton(i, "+", "normal", 26, 22, function() R.C.escala = math.min(1.4, R.C.escala + 0.05) R.Ventana.f:SetScale(R.C.escala) AJ.refrescar() end)
	mas:SetPoint("LEFT", menos, "RIGHT", 4, 0)
	local aa = LT:Button(i, { acento = C.acento or C.oro, texto = C.texto, tenue = C.tenue }, false, "Letra de la ventana")
	aa:SetSize(30, 22); aa:SetPoint("LEFT", mas, "RIGHT", 10, 0)
	local dias = U.Entrada(i, 50, 22, "días")
	dias:SetPoint("TOPLEFT", 14, y - 36)
	dias.alCambiar = function() R.C.inactivoDias = math.max(1, dias:Numero() or 30) end
	AJ.dias = dias
	local de = U.Texto(i, F.texto, C.tenue)
	de:SetPoint("LEFT", dias, "RIGHT", 8, 0)
	de:SetText("días sin conectar = inactivo")

	local g = U.Tarjeta(p, "Reglas del GP (las cambia un oficial y llegan a todos)", "Interface\\Icons\\INV_Misc_Coin_02")
	g:SetPoint("TOPLEFT", p, "TOP", 6, -18) g:SetPoint("BOTTOMRIGHT", -20, 20)
	AJ.reglas = {}
	for n, d in ipairs(REGLAS) do
		local e = U.Entrada(g, 70, 24, "")
		e:SetPoint("TOPLEFT", 14, -34 - (n - 1) * 30)
		local t = U.Texto(g, F.texto)
		t:SetPoint("LEFT", e, "RIGHT", 10, 0)
		t:SetText(d[2])
		AJ.reglas[d[1]] = e
	end
	AJ.ciega = U.Casilla(g, "Subastas con pujas secretas", nil)
	AJ.ciega:SetPoint("TOPLEFT", 14, -34 - #REGLAS * 30)
	AJ.guardar = U.Boton(g, "Guardar reglas", "primario", 140, 28, function()
		for k, e in pairs(AJ.reglas) do local v = e:Numero() if v then R.G.reglas[k] = v end end
		R.G.reglas.subastaCiega = AJ.ciega.valor
		R.GuardarReglas()
		R.Print("reglas guardadas y enviadas a la hermandad.")
	end)
	AJ.guardar:SetPoint("BOTTOMLEFT", 14, 14)

	local d = U.Tarjeta(p, "Datos", "Interface\\Icons\\INV_Misc_Book_11")
	d:SetPoint("TOPLEFT", i, "BOTTOMLEFT", 0, -12) d:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -6, 20)
	local s = U.Boton(d, "Sincronizar todo", "normal", 150, 28, function() R.Red.Sincronizar(true) R.Print("pidiendo todo a la hermandad...") end)
	s:SetPoint("TOPLEFT", 14, -36)
	local b = U.Boton(d, "Borrar mis datos de esta hermandad", "peligro", 250, 28, function()
		U.Confirmar("Borrar datos locales", "Se borra tu copia del libro, eventos y registro de esta hermandad. Luego puedes volver a sincronizar.", "Borrar",
			function() RegistroHermandadDatos.hermandades[R.claveG] = nil R.G, R.claveG = nil, nil R.CargarHermandad() R.Cambio("todo") end)
	end)
	b:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -8)
	AJ.info = U.Texto(d, F.pequeno, C.tenue)
	AJ.info:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -10)
	AJ.info:SetPoint("RIGHT", -14, 0)
end
function AJ.refrescar()
	if not AJ.cas then return end
	for _, c in ipairs(AJ.cas) do c:Poner(c.get()) end
	AJ.esc:SetText(("Tamaño de la ventana: %d%%"):format(R.C.escala * 100 + 0.5))
	AJ.dias:Poner(tostring(R.C.inactivoDias))
	local of = M.SoyOficial()
	for k, e in pairs(AJ.reglas) do e:Poner(tostring(R.G.reglas[k] or 0)) e:SetAlpha(of and 1 or 0.5) e.e:EnableKeyboard(of) end
	AJ.ciega:Poner(R.G.reglas.subastaCiega)
	U.Mostrar(AJ.guardar, of)
	AJ.info:SetText(("%d movimientos de GP · %d eventos · %d registros · última sincronización %s"):format(
		R.Contar(R.G.libro), R.Contar(R.G.eventos), #R.G.registro, R.Hace(R.G.ultimaSync)))
end
R.Pagina({ clave = "ajustes", titulo = "Ajustes", icono = "Interface\\Icons\\INV_Misc_Gear_01", orden = 20,
	cambios = { "reglas", "gp" }, crear = AJ.crear, refrescar = AJ.refrescar })
