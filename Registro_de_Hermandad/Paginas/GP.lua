-- Registro de Hermandad — GP: clasificación, libro de movimientos y herramientas de oficial
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local P = {}
R.PaginaGP = P

function P.VerJugador(n)
	P.jugador = n
	if P.lista then P.refrescar() end
end

local function destinatarios(texto)
	texto = R.Limpio(texto):lower()
	if texto == "banda" then return R.Banda.NombresBanda() end
	if texto == "conectados" then
		local t = {}
		for _, m in ipairs(M.lista) do if m.online then t[#t + 1] = m.nombre end end
		return t
	end
	local t = {}
	for n in texto:gmatch("[^,%s]+") do t[#t + 1] = n:sub(1, 1):upper() .. n:sub(2) end
	return t
end

function P.crear(p)
	local of = CreateFrame("Frame", nil, p)
	of:SetPoint("TOPLEFT", 20, -14) of:SetPoint("TOPRIGHT", -20, -14) of:SetHeight(30)
	P.of = of
	local dar = U.Boton(of, "Dar / quitar GP", "primario", 140, 28, function()
		U.Dialogo({ titulo = "Mover GP", texto = "Para: nombres separados por comas, o «banda», o «conectados». Cantidad negativa para quitar.",
			campos = { { "n", "Para", P.jugador or "banda" }, { "v", "Cantidad", "10" }, { "r", "Motivo", "", "Se verá en el historial" } },
			aceptar = "Aplicar", alAceptar = function(v)
				local l, n = destinatarios(v.n), tonumber(v.v)
				if #l == 0 or not n or n == 0 then return true end
				R.GPm.Dar(l, n, n > 0 and "premio" or "multa", v.r)
				R.Print(("%s a %d %s."):format(R.GP(n, true), #l, #l == 1 and "miembro" or "miembros"))
			end })
	end)
	dar:SetPoint("LEFT")
	local dec = U.Boton(of, "Decaimiento semanal", "normal", 160, 28, function()
		local pct = R.G.reglas.decaimiento
		U.Confirmar("Decaimiento del " .. pct .. "%", "Todos los saldos positivos bajan un " .. pct ..
			"%. Solo se puede una vez por semana.", "Aplicar", function() R.GPm.Decaer(pct) end, "primario")
	end)
	dec:SetPoint("LEFT", dar, "RIGHT", 8, 0)
	P.dec = dec
	P.anular = U.Boton(of, "Anular movimiento", "peligro", 150, 28, function()
		local x = P.libro.elegido
		if not x then return end
		U.Confirmar("Anular movimiento", "Se deshace «" .. (x.r ~= "" and x.r or x.k) .. "» para todos.", "Anular", function() R.GPm.Anular(x.id) end)
	end)
	P.anular:SetPoint("LEFT", dec, "RIGHT", 8, 0)

	P.lista = U.Lista(p, {
		{ "#", 30, "CENTER", texto = function(x) return U.Pinta(C.tenue, x.puesto) end, orden = function(x) return x.puesto end },
		{ "Miembro", nil, texto = function(x) return M.Color(x.nombre) end, orden = function(x) return x.nombre end },
		{ "GP", 70, "RIGHT", texto = function(x) return U.Pinta(C.oroC, R.Numero(x.gp)) end, orden = function(x) return x.gp end, descendente = true },
		{ "Asist.", 48, "RIGHT", texto = function(x) local a = R.GPm.Asistencia(x.nombre, 30) return a and (a .. "%") or "—" end,
			orden = function(x) return R.GPm.Asistencia(x.nombre, 30) or -1 end, descendente = true },
	}, 24)
	P.lista:SetPoint("TOPLEFT", 20, -54) P.lista:SetPoint("BOTTOMLEFT", 20, 20)
	P.lista:SetWidth(300)
	P.lista.seleccionable = true
	P.lista.alClic = function(x) P.jugador = (P.jugador ~= x.nombre) and x.nombre or nil P.refrescar() end

	P.titulo = U.Texto(p, F.seccion)
	P.titulo:SetPoint("BOTTOMLEFT", P.lista, "TOPRIGHT", 14, 8)
	P.libro = U.Lista(p, {
		{ "Fecha", 86, texto = function(x) return U.Pinta(C.tenue, R.FechaCorta(x.t)) end, orden = function(x) return x.t end, descendente = true },
		{ "Motivo", nil, icono = function(x) return (R.GPm.TIPOS[x.k] or R.GPm.TIPOS.premio).icono end,
			texto = function(x)
				local tipo = (R.GPm.TIPOS[x.k] or {}).nombre or x.k
				local r = (x.r and x.r ~= "" and x.k ~= "anula") and x.r or tipo
				if x.o then local _, link = GetItemInfo(x.o) r = link or r end
				local para = x.n and (#x.n == 1 and M.Color(x.n[1]) or (#x.n .. " miembros")) or "todos"
				local txt = r .. U.Pinta(C.tenue, "  → " .. para)
				if R.GPm.Anulado(x.id) then txt = U.Pinta(C.apagado, "(anulado) ") .. txt end
				return txt
			end },
		{ "GP", 70, "RIGHT", texto = function(x)
			if x.k == "decay" then return U.Pinta(C.tenue, "-" .. x.v .. "%") end
			if x.k == "anula" then return U.Pinta(C.tenue, "—") end
			return U.Pinta((x.v or 0) >= 0 and C.ok or C.peligro, R.GP(x.v, true))
		end, orden = function(x) return x.v or 0 end },
		{ "Por", 90, texto = function(x) return U.Pinta(C.tenue, x.a or "?") end, orden = function(x) return x.a or "" end },
	}, 24)
	P.libro:SetPoint("TOPLEFT", P.lista, "TOPRIGHT", 14, 0) P.libro:SetPoint("BOTTOMRIGHT", -20, 20)
	P.libro.seleccionable = true
	P.libro.alClic = function() P.anular:Enable() end
	P.libro.alEntrar = function(f, x)
		GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
		GameTooltip:AddLine((R.GPm.TIPOS[x.k] or {}).nombre or x.k, 0.88, 0.7, 0.32)
		if x.n then GameTooltip:AddLine(table.concat(x.n, ", "), 1, 1, 1, true) end
		GameTooltip:AddLine(R.Fecha(x.t, true) .. " · firmado por " .. (x.a or "?"), 0.55, 0.58, 0.64)
		GameTooltip:Show()
	end
end

function P.refrescar()
	if not P.lista then return end
	U.Mostrar(P.of, M.SoyOficial())
	U.Activar(P.dec, not R.GPm.DecaimientoHecho() and (R.G.reglas.decaimiento or 0) > 0)
	P.anular:Disable()
	local rk = R.GPm.Ranking()
	for i, x in ipairs(rk) do x.puesto = i end
	P.lista:Datos(rk, "Aún no hay GP repartido.")
	P.lista.elegido = nil
	for _, x in ipairs(rk) do if x.nombre == P.jugador then P.lista.elegido = x end end
	P.lista:Pintar()
	P.libro.elegido = nil
	P.libro:Datos(R.GPm.Movimientos(P.jugador, nil, 2000), "Sin movimientos.")
	P.titulo:SetText(P.jugador and ("Historial de " .. M.Color(P.jugador) .. "  " .. U.Pinta(C.oroC, R.GP(R.GPm.Saldo(P.jugador))))
		or "Libro de la hermandad")
end

R.Pagina({ clave = "gp", titulo = "Guild Points", icono = "Interface\\Icons\\INV_Misc_Coin_02", orden = 3,
	cambios = { "gp", "miembros" }, crear = P.crear, refrescar = P.refrescar })
