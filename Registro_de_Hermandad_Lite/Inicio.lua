-- Registro de Hermandad Lite: si el completo está activado, la Lite se queda en reposo y solo guarda una copia de tus datos.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames.
local nombre, _, _, activado, _, motivo = GetAddOnInfo("Registro_de_Hermandad")
RegistroHermandadLite = { reposo = nombre and activado and activado ~= 0 and motivo ~= "MISSING" and motivo ~= "DISABLED" and true or false }
if not RegistroHermandadLite.reposo then
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function() RegistroHermandadLiteDatosPuente = RegistroHermandadLiteDatosPuente or {}; RegistroHermandadLiteDatosPuente.usado = time() end)
end
