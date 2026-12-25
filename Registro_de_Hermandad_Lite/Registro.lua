if RegistroHermandadLite.reposo then return end --[[ Registro de Hermandad Lite - la ventana pequeña: mi GP, clasificación, eventos, banda y pujas.
     Mismo libro de GP y mismos mensajes que el completo: se sincroniza con toda la hermandad.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local R, UI = RegistroHermandad, ns.UI
local C, M, GP, E, B = UI.C, R.Miembros, R.GPm, R.Eventos, R.Banda
local MEDIA = "Interface\\AddOns\\Registro_de_Hermandad_Lite\\Media\\"
local V = UI.Window({ name = "RegistroHermandadVentana", title = "Registro", sub = "de Hermandad Lite", logo = MEDIA .. "Logo", w = 720, h = 500, rail = 150,
  saved = function() R.C.lite = R.C.lite or {}; return R.C.lite end, credit = "Lite 1.0.1\nCreado por Don Arequipa\nLíder de la Comunidad Wargames", print = function(t) R.Print(t) end })
-- sin hermandad las páginas se quedan vacías con un aviso
local function page(s)
  local build, show = s.build, s.show
  s.build = function(pg) pg.sin = UI.Text(pg, 14, C.dim); pg.sin:SetPoint("CENTER"); pg.sin:SetText("No estás en una hermandad."); pg.box = CreateFrame("Frame", nil, pg); pg.box:SetAllPoints(); pg.box:SetWidth(pg:GetWidth()); pg.box:SetHeight(pg:GetHeight()); build(pg.box) end
  s.show = function(pg) local ok = R.G and IsInGuild(); UI.Shown(pg.sin, not ok); UI.Shown(pg.box, ok); if ok then show(pg.box) end end
  V:Add(s)
end
local function moves(parent)
  return UI.List(parent, 26, function(r)
    r.ic = UI.Icon(r, 20); r.ic:SetPoint("LEFT", 6, 0); r.d = UI.Line(r, 11, C.dim); r.d:SetPoint("LEFT", 34, 0); r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 116, 0); r.n:SetPoint("RIGHT", -90, 0); r.v = UI.Line(r, 12); r.v:SetPoint("RIGHT", -8, 0)
  end, function(r, x)
    local t = GP.TIPOS[x.k] or GP.TIPOS.premio
    r.ic:SetTexture(t.icono); r.d:SetText(R.FechaCorta(x.t)); r.n:SetText((GP.Anulado(x.id) and "|cff777777(anulado) |r" or "") .. ((x.r and x.r ~= "" and x.k ~= "anula") and x.r or t.nombre) .. "  |cff777d89" .. (x.a or "") .. "|r")
    r.v:SetText(x.k == "decay" and ("-" .. x.v .. "%") or x.k == "anula" and "" or ((x.v or 0) >= 0 and "|cff4cc38a" or "|cffe5484d") .. R.GP(x.v, true) .. "|r")
  end)
end

local looking
page({ key = "gp", order = 1, name = "Mi GP", icon = "Interface\\Icons\\INV_Misc_Coin_02", desc = "Tu saldo, tu puesto y de dónde sale cada punto.",
  build = function(pg)
    local a = UI.Card(pg); a:SetPoint("TOPLEFT", 12, -12); a:SetPoint("RIGHT", -12, 0); a:SetHeight(74)
    pg.v = UI.Line(a, 28, C.gold); pg.v:SetPoint("TOPLEFT", 16, -12); pg.s = UI.Line(a, 11, C.dim); pg.s:SetPoint("TOPLEFT", 16, -48)
    pg.back = UI.Button(a, "Ver el mío", 90, 26, "soft", function() looking = nil; V:Refresh() end); pg.back:SetPoint("RIGHT", -12, 0)
    pg.list = moves(pg); pg.list:SetPoint("TOPLEFT", 12, -94); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    pg.none = UI.Text(pg, 12, C.dim); pg.none:SetPoint("CENTER"); pg.none:SetText("Sin movimientos todavía.")
    UI.Button(pg, "Sincronizar", 110, 28, "soft", function() R.Red.Sincronizar(true); V:Toast("Pidiendo el libro a la hermandad...") end):SetPoint("BOTTOMRIGHT", -12, 12)
  end,
  show = function(pg)
    local n = looking or R.Yo(); local at, s, t = GP.Asistencia(n, 30); local p = GP.Puesto(n)
    pg.v:SetText((looking and M.Color(n) .. "  " or "") .. R.GP(GP.Saldo(n)))
    pg.s:SetText((p and "Puesto " .. p .. " de " .. #GP.Ranking() or "Sin puesto") .. " · ganados " .. R.Numero(GP.Ganado(n)) .. " · gastados " .. R.Numero(GP.Gastado(n)) .. (at and (" · asistencia %d%% (%d de %d)"):format(at, s, t) or ""))
    UI.Shown(pg.back, looking); local l = GP.Movimientos(n, nil, 300); pg.list:SetData(l); UI.Shown(pg.none, #l == 0)
  end })

page({ key = "ranking", order = 2, name = "Clasificación", icon = "Interface\\Icons\\Achievement_Arena_2v2_7", desc = "El GP de todos. Clic en alguien: su historial.",
  build = function(pg)
    pg.list = UI.List(pg, 26, function(r)
      r.p = UI.Line(r, 12, C.dim); r.p:SetPoint("LEFT", 10, 0); r.n = UI.Line(r, 13); r.n:SetPoint("LEFT", 46, 0); r.on = UI.Line(r, 11, C.dim); r.on:SetPoint("LEFT", 220, 0); r.v = UI.Line(r, 13, C.gold); r.v:SetPoint("RIGHT", -10, 0)
      r:SetScript("OnClick", function(s) looking = s.item.nombre; V:Open("gp") end)
    end, function(r, x) local m = M.porNombre[x.nombre]; r.p:SetText(r.index); r.n:SetText(M.Color(x.nombre)); r.on:SetText(m and (m.online and "|cff4cc38aconectado|r" or R.Hace(M.Visto(x.nombre))) or "ya no está"); r.v:SetText(R.GP(x.gp)); r:Select(x.nombre == R.Yo()) end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52); pg.t = UI.Line(pg, 11, C.dim); pg.t:SetPoint("BOTTOMLEFT", 16, 20)
    pg.give = UI.Button(pg, "Dar o quitar GP", 140, 28, "main", function()
      UI.Ask("¿A quién? Nombres separados por comas, o «banda»", "banda", function(who)
        local l = {}; who = R.Limpio(who); if who:lower() == "banda" then l = B.NombresBanda() else for n in who:gmatch("[^,%s]+") do l[#l + 1] = n end end
        if #l == 0 then return end
        R.Despues(0.1, function() UI.Ask("Cantidad y motivo, por ejemplo: 20 ayuda con frascos (negativa para quitar)", "10 ", function(t)
          local v, why = t:match("^%s*([%-%+]?%d+)%s*(.*)$"); v = tonumber((v or ""):gsub("%+", "") .. "")
          if v and v ~= 0 then GP.Dar(l, v, v > 0 and "premio" or "multa", why); V:Toast(R.GP(v, true) .. " a " .. #l .. ".") else V:Toast("Escribe primero la cantidad.") end
        end) end)
      end)
    end); pg.give:SetPoint("BOTTOMRIGHT", -12, 12)
  end, show = function(pg) local l = GP.Ranking(); pg.list:SetData(l); pg.t:SetText(#l .. " miembros · " .. R.GP(GP.Total()) .. " en total"); UI.Shown(pg.give, M.SoyOficial()) end })

page({ key = "eventos", order = 3, name = "Eventos", icon = "Interface\\Icons\\INV_Misc_Note_02", desc = "Apúntate a lo que organiza tu hermandad.",
  badge = function() if not R.G then return end local n = 0; for _, e in ipairs(E.Lista()) do if not E.Mio(e.id) then n = n + 1 end end return n > 0 and n or nil end,
  build = function(pg)
    pg.list = UI.List(pg, 56, function(r)
      r.ic = UI.Icon(r, 36); r.ic:SetPoint("LEFT", 8, 0); r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 54, -9); r.n:SetPoint("RIGHT", -130, 0); r.s = UI.Line(r, 11, C.dim); r.s:SetPoint("TOPLEFT", 54, -30); r.s:SetPoint("RIGHT", -130, 0)
      r.b = UI.Button(r, "", 112, 28, "main", function(b)
        local e, items = r.item, { { text = "¿Vas?", title = true } }
        for _, k in ipairs({ { "tanque", "Voy de tanque" }, { "sanador", "Voy de sanador" }, { "dps", "Voy de daño" } }) do items[#items + 1] = { text = k[2], icon = E.ROLES[k[1]].icono, func = function() E.Apuntarme(e.id, "si", k[1]) end } end
        local my = E.Mio(e.id)
        for _, k in ipairs({ "tarde", "quiza", "no" }) do items[#items + 1] = { text = E.ESTADOS[k].nombre, func = function() E.Apuntarme(e.id, k, my and my.r) end } end
        UI.Menu(b, items)
      end); r.b:SetPoint("RIGHT", -8, 0)
      r.enter = function(s) local e = s.item; GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:AddLine(e.titulo, 1, 0.85, 0.45); if (e.nota or "") ~= "" then GameTooltip:AddLine(e.nota, 1, 1, 1, true) end for n, a in pairs(E.Apuntados(e.id)) do GameTooltip:AddDoubleLine(M.Color(n), (E.ESTADOS[a.e] or {}).nombre or "?") end GameTooltip:Show() end
    end, function(r, e)
      local c, my = E.Cuenta(e.id), E.Mio(e.id)
      r.ic:SetTexture((E.TIPOS[e.tipo] or E.TIPOS.otro).icono); r.n:SetText(e.titulo); r.s:SetText(("%s · van %d (%d T, %d S, %d D) · %s"):format(R.Fecha(e.t, true), c.si + c.tarde, c.tanque, c.sanador, c.dps, R.GP(e.gp or 0)))
      r.b:SetText(my and (E.ESTADOS[my.e] or {}).nombre or "Apuntarme"); r.b:SetStyle(my and "soft" or "main")
    end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52); pg.none = UI.Text(pg, 12, C.dim); pg.none:SetPoint("CENTER"); pg.none:SetText("No hay eventos a la vista.")
    pg.new = UI.Button(pg, "Nuevo evento", 130, 28, "main", function() UI.Ask("Título", "", function(t) if R.Limpio(t) == "" then return end R.Despues(0.1, function() UI.Ask("¿Cuándo? hoy 21:30, mañana 20:00 o 25/12 21:30", "hoy 21:30", function(f) local x = R.LeerFecha(f); if x then E.Guardar({ titulo = t, t = x, tipo = "banda", nota = "" }) else V:Toast("No entiendo la fecha.") end end) end) end) end); pg.new:SetPoint("BOTTOMRIGHT", -12, 12)
  end, show = function(pg) local l = E.Lista(); pg.list:SetData(l); UI.Shown(pg.none, #l == 0); UI.Shown(pg.new, M.SoyOficial()) end })

page({ key = "banda", order = 4, name = "Banda", icon = "Interface\\Icons\\Achievement_Boss_LichKing", desc = "Los oficiales empiezan la banda y el GP de cada jefe se paga solo.",
  build = function(pg)
    local a = UI.Card(pg); a:SetPoint("TOPLEFT", 12, -12); a:SetPoint("RIGHT", -12, 0); a:SetHeight(108); pg.t = UI.Line(a, 16, C.gold); pg.t:SetPoint("TOPLEFT", 14, -14); pg.t:SetPoint("RIGHT", -12, 0); pg.s = UI.Line(a, 11, C.dim); pg.s:SetPoint("TOPLEFT", 14, -40); pg.s:SetPoint("RIGHT", -12, 0)
    pg.go = UI.Button(a, "Empezar banda", 130, 28, "main", function() UI.Ask("Nombre de la banda", GetRealZoneText() or "", function(t) B.Iniciar(t) end) end); pg.go:SetPoint("BOTTOMLEFT", 12, 12)
    pg.p = UI.Button(a, "Pagar puntualidad", 140, 28, "soft", function() B.Puntualidad() end); pg.p:SetPoint("BOTTOMLEFT", 12, 12); pg.f = UI.Button(a, "Terminar y pagar", 130, 28, "main", function() UI.Confirm("¿Terminar y pagar el bonus a los presentes?", function() B.Terminar(true) end) end); pg.f:SetPoint("LEFT", pg.p, "RIGHT", 6, 0); pg.x = UI.Button(a, "Terminar sin bonus", 130, 28, "ghost", function() B.Terminar(false) end); pg.x:SetPoint("LEFT", pg.f, "RIGHT", 6, 0)
    pg.sub = UI.Button(pg, "Subastar un objeto", 160, 28, "main", function()
      local items = { { text = "Objetos del botín", title = true } }
      for i = 1, GetNumLootItems() or 0 do local l = GetLootSlotLink(i); if l and l:find("|Hitem:") then items[#items + 1] = { text = l, func = function() B.Subasta.Iniciar(l) end } end end
      for bag = 0, 4 do for s = 1, GetContainerNumSlots(bag) do local l = GetContainerItemLink(bag, s); local q = l and select(3, GetItemInfo(l)); if q and q >= 4 and #items < 24 and not (GetContainerItemInfo and select(5, GetContainerItemInfo(bag, s))) then items[#items + 1] = { text = l, func = function() B.Subasta.Iniciar(l) end } end end end
      if #items == 1 then V:Toast("Abre el botín o lleva el objeto épico en las bolsas.") else UI.Menu(pg.sub, items) end
    end); pg.sub:SetPoint("BOTTOMRIGHT", -12, 12); UI.Tip(pg.sub, "Subastar por GP", "Elige uno del botín abierto o de tus bolsas. El mínimo, el tiempo y si es secreta los ponen las reglas de la hermandad.")
    pg.list = UI.List(pg, 26, function(r) r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 10, 0); r.v = UI.Line(r, 12, C.dim); r.v:SetPoint("RIGHT", -10, 0); r:SetScript("OnClick", function(s) if s.item.pay and M.SoyOficial() then B.PagarJefe(s.item.pay) end end) end, function(r, x) r.n:SetText(x.a); r.v:SetText(x.b) end)
    pg.list:SetPoint("TOPLEFT", 12, -128); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
  end,
  show = function(pg)
    local s, of, rg, rows = B.Sesion(), M.SoyOficial(), R.G.reglas, {}
    pg.t:SetText(s and s.nombre .. " · desde las " .. date("%H:%M", s.inicio) or "Sin banda en marcha"); pg.s:SetText(("Cada jefe %d GP · puntualidad %d · terminarla %d"):format(rg.jefe, rg.puntual, rg.completa) .. (of and "" or " · la lleva un oficial"))
    UI.Shown(pg.go, of and not s); UI.Shown(pg.p, of and s); UI.Shown(pg.f, of and s); UI.Shown(pg.x, of and s); UI.Shown(pg.sub, of); if s then pg.p:SetOn(not s.puntual) end
    if s then for _, x in ipairs(s.jefes) do rows[#rows + 1] = { a = x.nombre .. "  |cff777d89" .. date("%H:%M", x.t) .. "|r", b = x.pagado and "|cff4cc38apagado|r" or "clic: pagar", pay = not x.pagado and x.nombre or nil } end end
    for _, x in ipairs(R.G.sesiones) do rows[#rows + 1] = { a = "|cff9097a3" .. R.Fecha(x.inicio) .. "|r  " .. x.nombre, b = #x.jefes .. " jefes" } end
    pg.list:SetData(rows)
  end })

page({ key = "ajustes", order = 5, name = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01", desc = "Lo justo.", build = function(pg)
  local y, LT = -14, ns.Letra
  local function sw(t, get, set) local r = UI.SwitchRow(pg, t, nil, get, set); r:SetPoint("TOPLEFT", 12, y); r:SetWidth(400); y = y - 32 end
  local function row(t, w) local l = UI.Line(pg, 12); l:SetPoint("TOPLEFT", 20, y - 6); l:SetText(t); w:SetPoint("TOPLEFT", 240, y); y = y - 34 end
  sw("Botón en el minimapa", function() return not R.C.minimapa.oculto end, function(v) R.C.minimapa.oculto = not v; R.LiteMini:Apply() end)
  sw("Sonidos", function() return R.C.sonidos end, function(v) R.C.sonidos = v end); sw("Avisos de eventos", function() return R.C.avisoEventos end, function(v) R.C.avisoEventos = v end); sw("Abrir la ventana de pujas sola", function() return R.C.subastaPopup end, function(v) R.C.subastaPopup = v end)
  row("Letra", UI.Choice(pg, 170, function() return LT.FontList() end, function() return R.C.letra and R.C.letra.font or "" end, function(v) LT:Set("font", v) end)); row("Tamaño de letra", UI.Slider(pg, 170, 0.8, 1.3, 0.05, function() return R.C.letra and R.C.letra.letra or 1 end, function(v) LT:Set("letra", v) end))
  local t = UI.Text(pg, 11, C.dim); t:SetPoint("TOPLEFT", 20, y - 10); t:SetWidth(500); t:SetText("El completo añade la tienda, el registro de cambios, profesiones, reclutamiento, reglas y gestión de miembros. Si lo activas, la Lite se aparta sola y compartes los datos.")
end, show = function() end })

-- Pujas
local S
local function bidFrame()
  S = CreateFrame("Frame", "RegistroLiteSubasta", UIParent); S:SetWidth(340); S:SetHeight(170); S:SetPoint("TOP", 0, -150); S:SetFrameStrata("DIALOG"); S:EnableMouse(true); S:SetMovable(true); S:SetClampedToScreen(true); S:RegisterForDrag("LeftButton"); S:SetScript("OnDragStart", S.StartMoving); S:SetScript("OnDragStop", S.StopMovingOrSizing)
  S.bg = UI.Tex(S, "BACKGROUND", C.bg, 0.97); S.bg:SetAllPoints(); UI.Border(S, C.accent)
  S.ic = UI.Icon(S, 38); S.ic:SetPoint("TOPLEFT", 12, -12); S.n = UI.Line(S, 13); S.n:SetPoint("TOPLEFT", 60, -14); S.n:SetPoint("RIGHT", -30, 0); S.i = UI.Line(S, 11, C.dim); S.i:SetPoint("TOPLEFT", 60, -34); S.i:SetPoint("RIGHT", -10, 0)
  local x = UI.Button(S, "x", 20, 20, "ghost", function() S:Hide() end); x:SetPoint("TOPRIGHT", -5, -5)
  S.bar = UI.Tex(S, "ARTWORK", C.accent); S.bar:SetHeight(6); S.bar:SetPoint("TOPLEFT", 12, -58); S.top = UI.Line(S, 12); S.top:SetPoint("TOPLEFT", 12, -72); S.top:SetPoint("RIGHT", -12, 0)
  S.e = UI.Edit(S, 100, 28, "Tu puja", nil, function() S.go:Click() end); S.e:SetPoint("TOPLEFT", 12, -94); S.val = S.e.edit or S.e
  local function set(v) S.e:Put(tostring(v)) end
  S.min = UI.Button(S, "Mínimo", 64, 28, "soft", function() local s = S.sub; set((s.ciega or not s.top) and s.min or math.max(s.min, s.top.v + 1)) end); S.min:SetPoint("LEFT", S.e, "RIGHT", 6, 0)
  S.go = UI.Button(S, "Pujar", 90, 28, "main", function() local v = tonumber((S.val:GetText():gsub("%D", ""))); if v and v > 0 then B.Subasta.MiPuja(v); S.m:SetText("Enviando...") end end); S.go:SetPoint("TOPRIGHT", -12, -94)
  S.m = UI.Line(S, 11, C.dim); S.m:SetPoint("BOTTOMLEFT", 12, 18); S.m:SetPoint("RIGHT", -190, 0); S.ok = UI.Button(S, "Adjudicar", 86, 24, "main", function() B.Subasta.Terminar(false) end); S.ok:SetPoint("BOTTOMRIGHT", -12, 10); S.no = UI.Button(S, "Cancelar", 80, 24, "danger", function() B.Subasta.Terminar(true) end); S.no:SetPoint("RIGHT", S.ok, "LEFT", -4, 0)
  S:SetScript("OnUpdate", function(f) local s = f.sub; if s and not s.terminada then f.bar:SetWidth(math.max(1, 316 * math.max(0, math.min(1, (s.fin - GetTime()) / math.max(1, s.dur))))) end end)
end
R.On("RH_SUBASTA", function(_, s)
  if not s then if S then S:Hide() end return end
  if not R.C.subastaPopup and not s.mia then return end
  if not S then bidFrame() end
  local new = S.sub ~= s; S.sub = s
  S.ic:SetTexture(select(10, GetItemInfo(s.link)) or "Interface\\Icons\\INV_Misc_QuestionMark"); S.n:SetText(s.link); S.i:SetText(("Mínimo %d · tienes %s · %s"):format(s.min, R.GP(GP.Saldo(R.Yo())), s.ciega and "pujas secretas" or "a la vista"))
  local on, own = not s.terminada, s.mia and not s.terminada
  UI.Shown(S.bar, on); UI.Shown(S.e, on); UI.Shown(S.min, on); UI.Shown(S.go, on); UI.Shown(S.ok, own); UI.Shown(S.no, own)
  if s.terminada then S.top:SetText(s.cancelada and "Subasta cancelada" or s.ganador and ("Gana " .. M.Color(s.ganador.n) .. " por " .. R.GP(s.ganador.v)) or "Nadie pujó")
  elseif s.ciega then S.top:SetText(s.mia and (R.Contar(s.pujas) .. " pujas recibidas") or s.miPuja and ("Tu puja: " .. R.GP(s.miPuja)) or "Nadie ve las pujas de los demás")
  else S.top:SetText(s.top and ("Va ganando " .. M.Color(s.top.n) .. " con " .. R.GP(s.top.v)) or "Sin pujas todavía") end
  if new then S.e:Put(tostring(s.min)); S.m:SetText("") end
  S:Show()
end)
R.On("RH_SUBASTA_RESP", function(_, ok, t) if S then S.m:SetText((ok and "|cff4cc38a" or "|cffe5484d") .. (t or "") .. "|r") end end)

local function refresh() if V:IsOpen() then V:Refresh() end end
R.On("RH_CAMBIO", refresh); R.On("RH_HERMANDAD", refresh)
R.On("RH_MI_GP", function(_, v, x) R.Print("|cfff2d488" .. R.GP(v, true) .. "|r" .. (x and x.r and x.r ~= "" and (" · " .. x.r) or "")) end)
R.On("RH_CARGADO", function()
  R.LiteMini = UI.MinimapButton({ name = "RegistroHermandadMinimapa", texture = MEDIA .. "Emblema",
    saved = function() return setmetatable({}, { __index = function(_, k) return R.C.minimapa[k == "angle" and "angulo" or "oculto"] end, __newindex = function(_, k, v) R.C.minimapa[k == "angle" and "angulo" or "oculto"] = v end }) end,
    onClick = function(_, m) if m == "RightButton" then V:Open("eventos") else V:Toggle() end end, tip = { "Registro de Hermandad Lite", "Clic: abrir", "Clic derecho: eventos", "Arrastra para moverlo" } })
  ns.Letra:Init(function() R.C.letra = R.C.letra or {}; return R.C.letra end); ns.Letra:Add("RegistroHermandadVentana")
  SLASH_REGISTROHERMANDAD1, SLASH_REGISTROHERMANDAD2 = "/rh", "/registro"
  SlashCmdList.REGISTROHERMANDAD = function(t) t = R.Limpio(t):lower(); if t == "" then V:Toggle() else V:Open(t) end end
  SLASH_REGISTROHERMANDADGP1 = "/gp"
  SlashCmdList.REGISTROHERMANDADGP = function(t) if not R.G then R.Print("no estás en una hermandad.") return end t = R.Limpio(t); t = t ~= "" and (t:sub(1, 1):upper() .. t:sub(2):lower()) or R.Yo(); R.Print(M.Color(t) .. " tiene |cfff2d488" .. R.GP(GP.Saldo(t)) .. "|r.") end
end)
