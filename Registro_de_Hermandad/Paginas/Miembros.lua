-- Registro de Hermandad — Miembros (con filtro de inactivos y acciones de oficial)
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local P = { filtro = "todos", busca = "" }

local function darGP(nombre, signo)
	U.Dialogo({ titulo = (signo > 0 and "Dar GP a " or "Quitar GP a ") .. nombre,
		campos = { { "v", "Cantidad", "10" }, { "r", "Motivo", "", "Por qué (lo verá en su historial)" } },
		aceptar = signo > 0 and "Dar GP" or "Quitar GP", estilo = signo > 0 and "primario" or "peligro",
		alAceptar = function(v)
			local n = tonumber(v.v)
			if not n or n <= 0 then return true end
			R.GPm.Dar({ nombre }, n * signo, signo > 0 and "premio" or "multa", v.r)
		end })
end

local function menu(ancla, m)
	local n = m.nombre
	local it = { { titulo = true, texto = n } }
	it[#it + 1] = { texto = "Susurrar", fn = function() ChatFrame_OpenChat("/w " .. n .. " ") end }
	it[#it + 1] = { texto = "Invitar al grupo", fn = function() InviteUnit(n) end }
	it[#it + 1] = { texto = "Ver su GP", fn = function() R.Ventana.Ir("gp") R.PaginaGP.VerJugador(n) end }
	if M.SoyOficial() then
		it[#it + 1] = { texto = "Dar GP", color = C.ok, fn = function() darGP(n, 1) end }
		it[#it + 1] = { texto = "Quitar GP", color = C.peligro, fn = function() darGP(n, -1) end }
	end
	if M.Puede("nota") then
		it[#it + 1] = { texto = "Nota pública", fn = function()
			U.Dialogo({ titulo = "Nota pública de " .. n, campos = { { "t", "Nota", m.nota, nil, max = 31 } },
				alAceptar = function(v) M.PonerNota(n, v.t, false) end })
		end }
	end
	if M.Puede("notaOficial") then
		it[#it + 1] = { texto = "Nota de oficial", fn = function()
			U.Dialogo({ titulo = "Nota de oficial de " .. n, campos = { { "t", "Nota", m.notaO, nil, max = 31 } },
				alAceptar = function(v) M.PonerNota(n, v.t, true) end })
		end }
	end
	if M.Puede("ascender") then it[#it + 1] = { texto = "Ascender", fn = function() GuildPromote(n) end } end
	if M.Puede("degradar") then it[#it + 1] = { texto = "Degradar", fn = function() GuildDemote(n) end } end
	if M.Puede("expulsar") then
		it[#it + 1] = { texto = "Expulsar", color = C.peligro, fn = function()
			U.Confirmar("Expulsar a " .. n, "Saldrá de la hermandad. Su GP queda guardado por si vuelve.", "Expulsar",
				function() GuildUninvite(n) end)
		end }
	end
	U.Menu(ancla, it, 180)
end

function P.crear(p)
	P.busca = U.Entrada(p, 220, 28, "Buscar nombre, rango, zona o nota...")
	P.busca:SetPoint("TOPLEFT", 20, -16)
	P.busca.alCambiar = function(t) P.texto = t:lower() P.refrescar() end
	P.sel = U.Selector(p, 170, {
		{ "todos", "Todos" }, { "online", "Conectados" }, { "oficiales", "Oficiales" },
		{ "inactivos", "Inactivos (+" .. R.C.inactivoDias .. " días)" }, { "singp", "Sin GP" }, { "sings", "Sin GS en la nota" } },
		function(v) P.filtro = v P.refrescar() end)
	P.sel:SetPoint("LEFT", P.busca, "RIGHT", 8, 0)
	P.sel:Poner("todos")
	P.cuenta = U.Texto(p, F.pequeno, C.tenue, "RIGHT")
	P.cuenta:SetPoint("TOPRIGHT", -20, -24)

	P.lista = U.Lista(p, {
		{ "Nombre", 150, texto = function(m) return M.Color(m.nombre) .. (m.online and "" or "") end, orden = function(m) return m.nombre end,
			icono = function(m) return m.online and "Interface\\FriendsFrame\\StatusIcon-Online" or "Interface\\FriendsFrame\\StatusIcon-Offline" end },
		{ "Nv", 34, "CENTER", texto = function(m) return m.nivel end, orden = function(m) return m.nivel end, descendente = true },
		{ "Rango", 110, texto = function(m) return m.rango end, orden = function(m) return m.rangoIdx end },
		{ "GP", 70, "RIGHT", texto = function(m) return U.Pinta(C.oroC, R.Numero(R.GPm.Saldo(m.nombre))) end,
			orden = function(m) return R.GPm.Saldo(m.nombre) end, descendente = true },
		{ "Asist.", 50, "RIGHT", texto = function(m) local a = R.GPm.Asistencia(m.nombre, 30) return a and (a .. "%") or "—" end,
			orden = function(m) return R.GPm.Asistencia(m.nombre, 30) or -1 end, descendente = true },
		{ "GS", 50, "RIGHT", texto = function(m) local g = R.GearScore.De(m.nombre) return g and tostring(g) or U.Pinta(C.apagado, "—") end,
			orden = function(m) return R.GearScore.De(m.nombre) or 0 end, descendente = true },
		{ "Dónde / última vez", 150, texto = function(m) return m.online and m.zona or U.Pinta(C.tenue, R.Hace(time() - m.fuera)) end,
			orden = function(m) return m.online and -1 or m.fuera end },
		{ "Nota", nil, texto = function(m) return U.Pinta(C.tenue, m.nota) end, orden = function(m) return m.nota end },
	}, 24)
	P.lista:SetPoint("TOPLEFT", 20, -54) P.lista:SetPoint("BOTTOMRIGHT", -20, 20)
	P.lista.ordenCol, P.lista.ordenInv = 3, false
	P.lista.alClic = function(m, boton, fila) menu(fila, m) end
	P.lista.alEntrar = function(fila, m)
		GameTooltip:SetOwner(fila, "ANCHOR_RIGHT")
		GameTooltip:AddLine(M.Color(m.nombre))
		GameTooltip:AddLine(("Nivel %d %s · %s"):format(m.nivel, m.claseL or "", m.rango), 1, 1, 1)
		GameTooltip:AddDoubleLine("GP", R.GP(R.GPm.Saldo(m.nombre)), 0.7, 0.7, 0.7, 0.95, 0.83, 0.53)
		if m.nota ~= "" then GameTooltip:AddLine("Nota: " .. m.nota, 0.8, 0.8, 0.8) end
		if m.notaO ~= "" then GameTooltip:AddLine("Oficial: " .. m.notaO, 0.6, 0.9, 0.6) end
		GameTooltip:AddLine("Clic: acciones", 0.55, 0.58, 0.64)
		GameTooltip:Show()
	end

	P.expulsar = U.Boton(p, "Expulsar inactivos", "peligro", 150, 24, function()
		local l = {}
		for _, m in ipairs(P.lista.datos) do l[#l + 1] = m.nombre end
		U.Confirmar("Expulsar " .. #l .. " inactivos", "Saldrán de la hermandad todos los de la lista (" .. R.C.inactivoDias ..
			"+ días sin conectar). Su GP queda guardado.", "Expulsar a " .. #l, function()
			for i, n in ipairs(l) do R.Despues(i * 0.3, function() GuildUninvite(n) end) end
		end)
	end)
	P.expulsar:SetPoint("RIGHT", P.cuenta, "LEFT", -12, 0)
end

function P.refrescar()
	if not P.lista then return end
	local t, q = {}, P.texto or ""
	local dias = R.C.inactivoDias or 30
	for _, m in ipairs(M.lista) do
		local ok = true
		if P.filtro == "online" then ok = m.online
		elseif P.filtro == "oficiales" then ok = M.EsOficial(m.nombre)
		elseif P.filtro == "inactivos" then ok = not m.online and m.fuera >= dias * 86400
		elseif P.filtro == "singp" then ok = R.GPm.Saldo(m.nombre) == 0
		elseif P.filtro == "sings" then ok = not R.GearScore.DeNota(m.nota) end
		if ok and q ~= "" then
			ok = (m.nombre .. " " .. (m.rango or "") .. " " .. m.zona .. " " .. m.nota .. " " .. (m.claseL or "")):lower():find(q, 1, true) ~= nil
		end
		if ok then t[#t + 1] = m end
	end
	P.lista:Datos(t, M.completa and "Nadie coincide." or "Cargando la lista de la hermandad...")
	local on, total = M.Online()
	P.cuenta:SetText(("%d mostrados · %d de %d conectados"):format(#t, on, total))
	U.Mostrar(P.expulsar, P.filtro == "inactivos" and #t > 0 and M.Puede("expulsar"))
end

R.Pagina({ clave = "miembros", titulo = "Miembros", icono = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", orden = 2,
	cambios = { "miembros", "gp" }, crear = P.crear, refrescar = P.refrescar })
