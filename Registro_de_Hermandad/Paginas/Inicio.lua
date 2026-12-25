-- Registro de Hermandad — Inicio: resumen de la hermandad y de tu GP
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros

local P = {}

local function stat(parent, titulo, icono)
	local c = U.Tarjeta(parent, titulo, icono)
	c:SetHeight(86)
	c.v = U.Texto(c, F.grande)
	c.v:SetPoint("TOPLEFT", 14, -32)
	c.d = U.Texto(c, F.pequeno, C.tenue)
	c.d:SetPoint("TOPLEFT", c.v, "BOTTOMLEFT", 0, -4)
	c.d:SetPoint("RIGHT", -12, 0)
	return c
end

local function filaTexto(parent, y, alto)
	local f = CreateFrame("Button", nil, parent)
	f:SetHeight(alto or 26)
	f:SetPoint("TOPLEFT", 10, y) f:SetPoint("TOPRIGHT", -10, y)
	f.hl = U.Tex(f, "BACKGROUND", C.hover) f.hl:SetAllPoints() f.hl:Hide()
	f.ic = U.Icono(f, (alto or 26) - 6, nil, false)
	f.ic:SetPoint("LEFT", 4, 0)
	f.a = U.Texto(f, F.texto)
	f.a:SetPoint("LEFT", f.ic, "RIGHT", 8, 0)
	f.b = U.Texto(f, F.textoM, nil, "RIGHT")
	f.b:SetPoint("RIGHT", -6, 0)
	f.a:SetPoint("RIGHT", f.b, "LEFT", -8, 0)
	f:SetScript("OnEnter", function(self) self.hl:Show() end)
	f:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
	return f
end

function P.crear(p)
	-- tarjetas de arriba
	local x, w, gap = 20, 0, 12
	P.stats = {}
	local defs = {
		{ "Tus GP", "Interface\\Icons\\INV_Misc_Coin_02" },
		{ "Asistencia (30 días)", "Interface\\Icons\\INV_Misc_PocketWatch_01" },
		{ "Hermandad", "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend" },
		{ "GP en circulación", "Interface\\Icons\\INV_Misc_Coin_17" },
	}
	for i, d in ipairs(defs) do
		local c = stat(p, d[1], d[2])
		P.stats[i] = c
	end
	p:SetScript("OnSizeChanged", function() P.colocar(p) end)

	-- avisos para oficiales
	P.alerta = U.Panel(p, U.hex("2a2214"), C.oroO)
	P.alerta:SetHeight(30)
	P.alerta.t = U.Texto(P.alerta, F.textoM, C.oroC)
	P.alerta.t:SetPoint("LEFT", 12, 0)
	P.alerta.t:SetPoint("RIGHT", -12, 0)

	-- mensaje del día
	P.motd = U.Tarjeta(p, "Mensaje del día", "Interface\\Icons\\INV_Letter_15")
	P.motd.t = U.Texto(P.motd, F.texto)
	P.motd.t:SetPoint("TOPLEFT", 14, -34)
	P.motd.t:SetPoint("RIGHT", -14, 0)
	P.motd.editar = U.Boton(P.motd, "Editar", "fantasma", 60, 20, function()
		U.Dialogo({ titulo = "Mensaje del día", campos = { { "m", "Mensaje", GetGuildRosterMOTD(), "Lo que verá toda la hermandad al entrar", max = 128 } },
			aceptar = "Publicar", alAceptar = function(v) GuildSetMOTD(R.Limpio(v.m)) R.Despues(1, function() R.Cambio("miembros") end) end })
	end)
	P.motd.editar:SetPoint("TOPRIGHT", -8, -8)

	-- próximos eventos
	P.ev = U.Tarjeta(p, "Próximos eventos", "Interface\\Icons\\INV_Misc_Note_02")
	P.ev.filas = {}
	for i = 1, 4 do
		local f = filaTexto(P.ev, -32 - (i - 1) * 30, 28)
		f.voy = U.Boton(f, "Voy", "exito", 46, 20)
		f.voy:SetPoint("RIGHT", -4, 0)
		f.b:ClearAllPoints()
		f.b:SetPoint("RIGHT", f.voy, "LEFT", -8, 0)
		f:SetScript("OnClick", function(self) if self.ev then R.Ventana.Ir("eventos") if R.PaginaEventos then R.PaginaEventos.Ver(self.ev.id) end end end)
		P.ev.filas[i] = f
	end
	P.ev.vacio = U.Texto(P.ev, F.pequeno, C.apagado)
	P.ev.vacio:SetPoint("TOPLEFT", 16, -40)

	-- últimos movimientos
	P.mov = U.Tarjeta(p, "Últimos movimientos de GP", "Interface\\Icons\\INV_Misc_Book_11")
	P.mov.filas = {}
	for i = 1, 7 do
		local f = filaTexto(P.mov, -32 - (i - 1) * 26, 24)
		f:SetScript("OnEnter", function(self)
			self.hl:Show()
			local x = self.x
			if not x then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine((R.GPm.TIPOS[x.k] or {}).nombre or x.k, 0.88, 0.7, 0.32)
			if x.r and x.r ~= "" then GameTooltip:AddLine(x.r, 1, 1, 1, true) end
			if x.n then GameTooltip:AddLine(table.concat(x.n, ", "), 0.7, 0.7, 0.7, true) end
			GameTooltip:AddLine(("%s · por %s"):format(R.FechaCorta(x.t), x.a or "?"), 0.55, 0.58, 0.64)
			GameTooltip:Show()
		end)
		P.mov.filas[i] = f
	end

	-- ranking
	P.top = U.Tarjeta(p, "Los que más GP tienen", "Interface\\Icons\\Achievement_GuildPerk_MrPopularity")
	P.top.filas = {}
	for i = 1, 5 do
		local f = filaTexto(P.top, -32 - (i - 1) * 26, 24)
		f.puesto = U.Texto(f.ic, F.textoM, C.oro, "CENTER")
		f.puesto:SetAllPoints()
		P.top.filas[i] = f
	end
	P.colocar(p)
end

function P.colocar(p)
	local W = p:GetWidth()
	if W <= 0 then return end
	local gap, m = 12, 20
	local w = (W - m * 2 - gap * 3) / 4
	for i, c in ipairs(P.stats) do
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", m + (i - 1) * (w + gap), -18)
		c:SetWidth(w)
	end
	local y = -18 - 86 - gap
	P.alerta:ClearAllPoints()
	if P.alerta:IsShown() then
		P.alerta:SetPoint("TOPLEFT", m, y) P.alerta:SetPoint("TOPRIGHT", -m, y)
		y = y - 30 - gap
	end
	local mitad = (W - m * 2 - gap) / 2
	P.motd:ClearAllPoints()
	P.motd:SetPoint("TOPLEFT", m, y) P.motd:SetWidth(mitad) P.motd:SetHeight(92)
	P.ev:ClearAllPoints()
	P.ev:SetPoint("TOPLEFT", P.motd, "BOTTOMLEFT", 0, -gap) P.ev:SetWidth(mitad)
	P.ev:SetPoint("BOTTOM", p, "BOTTOM", 0, m)
	P.mov:ClearAllPoints()
	P.mov:SetPoint("TOPLEFT", m + mitad + gap, y) P.mov:SetWidth(mitad) P.mov:SetHeight(222)
	P.top:ClearAllPoints()
	P.top:SetPoint("TOPLEFT", P.mov, "BOTTOMLEFT", 0, -gap) P.top:SetWidth(mitad)
	P.top:SetPoint("BOTTOM", p, "BOTTOM", 0, m)
end

function P.refrescar(p)
	local yo = R.Yo()
	local GP = R.GPm
	-- tarjetas
	local s = P.stats
	s[1].v:SetText(U.Pinta(C.oroC, R.Numero(GP.Saldo(yo))))
	local puesto = GP.Puesto(yo)
	s[1].d:SetText(puesto and ("Puesto #%d · ganaste %s"):format(puesto, R.GP(GP.Ganado(yo))) or "Aún no tienes movimientos")
	local a, si, tot = GP.Asistencia(yo, 30)
	s[2].v:SetText(a and (a .. "%") or "—")
	s[2].v:SetTextColor(unpack(a and (a >= 75 and C.ok or a >= 40 and C.naranja or C.peligro) or C.tenue))
	s[2].d:SetText(tot > 0 and ("%d de %d bandas"):format(si, tot) or "Sin bandas este mes")
	local on, total = M.Online()
	s[3].v:SetText(on .. U.Pinta(C.tenue, " / " .. total))
	s[3].d:SetText("conectados ahora")
	s[4].v:SetText(R.Numero(GP.Total()))
	local dec = R.G.reglas.decaimiento or 0
	s[4].d:SetText(dec > 0 and ("decae un %d%% cada semana"):format(dec) or "sin decaimiento")

	-- avisos de oficial
	local avisos = {}
	if M.SoyOficial() then
		local ped = #R.Tienda.Pedidos(true)
		if ped > 0 then avisos[#avisos + 1] = ped .. (ped == 1 and " pedido" or " pedidos") .. " de la tienda por revisar" end
		if dec > 0 and not GP.DecaimientoHecho() and tonumber(date("%w")) == 2 then avisos[#avisos + 1] = "hoy toca el decaimiento semanal" end
		if R.Banda.Sesion() then avisos[#avisos + 1] = "banda en curso: " .. R.Banda.Sesion().nombre end
	end
	U.Mostrar(P.alerta, #avisos > 0)
	P.alerta.t:SetText(table.concat(avisos, "   ·   "))
	P.colocar(p)

	-- motd
	local motd = GetGuildRosterMOTD()
	P.motd.t:SetText(motd and motd ~= "" and motd or U.Pinta(C.apagado, "Sin mensaje del día."))
	U.Mostrar(P.motd.editar, CanEditMOTD())

	-- eventos
	local lista = R.Eventos.Lista()
	for i, f in ipairs(P.ev.filas) do
		local ev = lista[i]
		f.ev = ev
		if ev then
			local tipo = R.Eventos.TIPOS[ev.tipo] or R.Eventos.TIPOS.otro
			f.ic:Poner(tipo.icono)
			local c = R.Eventos.Cuenta(ev.id)
			f.a:SetText(ev.titulo .. "\n" .. U.Pinta(C.tenue, R.Fecha(ev.t, true)))
			f.b:SetText(U.Pinta(C.ok, c.si + c.tarde .. " van"))
			local mio = R.Eventos.Mio(ev.id)
			if mio then
				f.voy:Texto((R.Eventos.ESTADOS[mio.e] or {}).nombre or "?")
				f.voy:Disable()
			else
				f.voy:Texto("Voy")
				f.voy:Enable()
				f.voy:SetScript("OnClick", function() R.Eventos.Apuntarme(ev.id, "si") end)
			end
			f:Show()
		else
			f:Hide()
		end
	end
	P.ev.vacio:SetText(#lista == 0 and "No hay eventos programados." or "")

	-- movimientos
	local movs = GP.Movimientos(nil, nil, 7)
	for i, f in ipairs(P.mov.filas) do
		local x = movs[i]
		f.x = x
		if x then
			local tipo = GP.TIPOS[x.k] or GP.TIPOS.premio
			f.ic:Poner(tipo.icono)
			local quien = x.n and (#x.n == 1 and M.Color(x.n[1]) or (#x.n .. " miembros")) or "toda la hermandad"
			f.a:SetText(quien .. U.Pinta(C.tenue, " · " .. (x.r ~= "" and x.r or tipo.nombre)))
			if x.k == "decay" then f.b:SetText(U.Pinta(C.tenue, "-" .. x.v .. "%"))
			elseif x.k == "anula" then f.b:SetText(U.Pinta(C.tenue, "anulado"))
			else f.b:SetText(U.Pinta((x.v or 0) >= 0 and C.ok or C.peligro, R.GP(x.v, true))) end
			if GP.Anulado(x.id) then f.a:SetText(U.Pinta(C.apagado, "(anulado) ") .. f.a:GetText()) end
			f:Show()
		else
			f:Hide()
		end
	end

	-- ranking
	local rk = GP.Ranking()
	for i, f in ipairs(P.top.filas) do
		local x = rk[i]
		if x then
			f.ic.t:SetTexture(nil)
			f.puesto:SetText("#" .. i)
			f.a:SetText(M.Color(x.nombre) .. (x.nombre == yo and U.Pinta(C.oro, "  (tú)") or ""))
			f.b:SetText(U.Pinta(C.oroC, R.GP(x.gp)))
			f:Show()
		else
			f:Hide()
		end
	end
end

R.Pagina({ clave = "inicio", titulo = "Inicio", icono = "Interface\\Icons\\INV_Misc_Map_01", orden = 1,
	cambios = { "gp", "miembros", "eventos", "tienda", "banda" }, crear = P.crear, refrescar = P.refrescar, separar = true })
