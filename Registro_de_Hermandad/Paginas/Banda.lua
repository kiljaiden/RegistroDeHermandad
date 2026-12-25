-- Registro de Hermandad — Banda: sesión con GP automático por jefe y subastas de botín
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local B = R.Banda
local P = {}

function P.crear(p)
	-- tarjeta de sesión
	local s = U.Tarjeta(p, "Banda de la hermandad", "Interface\\Icons\\Achievement_Dungeon_Icecrown_IcecrownEntrance")
	s:SetPoint("TOPLEFT", 20, -18) s:SetPoint("TOPRIGHT", -20, -18) s:SetHeight(128)
	P.s = s
	s.t = U.Texto(s, F.titulo)
	s.t:SetPoint("TOPLEFT", 14, -34)
	s.d = U.Texto(s, F.pequeno, C.tenue)
	s.d:SetPoint("TOPLEFT", s.t, "BOTTOMLEFT", 0, -5)
	s.d:SetPoint("RIGHT", -14, 0)
	s.nombre = U.Entrada(s, 220, 28, "Nombre (p. ej. ICC 25 heroica)")
	s.nombre:SetPoint("BOTTOMLEFT", 14, 14)
	s.empezar = U.Boton(s, "Empezar banda", "primario", 130, 28, function() B.Iniciar(s.nombre:Valor()) end)
	s.empezar:SetPoint("LEFT", s.nombre, "RIGHT", 8, 0)
	s.puntual = U.Boton(s, "Pagar puntualidad", "exito", 150, 28, function() B.Puntualidad() end)
	s.puntual:SetPoint("BOTTOMLEFT", 14, 14)
	s.auto = U.Casilla(s, "Pagar los jefes solos", function(v) if B.Sesion() then B.Sesion().auto = v end end)
	s.auto:SetPoint("LEFT", s.puntual, "RIGHT", 14, 0)
	s.terminar = U.Boton(s, "Terminar y pagar", "primario", 140, 28, function()
		U.Confirmar("Terminar la banda", "Se paga el bonus de banda completa a los presentes.", "Terminar", function() B.Terminar(true) end, "primario")
	end)
	s.terminar:SetPoint("BOTTOMRIGHT", -14, 14)
	s.sinPagar = U.Boton(s, "Terminar sin bonus", "normal", 140, 28, function() B.Terminar(false) end)
	s.sinPagar:SetPoint("RIGHT", s.terminar, "LEFT", -8, 0)

	-- subasta
	local a = U.Tarjeta(p, "Subastar botín por GP", "Interface\\Icons\\INV_Hammer_15")
	a:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -12) a:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", 0, -12) a:SetHeight(84)
	P.a = a
	a.link = U.Entrada(a, 300, 28, "Mayús+clic en el objeto para ponerlo aquí")
	a.link:SetPoint("BOTTOMLEFT", 14, 14)
	a.min = U.Entrada(a, 70, 28, "Mínimo")
	a.min:SetPoint("LEFT", a.link, "RIGHT", 8, 0)
	a.dur = U.Entrada(a, 60, 28, "Seg.")
	a.dur:SetPoint("LEFT", a.min, "RIGHT", 8, 0)
	a.ir = U.Boton(a, "Subastar", "primario", 110, 28, function()
		B.Subasta.Iniciar(a.link:Valor(), a.min:Numero(), a.dur:Numero())
		a.link:Poner("")
	end)
	a.ir:SetPoint("LEFT", a.dur, "RIGHT", 8, 0)
	a.info = U.Texto(a, F.pequeno, C.tenue)
	a.info:SetPoint("LEFT", a.ir, "RIGHT", 12, 0)
	a.info:SetPoint("RIGHT", -14, 0)

	-- presentes y jefes
	P.lista = U.Lista(p, {
		{ "Presentes", nil, texto = function(x) return M.Color(x.nombre) end, orden = function(x) return x.nombre end },
		{ "Minutos", 70, "RIGHT", texto = function(x) return x.min end, orden = function(x) return x.min end, descendente = true },
		{ "GP", 70, "RIGHT", texto = function(x) return U.Pinta(C.oroC, R.Numero(R.GPm.Saldo(x.nombre))) end, orden = function(x) return R.GPm.Saldo(x.nombre) end, descendente = true },
		{ "Asist.", 50, "RIGHT", texto = function(x) local v = R.GPm.Asistencia(x.nombre, 30) return v and (v .. "%") or "—" end },
	}, 22)
	P.lista:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, -12) P.lista:SetPoint("BOTTOM", 0, 20)
	P.lista:SetPoint("RIGHT", p, "CENTER", 40, 0)
	P.jefes = U.Lista(p, {
		{ "Jefes de esta banda / bandas anteriores", nil, texto = function(x) return x.texto end },
		{ "", 70, "RIGHT", texto = function(x) return x.der or "" end },
	}, 22)
	P.jefes:SetPoint("TOPLEFT", P.lista, "TOPRIGHT", 12, 0) P.jefes:SetPoint("BOTTOMRIGHT", -20, 20)
	P.jefes.alClic = function(x) if x.pagar and M.SoyOficial() then B.PagarJefe(x.pagar) end end
end

function P.refrescar()
	if not P.s then return end
	local s, ses, of = P.s, B.Sesion(), M.SoyOficial()
	local reg = R.G.reglas
	if ses then
		s.t:SetText(ses.nombre .. U.Pinta(C.tenue, "  ·  en curso desde " .. date("%H:%M", ses.inicio)))
		s.d:SetText(("%d jefes · %d en la banda · +%d GP por jefe, +%d al terminar%s"):format(#ses.jefes, #B.NombresBanda(),
			reg.jefe, reg.completa, ses.puntual and "" or (", +" .. reg.puntual .. " de puntualidad")))
	else
		s.t:SetText(of and "Sin banda en marcha" or "Las bandas las lleva un oficial")
		s.d:SetText(("Cada jefe da %d GP, la puntualidad %d y terminar la banda %d. Las subastas gastan GP."):format(reg.jefe, reg.puntual, reg.completa))
	end
	U.Mostrar(s.nombre, of and not ses) U.Mostrar(s.empezar, of and not ses)
	for _, w in ipairs({ s.puntual, s.auto, s.terminar, s.sinPagar }) do U.Mostrar(w, of and ses) end
	if ses then s.auto:Poner(ses.auto) U.Activar(s.puntual, not ses.puntual) end
	U.Mostrar(P.a, of)
	P.a.info:SetText(("Mínimo %d · %d s · %s"):format(reg.pujaMinima, reg.pujaDuracion, reg.subastaCiega and "secreta" or "a la vista"))
	if of then
		P.lista:ClearAllPoints()
		P.lista:SetPoint("TOPLEFT", P.a, "BOTTOMLEFT", 0, -12)
	else
		P.lista:ClearAllPoints()
		P.lista:SetPoint("TOPLEFT", P.s, "BOTTOMLEFT", 0, -12)
	end
	P.lista:SetPoint("BOTTOM", 0, 20) P.lista:SetPoint("RIGHT", P.lista:GetParent(), "CENTER", 40, 0)

	local t = {}
	for _, x in ipairs(M.EnBanda(true)) do
		t[#t + 1] = { nombre = x.nombre, min = ses and ses.presentes[x.nombre] or 0 }
	end
	P.lista:Datos(t, "No estás en banda.")
	local j = {}
	if ses then
		for _, x in ipairs(ses.jefes) do
			j[#j + 1] = { texto = x.nombre .. U.Pinta(C.tenue, "  " .. date("%H:%M", x.t)),
				der = x.pagado and U.Pinta(C.ok, "pagado") or U.Pinta(C.oro, "pagar"), pagar = not x.pagado and x.nombre or nil }
		end
	end
	for _, x in ipairs(R.G.sesiones) do
		j[#j + 1] = { texto = U.Pinta(C.tenue, R.Fecha(x.inicio) .. " · ") .. x.nombre, der = U.Pinta(C.tenue, #x.jefes .. " jefes") }
	end
	P.jefes:Datos(j, "Aquí saldrán los jefes derrotados.")
end
R.On("RH_SUBASTA", function() if P.s and P.s:IsVisible() then P.refrescar() end end)

R.Pagina({ clave = "banda", titulo = "Banda", icono = "Interface\\Icons\\Achievement_Boss_LichKing", orden = 4,
	cambios = { "banda", "gp", "miembros" }, crear = P.crear, refrescar = P.refrescar,
	insignia = function() return B.Sesion() and #B.Sesion().jefes or 0 end })
R.On("RAID_ROSTER_UPDATE", function() R.Cambio("banda") end)
