-- Registro de Hermandad — kit de interfaz: colores, letras y controles propios (oscuro con dorado del GP)
local R = RegistroHermandad
local U = {}
R.UI = U

local function hex(h, a)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
local C = {
	fondo   = hex("0f1115"), panel = hex("161920"), elevado = hex("1d2129"), borde = hex("2a2f39"),
	hover   = hex("252a34"), activo = hex("2c2618"), texto = hex("e8e6e1"), tenue = hex("9097a3"),
	apagado = hex("5d6370"), oro = hex("e0b252"), oroC = hex("f2d488"), oroO = hex("8a6a24"),
	ok      = hex("4cc38a"), peligro = hex("e5484d"), naranja = hex("ffa25f"), azul = hex("5aa9e6"),
}
U.C = C
U.hex = hex
function U.Hex(c) return ("%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end
function U.Pinta(c, txt) return "|cff" .. U.Hex(c) .. txt .. "|r" end

local BLANCO = "Interface\\Buttons\\WHITE8X8"
local RUTA = "Interface\\AddOns\\Registro_de_Hermandad\\Media\\"
U.RUTA = RUTA

-------------------------------------------------------------------- letras (Fira Sans, licencia OFL)
local function fuente(nombre, archivo, tam, color, sombra)
	local f = CreateFont("RegistroHermandadLetra" .. nombre)
	f:SetFont(RUTA .. "Fuentes\\" .. archivo, tam, "")
	local c = color or C.texto
	f:SetTextColor(c[1], c[2], c[3], 1)
	if sombra ~= false then f:SetShadowOffset(1, -1) f:SetShadowColor(0, 0, 0, 0.7) end
	return f
end
U.F = {
	texto    = fuente("Texto", "FiraSans-Regular.ttf", 12),
	textoM   = fuente("TextoM", "FiraSans-Medium.ttf", 12),
	pequeno  = fuente("Pequeno", "FiraSans-Regular.ttf", 11, C.tenue),
	mini     = fuente("Mini", "FiraSans-Medium.ttf", 10, C.tenue),
	etiqueta = fuente("Etiqueta", "FiraSans-SemiBold.ttf", 10, C.tenue),
	boton    = fuente("Boton", "FiraSans-Medium.ttf", 12),
	botonO   = fuente("BotonO", "FiraSans-SemiBold.ttf", 12, hex("1a1408"), false),
	titulo   = fuente("Titulo", "FiraSans-SemiBold.ttf", 15),
	seccion  = fuente("Seccion", "FiraSans-SemiBold.ttf", 13),
	grande   = fuente("Grande", "FiraSans-Bold.ttf", 20),
	enorme   = fuente("Enorme", "FiraSans-Bold.ttf", 30, C.oroC),
	marca    = fuente("Marca", "FiraSans-Bold.ttf", 16, C.oro),
	entrada  = fuente("Entrada", "FiraSans-Regular.ttf", 12, nil, false),
}

-------------------------------------------------------------------- básicos
function U.Tex(parent, layer, c, a, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	t:SetTexture(BLANCO)
	if c then t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1) end
	return t
end
function U.Color(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1) end

function U.Borde(f, c, a)
	local host = f.CreateTexture and f or f:GetParent()
	local capa = host == f and "BORDER" or "OVERLAY"
	local e = {}
	local function lado(p1, p2, horizontal)
		local t = U.Tex(host, capa, c or C.borde, a)
		t:SetPoint(p1, f, p1)
		t:SetPoint(p2, f, p2)
		if horizontal then t:SetHeight(1) else t:SetWidth(1) end
		e[#e + 1] = t
	end
	lado("TOPLEFT", "TOPRIGHT", true)
	lado("BOTTOMLEFT", "BOTTOMRIGHT", true)
	lado("TOPLEFT", "BOTTOMLEFT", false)
	lado("TOPRIGHT", "BOTTOMRIGHT", false)
	function e.Color(_, nc, na) for i = 1, 4 do U.Color(e[i], nc, na) end end
	return e
end

function U.Mostrar(f, si) if si then f:Show() else f:Hide() end end
function U.Activar(b, si) if si then b:Enable() else b:Disable() end end

function U.Texto(parent, fuenteObj, c, justificar, capa)
	local t = parent:CreateFontString(nil, capa or "OVERLAY")
	t:SetFontObject(fuenteObj or U.F.texto)
	if c then t:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
	t:SetJustifyH(justificar or "LEFT")
	return t
end

function U.Panel(parent, c, borde)
	local f = CreateFrame("Frame", nil, parent)
	f.fondo = U.Tex(f, "BACKGROUND", c or C.panel)
	f.fondo:SetAllPoints()
	if borde ~= false then f.borde = U.Borde(f, borde or C.borde) end
	return f
end

function U.Icono(parent, tam, textura, conBorde)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(tam) f:SetHeight(tam)
	f.t = f:CreateTexture(nil, "ARTWORK")
	f.t:SetAllPoints()
	f.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	if textura then f.t:SetTexture(textura) end
	if conBorde ~= false then f.borde = U.Borde(f, C.borde) end
	function f:Poner(tx) self.t:SetTexture(tx) end
	return f
end

function U.Tip(f, titulo, ...)
	local lineas = { ... }
	f:HookScript("OnEnter", function(self)
		local tt = type(titulo) == "function" and titulo(self) or titulo
		if not tt then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(tt, 1, 0.85, 0.45)
		for _, l in ipairs(lineas) do
			local txt = type(l) == "function" and l(self) or l
			if txt then GameTooltip:AddLine(txt, 0.85, 0.85, 0.85, true) end
		end
		GameTooltip:Show()
	end)
	f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-------------------------------------------------------------------- botón
local ESTILOS = {
	normal   = { fondo = C.elevado, hover = C.hover, borde = C.borde, fuente = "boton" },
	primario = { fondo = C.oro, hover = C.oroC, borde = C.oroO, fuente = "botonO" },
	peligro  = { fondo = hex("3a1d20"), hover = hex("4d2226"), borde = hex("6b2a2f"), fuente = "boton" },
	exito    = { fondo = hex("1b3529"), hover = hex("214234"), borde = hex("2c5a44"), fuente = "boton" },
	fantasma = { fondo = C.panel, hover = C.hover, borde = C.panel, fuente = "boton" },
}
function U.Boton(parent, texto, estilo, ancho, alto, fn)
	local st = ESTILOS[estilo or "normal"] or ESTILOS.normal
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(ancho or 110) b:SetHeight(alto or 26)
	b.fondo = U.Tex(b, "BACKGROUND", st.fondo)
	b.fondo:SetAllPoints()
	b.borde = U.Borde(b, st.borde)
	b.texto = U.Texto(b, U.F[st.fuente], nil, "CENTER")
	b.texto:SetPoint("CENTER", 0, 0)
	b.texto:SetText(texto or "")
	b.st = st
	b:SetScript("OnEnter", function(self) if self:IsEnabled() == 1 or self:IsEnabled() == true then U.Color(self.fondo, self.st.hover) end end)
	b:SetScript("OnLeave", function(self) U.Color(self.fondo, self.st.fondo) end)
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() == 1 or self:IsEnabled() == true then self.texto:SetPoint("CENTER", 1, -1) end end)
	b:SetScript("OnMouseUp", function(self) self.texto:SetPoint("CENTER", 0, 0) end)
	b:SetScript("OnDisable", function(self) self:SetAlpha(0.4) U.Color(self.fondo, self.st.fondo) end)
	b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
	if fn then b:SetScript("OnClick", function(self, boton) R.Sonido("clic") fn(self, boton) end) end
	function b:Texto(t) self.texto:SetText(t) end
	function b:Ajustar(margen) self:SetWidth(self.texto:GetStringWidth() + (margen or 24)) end
	function b:Icono(tx, tam)
		if not self.ic then
			self.ic = self:CreateTexture(nil, "ARTWORK")
			self.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		end
		tam = tam or 16
		self.ic:SetWidth(tam) self.ic:SetHeight(tam)
		self.ic:SetTexture(tx)
		self.ic:ClearAllPoints()
		self.texto:ClearAllPoints()
		local w = tam + 6 + self.texto:GetStringWidth()
		self.ic:SetPoint("LEFT", self, "CENTER", -w / 2, 0)
		self.texto:SetPoint("LEFT", self.ic, "RIGHT", 6, 0)
		self:SetScript("OnMouseDown", nil)
		self:SetScript("OnMouseUp", nil)
	end
	return b
end

-- botón cuadrado con icono
function U.BotonIcono(parent, tam, textura, tip, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(tam) b:SetHeight(tam)
	b.fondo = U.Tex(b, "BACKGROUND", C.elevado)
	b.fondo:SetAllPoints()
	b.borde = U.Borde(b, C.borde)
	b.ic = b:CreateTexture(nil, "ARTWORK")
	b.ic:SetPoint("TOPLEFT", 3, -3) b.ic:SetPoint("BOTTOMRIGHT", -3, 3)
	b.ic:SetTexture(textura)
	b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b:SetScript("OnEnter", function(self) U.Color(self.fondo, C.hover) self.borde:Color(C.oroO) end)
	b:SetScript("OnLeave", function(self) U.Color(self.fondo, C.elevado) self.borde:Color(C.borde) end)
	b:SetScript("OnDisable", function(self) self:SetAlpha(0.35) end)
	b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
	if tip then U.Tip(b, tip) end
	if fn then b:SetScript("OnClick", function(self, boton) R.Sonido("clic") fn(self, boton) end) end
	return b
end

-------------------------------------------------------------------- campos de texto
local focoEnlaces
hooksecurefunc("ChatEdit_InsertLink", function(link)
	if focoEnlaces and focoEnlaces:IsVisible() and focoEnlaces:HasFocus() and link then
		focoEnlaces:Insert(link)
	end
end)
function U.Entrada(parent, ancho, alto, ayuda, multilinea)
	local cont = CreateFrame("Frame", nil, parent)
	cont:SetWidth(ancho or 160) cont:SetHeight(alto or 26)
	cont.fondo = U.Tex(cont, "BACKGROUND", C.fondo)
	cont.fondo:SetAllPoints()
	cont.borde = U.Borde(cont, C.borde)
	local e = CreateFrame("EditBox", nil, cont)
	e:SetFontObject(U.F.entrada)
	e:SetAutoFocus(false)
	e:SetTextInsets(0, 0, 0, 0)
	if multilinea then
		e:SetMultiLine(true)
		e:SetPoint("TOPLEFT", 8, -6) e:SetPoint("BOTTOMRIGHT", -8, 6)
	else
		e:SetPoint("LEFT", 8, 0) e:SetPoint("RIGHT", -8, 0)
		e:SetHeight(alto or 26)
	end
	e:SetMaxLetters(255)
	cont.e = e
	local ph = U.Texto(cont, U.F.pequeno, C.apagado)
	ph:SetPoint("LEFT", 8, 0)
	if multilinea then ph:ClearAllPoints() ph:SetPoint("TOPLEFT", 8, -7) end
	ph:SetText(ayuda or "")
	cont.ph = ph
	local function revisar() U.Mostrar(ph, e:GetText() == "" and not e:HasFocus()) end
	e:SetScript("OnEditFocusGained", function() cont.borde:Color(C.oroO) focoEnlaces = e revisar() end)
	e:SetScript("OnEditFocusLost", function() cont.borde:Color(C.borde) revisar() end)
	e:SetScript("OnTextChanged", function(self, usuario)
		revisar()
		if cont.alCambiar then cont.alCambiar(self:GetText(), usuario) end
	end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self)
		if cont.alEnter then cont.alEnter(self:GetText()) end
		if not multilinea then self:ClearFocus() end
	end)
	cont:EnableMouse(true)
	cont:SetScript("OnMouseDown", function() e:SetFocus() end)
	function cont:Valor() return e:GetText() end
	function cont:Poner(v) e:SetText(v or "") revisar() end
	function cont:Numero() return tonumber((e:GetText():gsub("[^%d%-]", ""))) end
	revisar()
	return cont
end

-------------------------------------------------------------------- casilla
function U.Casilla(parent, texto, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(20)
	b.caja = CreateFrame("Frame", nil, b)
	b.caja:SetWidth(16) b.caja:SetHeight(16)
	b.caja:SetPoint("LEFT", 0, 0)
	b.caja.fondo = U.Tex(b.caja, "BACKGROUND", C.fondo)
	b.caja.fondo:SetAllPoints()
	b.caja.borde = U.Borde(b.caja, C.borde)
	b.marca = U.Tex(b.caja, "ARTWORK", C.oro)
	b.marca:SetPoint("TOPLEFT", 3, -3) b.marca:SetPoint("BOTTOMRIGHT", -3, 3)
	b.texto = U.Texto(b, U.F.texto)
	b.texto:SetPoint("LEFT", b.caja, "RIGHT", 7, 0)
	b.texto:SetText(texto or "")
	b:SetWidth(24 + b.texto:GetStringWidth())
	b.valor = false
	function b:Poner(v) self.valor = v and true or false U.Mostrar(self.marca, self.valor) end
	b:SetScript("OnClick", function(self)
		R.Sonido("clic")
		self:Poner(not self.valor)
		if fn then fn(self.valor, self) end
	end)
	b:SetScript("OnEnter", function(self) self.caja.borde:Color(C.oroO) end)
	b:SetScript("OnLeave", function(self) self.caja.borde:Color(C.borde) end)
	b:Poner(false)
	return b
end

-------------------------------------------------------------------- menú emergente
local menu, tapa
local function cerrarMenu() if menu then menu:Hide() end if tapa then tapa:Hide() end end
U.CerrarMenu = cerrarMenu
function U.Menu(ancla, items, ancho)
	if not menu then
		tapa = CreateFrame("Button", nil, UIParent)
		tapa:SetAllPoints(UIParent)
		tapa:SetFrameStrata("FULLSCREEN_DIALOG")
		tapa:SetScript("OnClick", cerrarMenu)
		menu = U.Panel(UIParent, C.elevado, C.oroO)
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu:SetFrameLevel(tapa:GetFrameLevel() + 5)
		menu:EnableMouse(true)
		menu.filas = {}
	end
	ancho = ancho or math.max(160, ancla:GetWidth())
	local y = -4
	for i, it in ipairs(items) do
		local f = menu.filas[i]
		if not f then
			f = CreateFrame("Button", nil, menu)
			f:SetHeight(22)
			f.hl = U.Tex(f, "BACKGROUND", C.hover)
			f.hl:SetAllPoints() f.hl:Hide()
			f.ic = f:CreateTexture(nil, "ARTWORK")
			f.ic:SetWidth(16) f.ic:SetHeight(16)
			f.ic:SetPoint("LEFT", 8, 0)
			f.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			f.t = U.Texto(f, U.F.texto)
			f:SetScript("OnEnter", function(self) if not self.titulo then self.hl:Show() end end)
			f:SetScript("OnLeave", function(self) self.hl:Hide() end)
			menu.filas[i] = f
		end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", 1, y) f:SetPoint("TOPRIGHT", -1, y)
		f.titulo = it.titulo
		f.t:SetFontObject(it.titulo and U.F.etiqueta or U.F.texto)
		f.t:ClearAllPoints()
		if it.icono then
			f.ic:SetTexture(it.icono) f.ic:Show()
			f.t:SetPoint("LEFT", f.ic, "RIGHT", 7, 0)
		else
			f.ic:Hide()
			f.t:SetPoint("LEFT", 10, 0)
		end
		local c = it.desactivado and C.apagado or (it.color or (it.titulo and C.tenue) or C.texto)
		f.t:SetTextColor(c[1], c[2], c[3])
		f.t:SetText(it.titulo and it.texto:upper() or it.texto)
		f:SetScript("OnClick", function()
			if it.titulo or it.desactivado then return end
			cerrarMenu()
			R.Sonido("clic")
			if it.fn then it.fn() end
		end)
		f:Show()
		y = y - 22
	end
	for i = #items + 1, #menu.filas do menu.filas[i]:Hide() end
	menu:SetWidth(ancho)
	menu:SetHeight(-y + 4)
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", ancla, "BOTTOMLEFT", 0, -2)
	menu:SetScale(1)
	tapa:Show()
	menu:Show()
	menu:SetClampedToScreen(true)
end

-- selector: botón que abre un menú de opciones { {v, texto, icono} }
function U.Selector(parent, ancho, opciones, fn)
	local b = U.Boton(parent, "", "normal", ancho or 150, 26)
	b.texto:ClearAllPoints()
	b.texto:SetPoint("LEFT", 9, 0)
	b.texto:SetPoint("RIGHT", -22, 0)
	b.texto:SetJustifyH("LEFT")
	b.flecha = b:CreateTexture(nil, "ARTWORK")
	b.flecha:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
	b.flecha:SetWidth(12) b.flecha:SetHeight(12)
	b.flecha:SetPoint("RIGHT", -7, 0)
	b.flecha:SetTexCoord(0, 1, 0, 1)
	b:SetScript("OnMouseDown", nil) b:SetScript("OnMouseUp", nil)
	b.opciones = opciones or {}
	function b:Opciones(o) self.opciones = o end
	function b:Poner(v)
		self.valor = v
		for _, o in ipairs(self.opciones) do
			if o[1] == v then self.texto:SetText(o[2]) return end
		end
		self.texto:SetText(v ~= nil and tostring(v) or "—")
	end
	b:SetScript("OnClick", function(self)
		local items = {}
		for _, o in ipairs(self.opciones) do
			items[#items + 1] = { texto = o[2], icono = o[3], color = o[1] == self.valor and C.oro or nil,
				fn = function() self:Poner(o[1]) if fn then fn(o[1]) end end }
		end
		U.Menu(self, items)
	end)
	return b
end

-------------------------------------------------------------------- barra de progreso
function U.Barra(parent, c)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(6)
	f.fondo = U.Tex(f, "BACKGROUND", C.fondo)
	f.fondo:SetAllPoints()
	f.lleno = U.Tex(f, "ARTWORK", c or C.oro)
	f.lleno:SetPoint("TOPLEFT") f.lleno:SetPoint("BOTTOMLEFT")
	f.lleno:SetWidth(1)
	function f:Valor(v)
		v = math.max(0, math.min(1, v or 0))
		self.v = v
		local w = self:GetWidth()
		if v <= 0 or w <= 0 then self.lleno:Hide() else self.lleno:Show() self.lleno:SetWidth(math.max(1, w * v)) end
	end
	function f:Pintar(nc) U.Color(self.lleno, nc) end
	f:SetScript("OnSizeChanged", function(self) self:Valor(self.v) end)
	return f
end

-- pastilla (etiqueta con fondo)
function U.Pastilla(parent, c)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(18)
	f.fondo = U.Tex(f, "BACKGROUND", c or C.elevado)
	f.fondo:SetAllPoints()
	f.t = U.Texto(f, U.F.mini, C.texto, "CENTER")
	f.t:SetPoint("CENTER", 0, 0)
	function f:Poner(txt, color, fondo)
		self.t:SetText(txt or "")
		if color then self.t:SetTextColor(color[1], color[2], color[3]) end
		if fondo then U.Color(self.fondo, fondo) end
		self:SetWidth(self.t:GetStringWidth() + 14)
		U.Mostrar(self, txt and txt ~= "")
	end
	return f
end

-- tarjeta con título
function U.Tarjeta(parent, titulo, icono)
	local f = U.Panel(parent, C.panel)
	f.cab = U.Texto(f, U.F.etiqueta, C.tenue)
	f.cab:SetPoint("TOPLEFT", 14, -12)
	f.cab:SetText((titulo or ""):upper())
	if icono then
		f.ic = f:CreateTexture(nil, "ARTWORK")
		f.ic:SetWidth(14) f.ic:SetHeight(14)
		f.ic:SetTexture(icono)
		f.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		f.ic:SetPoint("TOPLEFT", 14, -10)
		f.cab:SetPoint("TOPLEFT", f.ic, "TOPRIGHT", 6, -2)
	end
	return f
end

function U.Separador(parent, c)
	local t = U.Tex(parent, "ARTWORK", c or C.borde)
	t:SetHeight(1)
	return t
end

-------------------------------------------------------------------- lista virtual con columnas ordenables
-- cols: { {titulo, ancho (nil = flexible), alinear, texto = fn(d) -> txt, orden = fn(d) -> clave, icono = fn(d) -> tex} }
function U.Lista(parent, cols, altoFila, opciones)
	opciones = opciones or {}
	altoFila = altoFila or 24
	local L = CreateFrame("Frame", nil, parent)
	L.cols, L.datos, L.desde, L.filas = cols, {}, 0, {}
	L.fondo = U.Tex(L, "BACKGROUND", C.panel)
	L.fondo:SetAllPoints()
	L.borde = U.Borde(L, C.borde)
	local CAB = opciones.sinCabecera and 0 or 26
	-- cabecera
	L.cab = CreateFrame("Frame", nil, L)
	L.cab:SetPoint("TOPLEFT", 1, -1) L.cab:SetPoint("TOPRIGHT", -1, -1)
	L.cab:SetHeight(math.max(1, CAB))
	L.cab.fondo = U.Tex(L.cab, "BACKGROUND", C.elevado)
	L.cab.fondo:SetAllPoints()
	if CAB == 0 then L.cab:Hide() end
	L.cabs = {}
	-- barra de desplazamiento
	L.barra = CreateFrame("Slider", nil, L)
	L.barra:SetWidth(6)
	L.barra:SetPoint("TOPRIGHT", -3, -CAB - 4) L.barra:SetPoint("BOTTOMRIGHT", -3, 4)
	L.barra:SetOrientation("VERTICAL")
	L.barra.fondo = U.Tex(L.barra, "BACKGROUND", C.fondo)
	L.barra.fondo:SetAllPoints()
	L.barra:SetThumbTexture(BLANCO)
	local pulgar = L.barra:GetThumbTexture()
	pulgar:SetVertexColor(C.borde[1] * 1.6, C.borde[2] * 1.6, C.borde[3] * 1.6)
	pulgar:SetWidth(6) pulgar:SetHeight(30)
	L.barra:SetMinMaxValues(0, 0)
	L.barra:SetValueStep(1)
	L.barra:SetScript("OnValueChanged", function(_, v) v = math.floor(v + 0.5) if v ~= L.desde then L.desde = v L:Pintar() end end)
	L:EnableMouseWheel(true)
	L:SetScript("OnMouseWheel", function(_, d) L.barra:SetValue(L.desde - d * 3) end)

	L.vacio = U.Texto(L, U.F.pequeno, C.apagado, "CENTER")
	L.vacio:SetPoint("CENTER", 0, -CAB / 2)

	function L:Ancho(c, total, fijo, flex)
		if c[2] then return c[2] end
		return math.max(40, (total - fijo) / math.max(1, flex))
	end
	function L:Columnas()
		local total = self:GetWidth() - 2 - 14
		local fijo, flex = 0, 0
		for _, c in ipairs(self.cols) do if c[2] then fijo = fijo + c[2] else flex = flex + 1 end end
		local x, pos = 8, {}
		for i, c in ipairs(self.cols) do
			local w = self:Ancho(c, total - 8, fijo, flex)
			pos[i] = { x, w }
			x = x + w
		end
		return pos
	end
	local function crearFila(i)
		local f = CreateFrame("Button", nil, L)
		f:SetHeight(altoFila)
		f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		f.zebra = U.Tex(f, "BACKGROUND", C.elevado, 0.35)
		f.zebra:SetAllPoints()
		f.hl = U.Tex(f, "BORDER", C.hover)
		f.hl:SetAllPoints() f.hl:Hide()
		f.sel = U.Tex(f, "BORDER", C.activo)
		f.sel:SetAllPoints() f.sel:Hide()
		f.selBarra = U.Tex(f, "ARTWORK", C.oro)
		f.selBarra:SetPoint("TOPLEFT") f.selBarra:SetPoint("BOTTOMLEFT") f.selBarra:SetWidth(2) f.selBarra:Hide()
		f.celdas, f.iconos = {}, {}
		for j, c in ipairs(L.cols) do
			local t = U.Texto(f, c.fuente or U.F.texto, nil, c[3] or "LEFT")
			t:SetHeight(altoFila)
			f.celdas[j] = t
			if c.icono then
				local ic = f:CreateTexture(nil, "ARTWORK")
				ic:SetWidth(altoFila - 6) ic:SetHeight(altoFila - 6)
				ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				f.iconos[j] = ic
			end
		end
		f:SetScript("OnEnter", function(self)
			self.hl:Show()
			if L.alEntrar and self.dato then L.alEntrar(self, self.dato) end
		end)
		f:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
		f:SetScript("OnClick", function(self, boton)
			if not self.dato then return end
			if L.seleccionable then L.elegido = self.dato L:Pintar() end
			if L.alClic then L.alClic(self.dato, boton, self) end
		end)
		L.filas[i] = f
		return f
	end
	function L:Visibles() return math.max(1, math.floor((self:GetHeight() - CAB - 4) / altoFila)) end
	function L:Colocar()
		local pos = self:Columnas()
		for j, c in ipairs(self.cols) do
			local h = self.cabs[j]
			if not h and CAB > 0 then
				h = CreateFrame("Button", nil, self.cab)
				h:SetHeight(CAB)
				h.t = U.Texto(h, U.F.etiqueta, C.tenue, c[3] or "LEFT")
				h.t:SetAllPoints()
				h:SetScript("OnClick", function()
					if not c.orden then return end
					if L.ordenCol == j then L.ordenInv = not L.ordenInv else L.ordenCol, L.ordenInv = j, c.descendente or false end
					L:Ordenar() L:Pintar()
				end)
				h:SetScript("OnEnter", function(self) if c.orden then self.t:SetTextColor(C.oroC[1], C.oroC[2], C.oroC[3]) end end)
				h:SetScript("OnLeave", function() L:Pintar() end)
				self.cabs[j] = h
			end
			if h then
				h:ClearAllPoints()
				h:SetPoint("LEFT", self.cab, "LEFT", pos[j][1], 0)
				h:SetWidth(pos[j][2] - 6)
			end
		end
		for i, f in ipairs(self.filas) do
			for j in ipairs(self.cols) do
				local t, ic = f.celdas[j], f.iconos[j]
				t:ClearAllPoints()
				if ic then
					ic:ClearAllPoints()
					ic:SetPoint("LEFT", f, "LEFT", pos[j][1], 0)
					t:SetPoint("LEFT", ic, "RIGHT", 6, 0)
					t:SetWidth(pos[j][2] - altoFila - 6)
				else
					t:SetPoint("LEFT", f, "LEFT", pos[j][1], 0)
					t:SetWidth(pos[j][2] - 6)
				end
			end
		end
	end
	function L:Ordenar()
		local c = self.ordenCol and self.cols[self.ordenCol]
		if not c or not c.orden then return end
		local inv = self.ordenInv
		local claves = {}
		for _, d in ipairs(self.datos) do claves[d] = c.orden(d) end
		table.sort(self.datos, function(a, b)
			local x, y = claves[a], claves[b]
			if x == y then return tostring(a.nombre or a.id or "") < tostring(b.nombre or b.id or "") end
			if type(x) ~= type(y) then x, y = tostring(x), tostring(y) end
			if inv then return x > y end
			return x < y
		end)
	end
	function L:Datos(t, textoVacio)
		self.datos = t or {}
		if textoVacio then self.textoVacio = textoVacio end
		self:Ordenar()
		local max = math.max(0, #self.datos - self:Visibles())
		self.barra:SetMinMaxValues(0, max)
		if self.desde > max then self.desde = max end
		self.barra:SetValue(self.desde)
		U.Mostrar(self.barra, max > 0)
		self:Pintar()
	end
	function L:Pintar()
		local n = self:Visibles()
		for i = 1, n do
			local f = self.filas[i] or crearFila(i)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", 1, -CAB - 2 - (i - 1) * altoFila)
			f:SetPoint("RIGHT", self, "RIGHT", -12, 0)
		end
		if not self.colocado or self.anchoColocado ~= self:GetWidth() or #self.filas ~= self.nfilas then
			self.colocado, self.anchoColocado, self.nfilas = true, self:GetWidth(), #self.filas
			self:Colocar()
		end
		for j, c in ipairs(self.cols) do
			local h = self.cabs[j]
			if h then
				local txt = (c[1] or ""):upper()
				if self.ordenCol == j then txt = txt .. (self.ordenInv and " ↓" or " ↑") h.t:SetTextColor(C.oro[1], C.oro[2], C.oro[3])
				else h.t:SetTextColor(C.tenue[1], C.tenue[2], C.tenue[3]) end
				h.t:SetText(txt)
			end
		end
		for i, f in ipairs(self.filas) do
			local d = (i <= n) and self.datos[self.desde + i]
			f.dato = d
			if d then
				f:Show()
				U.Mostrar(f.zebra, (self.desde + i) % 2 == 0)
				local elegido = self.seleccionable and self.elegido == d
				U.Mostrar(f.sel, elegido) U.Mostrar(f.selBarra, elegido)
				for j, c in ipairs(self.cols) do
					f.celdas[j]:SetText(c.texto and c.texto(d) or "")
					if f.iconos[j] then
						local tx = c.icono(d)
						f.iconos[j]:SetTexture(tx)
						U.Mostrar(f.iconos[j], tx ~= nil)
					end
				end
				if self.alPintar then self.alPintar(f, d) end
			else
				f:Hide()
			end
		end
		self.vacio:SetText(#self.datos == 0 and (self.textoVacio or "Nada por aquí todavía.") or "")
	end
	L:SetScript("OnSizeChanged", function(self) self.colocado = false if self:IsVisible() then self:Datos(self.datos) end end)
	L:SetScript("OnShow", function(self) self:Datos(self.datos) end)
	return L
end

-------------------------------------------------------------------- diálogo modal
-- U.Dialogo{ titulo, texto, campos = { {clave, etiqueta, valor, ayuda, ancho, multilinea} }, aceptar = "Guardar",
--            estilo = "primario"|"peligro", alAceptar = fn(valores) -> true para dejarlo abierto }
local dlg
function U.Dialogo(o)
	if not dlg then
		dlg = U.Panel(UIParent, C.panel, C.oroO)
		dlg:SetFrameStrata("FULLSCREEN_DIALOG")
		dlg:SetWidth(400)
		dlg:SetPoint("CENTER", 0, 80)
		dlg:EnableMouse(true)
		dlg:SetMovable(true)
		dlg:RegisterForDrag("LeftButton")
		dlg:SetScript("OnDragStart", dlg.StartMoving)
		dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
		dlg.franja = U.Tex(dlg, "ARTWORK", C.oro)
		dlg.franja:SetPoint("TOPLEFT", 1, -1) dlg.franja:SetPoint("TOPRIGHT", -1, -1) dlg.franja:SetHeight(2)
		dlg.titulo = U.Texto(dlg, U.F.titulo)
		dlg.titulo:SetPoint("TOPLEFT", 18, -16)
		dlg.texto = U.Texto(dlg, U.F.texto, C.tenue)
		dlg.texto:SetPoint("TOPLEFT", dlg.titulo, "BOTTOMLEFT", 0, -8)
		dlg.texto:SetWidth(364)
		dlg.campos = {}
		dlg.ok = U.Boton(dlg, "Aceptar", "primario", 120, 28)
		dlg.ok:SetPoint("BOTTOMRIGHT", -16, 14)
		dlg.no = U.Boton(dlg, "Cancelar", "normal", 100, 28, function() dlg:Hide() end)
		dlg.no:SetPoint("RIGHT", dlg.ok, "LEFT", -8, 0)
		tinsert(UISpecialFrames, "RegistroHermandadDialogo")
		_G.RegistroHermandadDialogo = dlg
	end
	for _, c in pairs(dlg.campos) do c:Hide() if c.etq then c.etq:Hide() end end
	dlg.titulo:SetText(o.titulo or "")
	dlg.texto:SetText(o.texto or "")
	local y = -22 - dlg.titulo:GetHeight() - (o.texto and (dlg.texto:GetHeight() + 14) or 4)
	local campos = {}
	for i, c in ipairs(o.campos or {}) do
		local alto = c.multilinea and 64 or 26
		local clave = i .. (c.multilinea and "m" or "")
		local w = dlg.campos[clave]
		if not w then
			w = U.Entrada(dlg, 364, alto, "", c.multilinea)
			w.etq = U.Texto(dlg, U.F.etiqueta, C.tenue)
			dlg.campos[clave] = w
		end
		w.etq:ClearAllPoints()
		w.etq:SetPoint("TOPLEFT", 18, y)
		w.etq:SetText((c[2] or ""):upper())
		w.etq:Show()
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", 18, y - 14)
		w:SetWidth(c.ancho or 364)
		w.ph:SetText(c.ayuda or "")
		w:Poner(c[3] and tostring(c[3]) or "")
		w:Show()
		w.e:SetMaxLetters(c.max or 255)
		campos[c[1]] = w
		y = y - 14 - alto - 10
		if i == 1 then w.e:SetFocus() end
		w.alEnter = (not c.multilinea) and function() dlg.ok:Click() end or nil
	end
	dlg:SetHeight(-y + 56)
	dlg.ok:Texto(o.aceptar or "Aceptar")
	local st = ESTILOS[o.estilo or "primario"]
	dlg.ok.st = st
	U.Color(dlg.ok.fondo, st.fondo)
	dlg.ok.borde:Color(st.borde)
	dlg.ok.texto:SetFontObject(U.F[st.fuente])
	dlg.ok:SetScript("OnClick", function()
		local v = {}
		for k, w in pairs(campos) do v[k] = w:Valor() end
		local seguir = o.alAceptar and o.alAceptar(v)
		if not seguir then dlg:Hide() end
	end)
	dlg:Show()
	dlg:Raise()
end
function U.Confirmar(titulo, texto, aceptar, fn, estilo)
	U.Dialogo({ titulo = titulo, texto = texto, aceptar = aceptar or "Confirmar", estilo = estilo or "peligro", alAceptar = fn })
end

-------------------------------------------------------------------- avisos flotantes (+GP, eventos...)
local avisos = {}
function U.Aviso(texto, icono, color)
	local f
	for _, a in ipairs(avisos) do if not a:IsShown() then f = a break end end
	if not f then
		f = U.Panel(UIParent, C.panel, C.oroO)
		f:SetWidth(300) f:SetHeight(44)
		f:SetFrameStrata("HIGH")
		f.ic = U.Icono(f, 30, nil)
		f.ic:SetPoint("LEFT", 8, 0)
		f.t = U.Texto(f, U.F.textoM)
		f.t:SetPoint("LEFT", f.ic, "RIGHT", 10, 0)
		f.t:SetPoint("RIGHT", -10, 0)
		f.franja = U.Tex(f, "ARTWORK", C.oro)
		f.franja:SetPoint("TOPLEFT", 1, -1) f.franja:SetPoint("BOTTOMLEFT", 1, 1) f.franja:SetWidth(3)
		f:SetScript("OnUpdate", function(self, dt)
			self.vida = self.vida - dt
			if self.vida < 0.6 then self:SetAlpha(math.max(0, self.vida / 0.6)) end
			if self.vida <= 0 then self:Hide() end
		end)
		avisos[#avisos + 1] = f
	end
	f.ic:Poner(icono or "Interface\\Icons\\INV_Misc_Coin_01")
	f.t:SetText(texto)
	U.Color(f.franja, color or C.oro)
	f.vida = 5
	f:SetAlpha(1)
	-- apilar
	local n = 0
	for _, a in ipairs(avisos) do if a:IsShown() and a ~= f then n = n + 1 end end
	f:ClearAllPoints()
	f:SetPoint("TOP", UIParent, "TOP", 0, -120 - n * 50)
	f:Show()
end

-------------------------------------------------------------------- emblema del tabardo de la hermandad
-- El juego da medio dibujo (arriba y abajo) de fondo, emblema y borde; se completa en espejo.
function U.Emblema(parent, tam)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(tam) f:SetHeight(tam)
	local mitad = tam / 2
	local function capa(nivel)
		local q = {}
		for i, pos in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			local t = f:CreateTexture(nil, nivel)
			t:SetWidth(mitad) t:SetHeight(mitad)
			t:SetPoint(pos)
			-- izquierda: mitad derecha del dibujo; derecha: la misma en espejo
			if i == 1 or i == 3 then t:SetTexCoord(0.5, 1, 0, 1) else t:SetTexCoord(1, 0.5, 0, 1) end
			q[i] = t
		end
		return q
	end
	f.fondo, f.emblema, f.borde = capa("BACKGROUND"), capa("BORDER"), capa("ARTWORK")
	f.icono = f:CreateTexture(nil, "OVERLAY")
	f.icono:SetAllPoints()
	f.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.icono:SetTexture("Interface\\Icons\\INV_Shirt_GuildTabard_01")
	local function poner(q, arriba, abajo)
		q[1]:SetTexture(arriba) q[2]:SetTexture(arriba)
		q[3]:SetTexture(abajo) q[4]:SetTexture(abajo)
		for i = 1, 4 do U.Mostrar(q[i], arriba ~= nil) end
	end
	function f:Actualizar()
		local fa, fb, ea, eb, ba, bb
		if IsInGuild() and GetGuildTabardFileNames then fa, fb, ea, eb, ba, bb = GetGuildTabardFileNames() end
		if ea then
			self.icono:Hide()
			poner(self.fondo, fa, fb) poner(self.emblema, ea, eb) poner(self.borde, ba, bb)
		else
			poner(self.fondo, nil) poner(self.emblema, nil) poner(self.borde, nil)
			self.icono:Show()
		end
	end
	f:SetScript("OnShow", f.Actualizar)
	f:Actualizar()
	return f
end
