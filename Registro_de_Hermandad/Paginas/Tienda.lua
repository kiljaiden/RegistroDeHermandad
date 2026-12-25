-- Registro de Hermandad — Tienda: canjear GP por objetos, servicios y privilegios
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local T = R.Tienda
local P = {}

local function editar(o)
	o = o or {}
	U.Dialogo({ titulo = o.id and "Editar artículo" or "Nuevo artículo",
		texto = "Categoría: Objetos, Servicios, Privilegios, Oro u Otros. Existencias -1 = sin límite. En «Objeto» puedes poner un enlace (Mayús+clic).",
		campos = { { "nombre", "Nombre", o.nombre, "Frasco de Escarcha x5, Prioridad de botín..." }, { "coste", "Coste en GP", o.coste or 50 },
			{ "cat", "Categoría", o.cat or "Objetos" }, { "stock", "Existencias", o.stock or -1 }, { "item", "Objeto (opcional)", o.item and select(2, GetItemInfo(o.item)) or "" },
			{ "desc", "Descripción", o.desc } },
		aceptar = "Guardar", alAceptar = function(v)
			if R.Limpio(v.nombre) == "" then return true end
			T.Guardar({ id = o.id, nombre = v.nombre, coste = v.coste, cat = R.Limpio(v.cat), stock = v.stock, desc = v.desc,
				item = tonumber(v.item:match("item:(%d+)") or v.item) })
		end })
end

function P.crear(p)
	P.nuevo = U.Boton(p, "Nuevo artículo", "primario", 130, 28, function() editar() end)
	P.nuevo:SetPoint("TOPLEFT", 20, -14)
	P.libre = U.Texto(p, F.textoM, C.oroC, "RIGHT")
	P.libre:SetPoint("TOPRIGHT", -20, -22)
	P.lista = U.Lista(p, {
		{ "Artículo", nil, icono = function(o) return o.item and select(10, GetItemInfo(o.item)) or "Interface\\Icons\\INV_Misc_Bag_10_Blue" end,
			texto = function(o) return o.nombre .. "\n" .. U.Pinta(C.tenue, o.cat .. (o.desc ~= "" and (" · " .. o.desc) or "")) end, orden = function(o) return o.nombre end },
		{ "Quedan", 60, "RIGHT", texto = function(o) return (o.stock or -1) < 0 and U.Pinta(C.tenue, "∞") or (o.stock == 0 and U.Pinta(C.peligro, "agotado") or o.stock) end },
		{ "Coste", 80, "RIGHT", texto = function(o) return U.Pinta(C.oroC, R.GP(o.coste)) end, orden = function(o) return o.coste end },
	}, 40)
	P.lista:SetPoint("TOPLEFT", 20, -52) P.lista:SetPoint("BOTTOMLEFT", 20, 20)
	P.lista:SetPoint("RIGHT", p, "CENTER", 60, 0)
	P.lista.alEntrar = function(f, o)
		GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
		if o.item then GameTooltip:SetHyperlink("item:" .. o.item) else GameTooltip:AddLine(o.nombre, 1, 0.85, 0.45) end
		GameTooltip:AddLine("Clic: canjear" .. (M.SoyOficial() and " · Clic derecho: editar" or ""), 0.55, 0.58, 0.64)
		GameTooltip:Show()
	end
	P.lista.alClic = function(o, boton, fila)
		if boton == "RightButton" and M.SoyOficial() then
			U.Menu(fila, { { texto = "Editar", fn = function() editar(o) end },
				{ texto = "Borrar", color = C.peligro, fn = function() T.Borrar(o.id) end } })
			return
		end
		U.Dialogo({ titulo = "Canjear " .. o.nombre, texto = ("Cuesta %s. Un oficial lo aprueba y entonces se descuenta."):format(R.GP(o.coste)),
			campos = { { "nota", "Nota para el oficial", "", "Opcional" } }, aceptar = "Pedir", alAceptar = function(v) T.Canjear(o.id, v.nota) end })
	end
	P.pedidos = U.Lista(p, {
		{ "Pedidos", nil, texto = function(x) return M.Color(x.n) .. " · " .. x.nombre .. (x.nota ~= "" and U.Pinta(C.tenue, " «" .. x.nota .. "»") or "") end },
		{ "Estado", 90, "RIGHT", texto = function(x)
			local col = { pendiente = C.oro, entregado = C.ok, rechazado = C.peligro, cancelado = C.apagado }
			return U.Pinta(col[x.estado] or C.tenue, x.estado) end },
	}, 26)
	P.pedidos:SetPoint("TOPLEFT", P.lista, "TOPRIGHT", 12, 0) P.pedidos:SetPoint("BOTTOMRIGHT", -20, 20)
	P.pedidos.alClic = function(x, _, fila)
		local it = {}
		if x.estado == "pendiente" and M.SoyOficial() then
			it[#it + 1] = { texto = "Aprobar y cobrar " .. R.GP(x.coste), color = C.ok, fn = function() T.Resolver(x.id, true) end }
			it[#it + 1] = { texto = "Rechazar", color = C.peligro, fn = function() T.Resolver(x.id, false) end }
		end
		if x.estado == "pendiente" and x.n == R.Yo() then it[#it + 1] = { texto = "Cancelar mi pedido", fn = function() T.Cancelar(x.id) end } end
		if #it > 0 then U.Menu(fila, it, 200) end
	end
end

function P.refrescar()
	if not P.lista then return end
	U.Mostrar(P.nuevo, M.SoyOficial())
	local yo = R.Yo()
	P.libre:SetText(("Puedes gastar %s"):format(R.GP(R.GPm.Saldo(yo) - T.Reservado(yo))))
	P.lista:Datos(T.Objetos(), M.SoyOficial() and "La tienda está vacía: añade el primer artículo." or "La tienda está vacía.")
	local ped = {}
	for _, x in ipairs(T.Pedidos(false)) do
		if M.SoyOficial() or x.n == yo then ped[#ped + 1] = x end
	end
	P.pedidos:Datos(ped, "Sin pedidos.")
end

R.Pagina({ clave = "tienda", titulo = "Tienda", icono = "Interface\\Icons\\INV_Misc_Bag_10_Blue", orden = 6,
	cambios = { "tienda", "gp" }, crear = P.crear, refrescar = P.refrescar,
	insignia = function() return M.SoyOficial() and #R.Tienda.Pedidos(true) or 0 end, separar = true })
