-- Registro de Hermandad — ventana principal, menú lateral, cabecera, subasta, avisos y botón del minimapa
local R = RegistroHermandad
local U = R.UI
local C, F = U.C, U.F
local M = R.Miembros
local V = {}
R.Ventana = V

R.Paginas = {}
-- R.Pagina{ clave, titulo, icono, orden, cambios = {...}, crear = fn(p), refrescar = fn(p), insignia = fn() -> n, oficial }
function R.Pagina(def)
	R.Paginas[#R.Paginas + 1] = def
	table.sort(R.Paginas, function(a, b) return (a.orden or 50) < (b.orden or 50) end)
end

local ANCHO, ALTO, LATERAL, CABECERA = 1000, 640, 196, 64

-------------------------------------------------------------------- construcción
local function crear()
	local f = CreateFrame("Frame", "RegistroHermandadVentana", UIParent)
	V.f = f
	f:SetWidth(ANCHO) f:SetHeight(ALTO)
	f:SetPoint("CENTER", 0, 20)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:Hide()
	tinsert(UISpecialFrames, "RegistroHermandadVentana")
	f.fondo = U.Tex(f, "BACKGROUND", C.fondo, 0.97)
	f.fondo:SetAllPoints()
	f.borde = U.Borde(f, C.borde)
	-- sombra suave
	f.sombra = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.sombra:SetTexture(0, 0, 0, 0.45)
	f.sombra:SetPoint("TOPLEFT", -6, 6) f.sombra:SetPoint("BOTTOMRIGHT", 6, -6)

	-------------------------------------------------- lateral
	local lat = U.Panel(f, C.panel, false)
	lat:SetPoint("TOPLEFT", 1, -1) lat:SetPoint("BOTTOMLEFT", 1, 1)
	lat:SetWidth(LATERAL)
	local linea = U.Tex(lat, "BORDER", C.borde)
	linea:SetPoint("TOPRIGHT") linea:SetPoint("BOTTOMRIGHT") linea:SetWidth(1)
	V.lat = lat

	-- el logo es el tabardo de la hermandad del momento y el nombre, el suyo
	local emblema = U.Emblema(lat, 40)
	emblema:SetPoint("TOPLEFT", 12, -14)
	V.emblema = emblema
	local marca = U.Texto(lat, F.marca)
	marca:SetPoint("TOPLEFT", emblema, "TOPRIGHT", 8, -3)
	marca:SetWidth(LATERAL - 72)
	marca:SetHeight(18)
	V.marca = marca
	local sub = U.Texto(lat, F.mini, C.tenue)
	sub:SetPoint("TOPLEFT", marca, "BOTTOMLEFT", 0, -3)
	sub:SetText("REGISTRO DE HERMANDAD")

	V.botones = {}
	local y = -72
	for _, pg in ipairs(R.Paginas) do
		local b = CreateFrame("Button", nil, lat)
		b:SetHeight(34)
		b:SetPoint("TOPLEFT", 8, y) b:SetPoint("TOPRIGHT", -8, y)
		b.fondo = U.Tex(b, "BACKGROUND", C.activo) b.fondo:SetAllPoints() b.fondo:Hide()
		b.hl = U.Tex(b, "BACKGROUND", C.hover) b.hl:SetAllPoints() b.hl:Hide()
		b.barra = U.Tex(b, "ARTWORK", C.oro)
		b.barra:SetPoint("TOPLEFT") b.barra:SetPoint("BOTTOMLEFT") b.barra:SetWidth(3) b.barra:Hide()
		b.ic = b:CreateTexture(nil, "ARTWORK")
		b.ic:SetWidth(20) b.ic:SetHeight(20)
		b.ic:SetPoint("LEFT", 12, 0)
		b.ic:SetTexture(pg.icono)
		b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.t = U.Texto(b, F.textoM)
		b.t:SetPoint("LEFT", b.ic, "RIGHT", 10, 0)
		b.t:SetText(pg.titulo)
		b.ins = U.Pastilla(b, C.oro)
		b.ins:SetPoint("RIGHT", -8, 0)
		b.ins.t:SetTextColor(0.1, 0.08, 0.03)
		b.ins:Hide()
		b.pg = pg
		b:SetScript("OnEnter", function(self) if V.actual ~= self.pg then self.hl:Show() end end)
		b:SetScript("OnLeave", function(self) self.hl:Hide() end)
		b:SetScript("OnClick", function(self) R.Sonido("clic") V.Ir(self.pg.clave) end)
		V.botones[pg.clave] = b
		y = y - 36
		if pg.separar then y = y - 10 end
	end

	local pie = U.Texto(lat, F.mini, C.apagado, "LEFT")
	pie:SetPoint("BOTTOMLEFT", 16, 30)
	pie:SetWidth(LATERAL - 28)
	pie:SetText("Hecho por Don Arequipa")
	local pie2 = U.Texto(lat, F.mini, C.oroO, "LEFT")
	pie2:SetPoint("TOPLEFT", pie, "BOTTOMLEFT", 0, -2)
	pie2:SetText("Comunidad Wargames · v" .. R.version)

	-------------------------------------------------- cabecera
	local cab = CreateFrame("Frame", nil, f)
	cab:SetPoint("TOPLEFT", LATERAL + 1, -1) cab:SetPoint("TOPRIGHT", -1, -1)
	cab:SetHeight(CABECERA)
	cab.fondo = U.Tex(cab, "BACKGROUND", C.panel, 0.6)
	cab.fondo:SetAllPoints()
	local lcab = U.Tex(cab, "BORDER", C.borde)
	lcab:SetPoint("BOTTOMLEFT") lcab:SetPoint("BOTTOMRIGHT") lcab:SetHeight(1)
	cab:EnableMouse(true)
	cab:RegisterForDrag("LeftButton")
	cab:SetScript("OnDragStart", function() f:StartMoving() end)
	cab:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	V.cab = cab

	V.titulo = U.Texto(cab, F.grande)
	V.titulo:SetPoint("TOPLEFT", 22, -13)
	V.sub = U.Texto(cab, F.pequeno, C.tenue)
	V.sub:SetPoint("TOPLEFT", V.titulo, "BOTTOMLEFT", 0, -4)

	local cerrar = U.BotonIcono(cab, 26, "Interface\\Buttons\\UI-StopButton", "Cerrar", function() f:Hide() end)
	cerrar.ic:SetTexCoord(0, 1, 0, 1)
	cerrar:SetPoint("RIGHT", -16, 0)
	local sync = U.BotonIcono(cab, 26, "Interface\\Icons\\Spell_Nature_TimeStop", "Sincronizar con la hermandad",
		function() R.Red.Sincronizar(IsShiftKeyDown()) R.Print("pidiendo datos a la hermandad" .. (IsShiftKeyDown() and " (todo)" or "") .. "...") end)
	U.Tip(sync, nil, "Pide a los conectados los movimientos de GP, eventos y tienda que te falten.", "Mayús+clic: pedirlo todo desde el principio.")
	sync:SetPoint("RIGHT", cerrar, "LEFT", -6, 0)
	V.sync = sync

	-- mi GP
	local gp = U.Panel(cab, C.elevado, C.oroO)
	gp:SetHeight(42) gp:SetWidth(180)
	gp:SetPoint("RIGHT", sync, "LEFT", -12, 0)
	gp.ic = U.Icono(gp, 28, "Interface\\Icons\\INV_Misc_Coin_02")
	gp.ic:SetPoint("LEFT", 8, 0)
	gp.ic.borde:Color(C.oroO)
	gp.v = U.Texto(gp, F.titulo, C.oroC)
	gp.v:SetPoint("TOPLEFT", gp.ic, "TOPRIGHT", 9, 1)
	gp.d = U.Texto(gp, F.mini, C.tenue)
	gp.d:SetPoint("BOTTOMLEFT", gp.ic, "BOTTOMRIGHT", 9, 0)
	gp:EnableMouse(true)
	U.Tip(gp, "Tus Guild Points", function()
		local yo = R.Yo()
		local a, s, t = R.GPm.Asistencia(yo, 30)
		return ("Ganados en total: %s\nGastados: %s\nAsistencia (30 días): %s"):format(R.GP(R.GPm.Ganado(yo)), R.GP(R.GPm.Gastado(yo)),
			a and (a .. "% (" .. s .. "/" .. t .. " bandas)") or "sin bandas")
	end, "Clic: ver tu historial de GP.")
	gp:SetScript("OnMouseUp", function() V.Ir("gp") if R.PaginaGP then R.PaginaGP.VerJugador(R.Yo()) end end)
	V.gp = gp

	-------------------------------------------------- contenido
	local cont = CreateFrame("Frame", nil, f)
	cont:SetPoint("TOPLEFT", cab, "BOTTOMLEFT", 0, 0)
	cont:SetPoint("BOTTOMRIGHT", -1, 1)
	V.cont = cont

	-- sin hermandad
	local sin = U.Texto(cont, F.titulo, C.tenue, "CENTER")
	sin:SetPoint("CENTER")
	sin:SetText("No estás en una hermandad.\n\n|cff9097a3Cuando entres en una, aquí tendrás su registro, su GP y todo lo demás.|r")
	V.sin = sin

	f:SetScript("OnShow", function()
		if IsInGuild() then GuildRoster() end
		V.Refrescar("todo")
	end)
	f:SetScale(R.C.escala or 1)
end

-------------------------------------------------------------------- navegación
function V.Ir(clave)
	if not V.f then crear() end
	local destino
	for _, pg in ipairs(R.Paginas) do if pg.clave == clave then destino = pg end end
	destino = destino or R.Paginas[1]
	for _, pg in ipairs(R.Paginas) do if pg.marco then pg.marco:Hide() end end
	V.actual = destino
	R.C.pagina = destino.clave
	if R.G then
		if not destino.marco then
			local p = CreateFrame("Frame", nil, V.cont)
			p:SetAllPoints()
			destino.marco = p
			destino.crear(p)
		end
		destino.marco:Show()
		if destino.refrescar then destino.refrescar(destino.marco) end
	end
	for k, b in pairs(V.botones) do
		local act = b.pg == destino
		U.Mostrar(b.fondo, act) U.Mostrar(b.barra, act)
		b.t:SetTextColor(act and C.oroC[1] or C.texto[1], act and C.oroC[2] or C.texto[2], act and C.oroC[3] or C.texto[3])
	end
	V.Cabecera()
end

function V.Abrir(clave)
	if not V.f then crear() end
	V.f:Show()
	V.Ir(clave or V.actual and V.actual.clave or R.C.pagina)
end
function V.Alternar(clave)
	if V.f and V.f:IsShown() and (not clave or (V.actual and V.actual.clave == clave)) then V.f:Hide() else V.Abrir(clave) end
end

function V.Cabecera()
	if not V.f then return end
	local enGuild = IsInGuild() and R.G
	U.Mostrar(V.sin, not enGuild)
	if not enGuild then
		V.titulo:SetText("Registro de Hermandad")
		V.sub:SetText("")
		V.marca:SetText("Sin hermandad")
		V.emblema:Actualizar()
		V.gp:Hide()
		return
	end
	local nombre, rango = GetGuildInfo("player")
	V.marca:SetText(nombre or "")
	V.emblema:Actualizar()
	local on, total = M.Online()
	V.titulo:SetText(nombre or "")
	V.sub:SetText(("%s · %d de %d conectados%s"):format(rango or "", on, total, M.SoyOficial() and " · |cffe0b252oficial|r" or ""))
	V.gp:Show()
	local yo = R.Yo()
	V.gp.v:SetText(R.GP(R.GPm.Saldo(yo)))
	local puesto = R.GPm.Puesto(yo)
	V.gp.d:SetText(puesto and ("PUESTO #" .. puesto .. " DE " .. #R.GPm.Ranking()) or "SIN MOVIMIENTOS")
	V.gp:SetWidth(math.max(170, 56 + math.max(V.gp.v:GetStringWidth(), V.gp.d:GetStringWidth())))
	for _, b in pairs(V.botones) do
		local n = b.pg.insignia and b.pg.insignia() or 0
		if n and n > 0 then b.ins:Poner(tostring(n)) else b.ins:Hide() end
		U.Mostrar(b, not b.pg.oficial or M.SoyOficial())
	end
	-- recolocar los botones visibles
	local y = -72
	for _, pg in ipairs(R.Paginas) do
		local b = V.botones[pg.clave]
		if b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 8, y) b:SetPoint("TOPRIGHT", -8, y)
			y = y - 36
			if pg.separar then y = y - 10 end
		end
	end
end

function V.Refrescar(que)
	if not V.f or not V.f:IsShown() then return end
	V.Cabecera()
	local pg = V.actual
	if not pg or not pg.marco or not R.G then
		if pg and R.G and not pg.marco then V.Ir(pg.clave) end
		return
	end
	if que == "todo" then if pg.refrescar then pg.refrescar(pg.marco) end return end
	for _, c in ipairs(pg.cambios or {}) do
		if c == que then if pg.refrescar then pg.refrescar(pg.marco) end return end
	end
end
R.On("RH_CAMBIO", function(_, que) V.Refrescar(que) end)
R.On("RH_HERMANDAD", function() V.Refrescar("todo") end)
R.On("GUILDTABARD_UPDATE", function() if V.emblema then V.emblema:Actualizar() end end)

-- avisos de GP recibido
R.On("RH_MI_GP", function(_, v, x)
	local tipo = x and R.GPm.TIPOS[x.k]
	local motivo = x and x.r and x.r ~= "" and (" · " .. x.r) or ""
	local color = v >= 0 and C.ok or C.peligro
	U.Aviso(U.Pinta(color, R.GP(v, true)) .. motivo, tipo and tipo.icono, v >= 0 and C.oro or C.peligro)
	if V.f and V.f:IsShown() then V.Cabecera() end
end)

-------------------------------------------------------------------- ventana de subasta
local S = {}
local function crearSubasta()
	local f = U.Panel(UIParent, C.panel, C.oroO)
	S.f = f
	f:SetWidth(360) f:SetHeight(222)
	f:SetPoint("TOP", 0, -150)
	f:SetFrameStrata("DIALOG")
	f:EnableMouse(true) f:SetMovable(true) f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local franja = U.Tex(f, "ARTWORK", C.oro)
	franja:SetPoint("TOPLEFT", 1, -1) franja:SetPoint("TOPRIGHT", -1, -1) franja:SetHeight(2)
	local et = U.Texto(f, F.etiqueta, C.oro)
	et:SetPoint("TOPLEFT", 14, -12)
	et:SetText("SUBASTA DE GP")
	S.modo = U.Texto(f, F.mini, C.tenue, "RIGHT")
	S.modo:SetPoint("TOPRIGHT", -36, -13)
	local x = U.BotonIcono(f, 20, "Interface\\Buttons\\UI-StopButton", nil, function() f:Hide() end)
	x.ic:SetTexCoord(0, 1, 0, 1)
	x:SetPoint("TOPRIGHT", -8, -8)

	S.ic = U.Icono(f, 42, nil)
	S.ic:SetPoint("TOPLEFT", 14, -32)
	S.ic:EnableMouse(true)
	S.ic:SetScript("OnEnter", function(self)
		if not S.sub then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(S.sub.link)
		GameTooltip:Show()
	end)
	S.ic:SetScript("OnLeave", function() GameTooltip:Hide() end)
	S.nombre = U.Texto(f, F.seccion)
	S.nombre:SetPoint("TOPLEFT", S.ic, "TOPRIGHT", 10, -2)
	S.nombre:SetPoint("RIGHT", -14, 0)
	S.info = U.Texto(f, F.pequeno, C.tenue)
	S.info:SetPoint("TOPLEFT", S.nombre, "BOTTOMLEFT", 0, -5)
	S.info:SetPoint("RIGHT", -14, 0)

	S.barra = U.Barra(f, C.oro)
	S.barra:SetHeight(8)
	S.barra:SetPoint("TOPLEFT", 14, -86) S.barra:SetPoint("TOPRIGHT", -14, -86)
	S.tiempo = U.Texto(f, F.mini, C.texto, "RIGHT")
	S.tiempo:SetPoint("BOTTOMRIGHT", S.barra, "TOPRIGHT", 0, 3)

	S.top = U.Texto(f, F.textoM, C.texto)
	S.top:SetPoint("TOPLEFT", S.barra, "BOTTOMLEFT", 0, -10)
	S.tengo = U.Texto(f, F.pequeno, C.tenue, "RIGHT")
	S.tengo:SetPoint("TOPRIGHT", S.barra, "BOTTOMRIGHT", 0, -10)

	S.puja = U.Entrada(f, 110, 28, "Tu puja")
	S.puja:SetPoint("BOTTOMLEFT", 14, 48)
	S.puja.alEnter = function() S.pujar:Click() end
	S.min = U.Boton(f, "Mínimo", "normal", 64, 28, function()
		if S.sub then S.puja:Poner(tostring(S.sub.ciega and S.sub.min or math.max(S.sub.min, (S.sub.top and S.sub.top.v + 1) or S.sub.min))) end
	end)
	S.min:SetPoint("LEFT", S.puja, "RIGHT", 6, 0)
	S.mas = U.Boton(f, "+10", "normal", 44, 28, function() S.puja:Poner(tostring((S.puja:Numero() or 0) + 10)) end)
	S.mas:SetPoint("LEFT", S.min, "RIGHT", 4, 0)
	S.pujar = U.Boton(f, "Pujar", "primario", 96, 28, function()
		local v = S.puja:Numero()
		if not v or v <= 0 then return end
		R.Banda.Subasta.MiPuja(v)
		S.msg:SetText("Enviando...")
	end)
	S.pujar:SetPoint("BOTTOMRIGHT", -14, 48)
	S.msg = U.Texto(f, F.pequeno, C.tenue)
	S.msg:SetPoint("BOTTOMLEFT", 14, 22)
	S.msg:SetPoint("RIGHT", -14, 0)

	S.terminar = U.Boton(f, "Adjudicar ya", "exito", 110, 24, function() R.Banda.Subasta.Terminar(false) end)
	S.terminar:SetPoint("BOTTOMRIGHT", -14, 14)
	S.cancelar = U.Boton(f, "Cancelar", "peligro", 80, 24, function() R.Banda.Subasta.Terminar(true) end)
	S.cancelar:SetPoint("RIGHT", S.terminar, "LEFT", -6, 0)

	f:SetScript("OnUpdate", function(self, dt)
		self.t = (self.t or 0) + dt
		if self.t < 0.1 then return end
		self.t = 0
		local sub = S.sub
		if not sub or sub.terminada then return end
		local resta = math.max(0, sub.fin - GetTime())
		S.barra:Valor(resta / math.max(1, sub.dur))
		S.barra:Pintar(resta < 6 and C.peligro or C.oro)
		S.tiempo:SetText(("%d s"):format(math.ceil(resta)))
	end)
end

function S.Pintar(sub)
	if not sub then if S.f then S.f:Hide() end return end
	if not R.C.subastaPopup and not sub.mia then return end
	if not S.f then crearSubasta() end
	S.sub = sub
	local nombre, _, calidad, _, _, _, _, _, _, tex = GetItemInfo(sub.link)
	S.ic:Poner(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
	local r, g, b = GetItemQualityColor(calidad or 1)
	S.nombre:SetText(nombre or sub.link)
	S.nombre:SetTextColor(r, g, b)
	S.modo:SetText(sub.ciega and "PUJAS SECRETAS" or "PUJAS A LA VISTA")
	S.info:SetText(("Mínimo %d GP · la lleva %s"):format(sub.min, M.Color(sub.quien)))
	local yo = R.Yo()
	S.tengo:SetText("Tienes " .. U.Pinta(C.oroC, R.GP(R.GPm.Saldo(yo))))
	local mia = sub.mia and not sub.terminada
	U.Mostrar(S.terminar, mia) U.Mostrar(S.cancelar, mia)
	if sub.terminada then
		S.barra:Valor(0)
		S.tiempo:SetText("")
		S.puja:Hide() S.min:Hide() S.mas:Hide() S.pujar:Hide()
		if sub.cancelada then S.top:SetText(U.Pinta(C.tenue, "Subasta cancelada"))
		elseif sub.ganador then
			S.top:SetText(("Gana %s por %s"):format(M.Color(sub.ganador.n), U.Pinta(C.oroC, R.GP(sub.ganador.v))))
		else S.top:SetText(U.Pinta(C.tenue, "Nadie pujó")) end
		S.msg:SetText(sub.ganador and sub.ganador.n == yo and U.Pinta(C.ok, "¡Es tuyo! Se te descontó el GP.") or "")
	else
		S.puja:Show() S.min:Show() S.mas:Show() S.pujar:Show()
		if sub.ciega then
			local n = R.Contar(sub.pujas)
			S.top:SetText(sub.mia and (n .. (n == 1 and " puja recibida" or " pujas recibidas")) or
				(sub.miPuja and ("Tu puja: " .. U.Pinta(C.oroC, R.GP(sub.miPuja))) or "Nadie ve las pujas de los demás"))
		else
			S.top:SetText(sub.top and ("Va ganando %s con %s"):format(M.Color(sub.top.n), U.Pinta(C.oroC, R.GP(sub.top.v))) or "Sin pujas todavía")
		end
		if S.puja:Valor() == "" or not S.f:IsShown() then S.puja:Poner(tostring(sub.min)) S.msg:SetText("") end
	end
	S.f:Show()
end
R.On("RH_SUBASTA", function(_, sub) S.Pintar(sub) end)
R.On("RH_SUBASTA_RESP", function(_, ok, txt)
	if S.f then S.msg:SetText(U.Pinta(ok and C.ok or C.peligro, txt or "")) end
end)

-------------------------------------------------------------------- botón del minimapa
local function botonMinimapa()
	local b = CreateFrame("Button", "RegistroHermandadMinimapa", Minimap)
	b:SetWidth(32) b:SetHeight(32)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local ic = b:CreateTexture(nil, "BACKGROUND")
	ic:SetWidth(20) ic:SetHeight(20)
	ic:SetTexture("Interface\\AddOns\\Registro_de_Hermandad\\Media\\Emblema")
	ic:SetTexCoord(0, 1, 0, 1)
	ic:SetPoint("CENTER", 0, 1)
	local borde = b:CreateTexture(nil, "OVERLAY")
	borde:SetWidth(54) borde:SetHeight(54)
	borde:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	borde:SetPoint("TOPLEFT")
	local function colocar()
		local a = math.rad(R.C.minimapa.angulo or 200)
		b:ClearAllPoints()
		b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
	end
	b:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local s = Minimap:GetEffectiveScale()
			R.C.minimapa.angulo = math.deg(math.atan2(cy / s - my, cx / s - mx))
			colocar()
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	b:SetScript("OnClick", function(_, boton)
		if boton == "RightButton" then V.Abrir("gp") else V.Alternar() end
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Registro de Hermandad", 0.88, 0.7, 0.32)
		if R.G then
			GameTooltip:AddDoubleLine("Tu GP", R.GP(R.GPm.Saldo(R.Yo())), 0.8, 0.8, 0.8, 0.95, 0.83, 0.53)
			local on, total = M.Online()
			GameTooltip:AddDoubleLine("Conectados", on .. " / " .. total, 0.8, 0.8, 0.8, 1, 1, 1)
			local prox = R.Eventos.Lista()[1]
			if prox then GameTooltip:AddDoubleLine("Próximo evento", prox.titulo, 0.8, 0.8, 0.8, 1, 1, 1) end
		end
		GameTooltip:AddLine("Clic: abrir · Clic derecho: GP · Arrastrar: mover", 0.55, 0.58, 0.64)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	colocar()
	U.Mostrar(b, not R.C.minimapa.oculto)
	V.minimapa = b
end
function V.Minimapa(mostrar)
	R.C.minimapa.oculto = not mostrar
	if V.minimapa then U.Mostrar(V.minimapa, mostrar) end
end

-------------------------------------------------------------------- comandos
R.On("RH_CARGADO", function()
	botonMinimapa()
	SLASH_REGISTROHERMANDAD1 = "/rh"
	SLASH_REGISTROHERMANDAD2 = "/registro"
	SlashCmdList.REGISTROHERMANDAD = function(msg)
		msg = R.Limpio(msg):lower()
		if msg == "" then V.Alternar() return end
		for _, pg in ipairs(R.Paginas) do
			if pg.clave == msg or pg.titulo:lower() == msg then V.Abrir(pg.clave) return end
		end
		if msg == "sync" then R.Red.Sincronizar(false) return end
		R.Print("/rh abre la ventana · /rh gp, miembros, banda, eventos, tienda... · /gp muestra tu saldo")
	end
	SLASH_REGISTROHERMANDADGP1 = "/gp"
	SlashCmdList.REGISTROHERMANDADGP = function(msg)
		if not R.G then R.Print("no estás en una hermandad.") return end
		local nombre = R.Limpio(msg)
		nombre = nombre ~= "" and (nombre:sub(1, 1):upper() .. nombre:sub(2):lower()) or R.Yo()
		local puesto = R.GPm.Puesto(nombre)
		R.Print(("%s tiene |cfff2d488%s|r%s."):format(M.Color(nombre), R.GP(R.GPm.Saldo(nombre)), puesto and (" (puesto #" .. puesto .. ")") or ""))
	end
end)

R.On("RH_LISTO", function()
	if R.G then
		R.Print(("tienes |cfff2d488%s|r. Abre el registro con |cffe0b252/rh|r."):format(R.GP(R.GPm.Saldo(R.Yo()))))
	end
end)
