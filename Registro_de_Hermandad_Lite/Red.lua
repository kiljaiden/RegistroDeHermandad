if RegistroHermandadLite.reposo then return end -- Registro de Hermandad — red: mensajes entre miembros, cola con límite de velocidad y sincronización
local R = RegistroHermandad
local M = R.Miembros
local N = {}
R.Red = N

N.PREFIJO = "RHG2"
local SR, SC = "\030", "\031"   -- separadores de campo y de lista

-------------------------------------------------------------------- serializar registros planos
-- valores: s=texto, n=número, b=sí/no, l=lista de textos
function N.Codificar(t)
	local partes = {}
	for k, v in pairs(t) do
		local tv = type(v)
		if tv == "string" then partes[#partes + 1] = k .. SR .. "s" .. v
		elseif tv == "number" then partes[#partes + 1] = k .. SR .. "n" .. v
		elseif tv == "boolean" then partes[#partes + 1] = k .. SR .. "b" .. (v and "1" or "0")
		elseif tv == "table" and #v > 0 then partes[#partes + 1] = k .. SR .. "l" .. table.concat(v, SC)
		end
	end
	return table.concat(partes, SR)
end
function N.Decodificar(s)
	local t, campos = {}, {}
	for campo in (s .. SR):gmatch("(.-)" .. SR) do campos[#campos + 1] = campo end
	for i = 1, #campos - 1, 2 do
		local k, v = campos[i], campos[i + 1]
		local tipo, val = v:sub(1, 1), v:sub(2)
		if tipo == "s" then t[k] = val
		elseif tipo == "n" then t[k] = tonumber(val)
		elseif tipo == "b" then t[k] = val == "1"
		elseif tipo == "l" then
			local l = {}
			for x in (val .. SC):gmatch("(.-)" .. SC) do l[#l + 1] = x end
			t[k] = l
		end
	end
	return t
end

-------------------------------------------------------------------- cola de salida (~700 letras por segundo)
local cola = {}
local saldo, MAX = 700, 700
local envio = CreateFrame("Frame")
envio:Hide()
envio:SetScript("OnUpdate", function(self, dt)
	saldo = math.min(MAX, saldo + dt * 700)
	while cola[1] and saldo >= #cola[1].msg do
		local m = table.remove(cola, 1)
		saldo = saldo - #m.msg - 20
		SendAddonMessage(N.PREFIJO, m.msg, m.canal, m.destino)
	end
	if not cola[1] then self:Hide() end
end)
function N.Enviar(tipo, datos, canal, destino)
	if canal == "GUILD" and not IsInGuild() then return end
	if canal == "RAID" and GetNumRaidMembers() == 0 then
		if GetNumPartyMembers() == 0 then return end
		canal = "PARTY"
	end
	local msg = tipo .. "\t" .. (type(datos) == "table" and N.Codificar(datos) or tostring(datos or ""))
	if #msg > 250 then
		R.Print("|cffe5484dmensaje demasiado largo, no se envió (" .. tipo .. ").|r")
		return
	end
	cola[#cola + 1] = { msg = msg, canal = canal or "GUILD", destino = destino }
	envio:Show()
end
function N.Pendientes() return #cola end

-------------------------------------------------------------------- tipos de registro
-- cada módulo registra cómo aplicar lo que llega y cómo mandar lo suyo en una sincronización
N.tipos = {}
function N.Tipo(letra, def) N.tipos[letra] = def end

function N.EnviarAsiento(x)
	local c = R.Copiar(x)
	if c.r and #N.Codificar(c) > 235 then c.r = c.r:sub(1, 30) end
	N.Enviar("T", c, "GUILD")
end
N.Tipo("T", {
	aplicar = function(x) return R.GPm.Recibir(x) end,
	todo = function(desde, enviar)
		for _, x in pairs(R.G.libro) do if (x.t or 0) >= desde then enviar("T", x) end end
	end,
})

-------------------------------------------------------------------- recepción
local respondiendo = {}   -- solicitante -> tarea de respuesta pendiente
local function responder(quien, desde)
	if respondiendo[quien] then return end
	respondiendo[quien] = R.Despues(2 + math.random() * 6, function()
		respondiendo[quien] = nil
		if not R.G then return end
		N.Enviar("A", quien, "GUILD")
		for letra, def in pairs(N.tipos) do
			if def.todo then def.todo(desde, function(l, rec) N.Enviar(l, rec, "GUILD") end) end
		end
	end)
end

R.On("CHAT_MSG_ADDON", function(_, prefijo, msg, canal, quien)
	if prefijo ~= N.PREFIJO or not msg then return end
	quien = R.Corto(quien)
	if quien == R.Yo() then return end
	local tipo, resto = msg:match("^(%a)\t(.*)$")
	if not tipo then return end
	if tipo == "Q" then
		if R.G and canal == "GUILD" then responder(quien, tonumber(resto) or 0) end
		return
	elseif tipo == "A" then
		-- otro ya está respondiendo a ese solicitante: no repetimos
		if respondiendo[resto] then R.Cancelar(respondiendo[resto]) respondiendo[resto] = nil end
		if resto == R.Yo() and R.G then R.G.ultimaSync = time() end
		return
	end
	local def = N.tipos[tipo]
	if not def then return end
	if def.requiereHermandad ~= false and not R.G then return end
	local datos = def.crudo and resto or N.Decodificar(resto)
	local ok, err = pcall(def.aplicar, datos, quien, canal)
	if not ok then geterrorhandler()(err) end
end)

-------------------------------------------------------------------- sincronización
function N.Sincronizar(todo)
	if not R.G or not IsInGuild() then return end
	local desde = todo and 0 or math.max(0, (R.G.ultimaSync or 0) - 86400)
	N.Enviar("Q", tostring(desde), "GUILD")
	R.G.ultimaSync = time()
end
R.On("RH_HERMANDAD", function()
	R.Despues(10, function() N.Sincronizar(false) end)
end)
