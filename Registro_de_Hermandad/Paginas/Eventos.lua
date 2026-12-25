-- Registro de Hermandad — Eventos: calendario, inscripción con rol y pase de lista con GP
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local E = R.Eventos
local P = {}
R.PaginaEventos = P

function P.Ver(id) P.id = id if P.lista then P.refrescar() end end

local function editar(ev)
	ev = ev or {}
	U.Dialogo({ titulo = ev.id and "Editar evento" or "Nuevo evento",
		texto = "Tipos: banda, mazmorra, jcj, social, reunion, otro. Fecha: 25/12 21:30, «hoy 21:00» o «mañana 20:30».",
		campos = { { "titulo", "Título", ev.titulo, "ICC 25 heroica" }, { "fecha", "Fecha y hora", ev.t and date("%d/%m/%Y %H:%M", ev.t) or "" },
			{ "tipo", "Tipo", ev.tipo or "banda" }, { "gp", "GP por asistir", ev.gp or R.G.reglas.evento },
			{ "nota", "Nota", ev.nota, "Requisitos, punto de reunión..." } },
		aceptar = "Guardar", alAceptar = function(v)
			local t = R.LeerFecha(v.fecha)
			if not t or R.Limpio(v.titulo) == "" then R.Print("pon un título y una fecha válida (p. ej. 25/12 21:30).") return true end
			local nuevo = E.Guardar({ id = ev.id, titulo = v.titulo, t = t, tipo = R.Limpio(v.tipo):lower(), gp = v.gp, nota = v.nota })
			if nuevo then P.id = nuevo.id end
		end })
end

function P.crear(p)
	P.nuevo = U.Boton(p, "Nuevo evento", "primario", 130, 28, function() editar() end)
	P.nuevo:SetPoint("TOPLEFT", 20, -14)
	P.pasados = U.Casilla(p, "Ver pasados", function(v) P.verPasados = v P.refrescar() end)
	P.pasados:SetPoint("LEFT", P.nuevo, "RIGHT", 12, 0)

	P.lista = U.Lista(p, {
		{ "Evento", nil, icono = function(ev) return (E.TIPOS[ev.tipo] or E.TIPOS.otro).icono end,
			texto = function(ev) return ev.titulo .. "\n" .. U.Pinta(C.tenue, R.Fecha(ev.t, true)) end },
		{ "Van", 44, "RIGHT", texto = function(ev) local c = E.Cuenta(ev.id) return U.Pinta(C.ok, c.si + c.tarde) end },
	}, 40)
	P.lista:SetPoint("TOPLEFT", 20, -52) P.lista:SetPoint("BOTTOMLEFT", 20, 20)
	P.lista:SetWidth(300)
	P.lista.seleccionable = true
	P.lista.alClic = function(ev) P.id = ev.id P.refrescar() end

	local d = U.Panel(p, C.panel)
	d:SetPoint("TOPLEFT", P.lista, "TOPRIGHT", 14, 0) d:SetPoint("BOTTOMRIGHT", -20, 20)
	P.d = d
	d.ic = U.Icono(d, 44, nil)
	d.ic:SetPoint("TOPLEFT", 16, -16)
	d.t = U.Texto(d, F.grande)
	d.t:SetPoint("TOPLEFT", d.ic, "TOPRIGHT", 12, -2)
	d.f = U.Texto(d, F.texto, C.oroC)
	d.f:SetPoint("TOPLEFT", d.t, "BOTTOMLEFT", 0, -4)
	d.n = U.Texto(d, F.texto, C.tenue)
	d.n:SetPoint("TOPLEFT", d.ic, "BOTTOMLEFT", 0, -12)
	d.n:SetPoint("RIGHT", -16, 0)
	d.botones = {}
	local x = 16
	for _, e in ipairs({ "si", "tarde", "quiza", "no" }) do
		local b = U.Boton(d, E.ESTADOS[e].nombre, e == "si" and "exito" or (e == "no" and "peligro" or "normal"), 96, 26,
			function() E.Apuntarme(P.id, e, P.rol) end)
		b:SetPoint("TOPLEFT", x, -118)
		d.botones[e] = b
		x = x + 102
	end
	d.rol = U.Selector(d, 120, { { "tanque", "Tanque", E.ROLES.tanque.icono }, { "sanador", "Sanador", E.ROLES.sanador.icono }, { "dps", "Daño", E.ROLES.dps.icono } },
		function(v) P.rol = v local mio = E.Mio(P.id) if mio then E.Apuntarme(P.id, mio.e, v) end end)
	d.rol:SetPoint("TOPLEFT", x + 4, -118)
	d.apuntados = U.Lista(d, {
		{ "Apuntados", nil, icono = function(a) return a.r and E.ROLES[a.r] and E.ROLES[a.r].icono end, texto = function(a) return M.Color(a.n) end, orden = function(a) return a.n end },
		{ "Estado", 110, texto = function(a) local e = E.ESTADOS[a.e] or {} return "|cff" .. (e.color or "ffffff") .. (e.nombre or a.e) .. "|r" end, orden = function(a) return a.orden end },
	}, 22)
	d.apuntados:SetPoint("TOPLEFT", 16, -156) d.apuntados:SetPoint("BOTTOMRIGHT", -16, 52)
	d.apuntados.ordenCol = 2
	d.editar = U.Boton(d, "Editar", "normal", 80, 26, function() editar(R.G.eventos[P.id]) end)
	d.editar:SetPoint("BOTTOMLEFT", 16, 16)
	d.borrar = U.Boton(d, "Borrar", "peligro", 80, 26, function()
		U.Confirmar("Borrar evento", "Se borra para toda la hermandad.", "Borrar", function() E.Borrar(P.id) P.id = nil end)
	end)
	d.borrar:SetPoint("LEFT", d.editar, "RIGHT", 6, 0)
	d.lista = U.Boton(d, "Pasar lista y pagar GP", "primario", 190, 26, function()
		local ev = R.G.eventos[P.id]
		-- presentes: los de la banda/grupo, o si no hay grupo, los apuntados conectados
		local l = {}
		for _, x in ipairs(M.EnBanda(true)) do if x.online then l[#l + 1] = x.nombre end end
		if #l <= 1 then
			l = {}
			for n, a in pairs(E.Apuntados(P.id)) do
				local m = M.porNombre[n]
				if (a.e == "si" or a.e == "tarde") and m and m.online then l[#l + 1] = n end
			end
		end
		U.Confirmar("Pasar lista", ("%d presentes recibirán %d GP por «%s»:\n%s"):format(#l, ev.gp or 0, ev.titulo, table.concat(l, ", ")),
			"Pagar", function() E.PasarLista(P.id, l) end, "primario")
	end)
	d.lista:SetPoint("BOTTOMRIGHT", -16, 16)
	d.vacio = U.Texto(d, F.titulo, C.apagado, "CENTER")
	d.vacio:SetPoint("CENTER")
end

function P.refrescar()
	if not P.lista then return end
	local of = M.SoyOficial()
	U.Mostrar(P.nuevo, of)
	local l = E.Lista(P.verPasados)
	P.lista:Datos(l, "No hay eventos. " .. (of and "Crea el primero." or ""))
	local ev = P.id and R.G.eventos[P.id]
	if not ev or ev.borrado then ev = l[1] P.id = ev and ev.id end
	P.lista.elegido = ev
	P.lista:Pintar()
	local d = P.d
	for _, r in ipairs({ d.ic, d.t, d.f, d.n, d.rol, d.apuntados, d.editar, d.borrar, d.lista }) do U.Mostrar(r, ev ~= nil) end
	for _, b in pairs(d.botones) do U.Mostrar(b, ev ~= nil) end
	d.vacio:SetText(ev and "" or "Elige un evento")
	if not ev then return end
	local tipo = E.TIPOS[ev.tipo] or E.TIPOS.otro
	d.ic:Poner(tipo.icono)
	d.t:SetText(ev.titulo)
	d.f:SetText(R.Fecha(ev.t, true) .. U.Pinta(C.tenue, " · " .. tipo.nombre .. " · organiza " .. (ev.a or "?") ..
		" · " .. (ev.gp or 0) .. " GP por asistir" .. (ev.pagado and " (pagado)" or "")))
	d.n:SetText(ev.nota ~= "" and ev.nota or U.Pinta(C.apagado, "Sin nota."))
	local mio = E.Mio(ev.id)
	for e, b in pairs(d.botones) do b:SetAlpha((not mio or mio.e == e) and 1 or 0.45) end
	P.rol = mio and mio.r or P.rol
	d.rol:Poner(P.rol)
	if not P.rol then d.rol:Texto("Tu rol") end
	local ap, ORD = {}, { si = 1, tarde = 2, quiza = 3, no = 4 }
	for n, a in pairs(E.Apuntados(ev.id)) do ap[#ap + 1] = { n = n, e = a.e, r = a.r, orden = ORD[a.e] or 9, nombre = n } end
	local c = E.Cuenta(ev.id)
	d.apuntados.cols[1][1] = ("Apuntados · %d van (%d T · %d S · %d D)"):format(c.si + c.tarde, c.tanque, c.sanador, c.dps)
	d.apuntados:Datos(ap, "Nadie se ha apuntado aún.")
	U.Mostrar(d.editar, of) U.Mostrar(d.borrar, of) U.Mostrar(d.lista, of and not ev.pagado)
end

R.Pagina({ clave = "eventos", titulo = "Eventos", icono = "Interface\\Icons\\INV_Misc_Note_02", orden = 5,
	cambios = { "eventos" }, crear = P.crear, refrescar = P.refrescar,
	insignia = function()
		local n = 0
		for _, ev in ipairs(R.Eventos.Lista()) do if not R.Eventos.Mio(ev.id) then n = n + 1 end end
		return n
	end })
