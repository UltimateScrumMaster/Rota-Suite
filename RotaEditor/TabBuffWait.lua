-- RotaEditor/TabBuffWait.lua — Pestana "Esperar buffs" (RotaCore/BuffWait.lua)
--
-- Antes de un cooldown largo que copia el poder de ataque al usarlo (hoy: la Gargola del DK Unholy), esperar unos
-- segundos un buff elegido: por nombre, por ID o varios IDs, de la tabla propia o de los buffs que tenes ahora.
local RotaEditor = _G.RotaEditor or {}
_G.RotaEditor = RotaEditor
local RotaCore = _G.RotaCore

local TabBuffWait = { container = nil }
RotaEditor.TabBuffWait = TabBuffWait

local function BW() return RotaCore and RotaCore.BuffWait end

function TabBuffWait:Init(parent)
    local c = _G.CreateFrame("Frame", "RotaEditorTabBuffWaitFrame", parent)
    c:SetAllPoints(parent)
    self.container = c

    local help = RotaEditor.CreateHelp(c, "Antes de un cooldown largo que copia tu poder de ataque al usarlo (hoy: la "
        .. "Gárgola del DK Unholy), el addon puede esperar unos segundos a que aparezca un buff tuyo. Si el buff ya "
        .. "está, lo usa ya; si no puede llegar a tiempo o pasa el máximo, lo usa igual. Si no reconoce el buff, no "
        .. "espera. Mientras espera, el icono grande muestra el cooldown con la espiral.", 700)
    help:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -6)

    self.buildLabel = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.buildLabel:SetFontObject(GameFontNormal)
    self.buildLabel:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -10)

    self.waitCb = RotaEditor.CreateCheck(c, "Esperar un buff antes del cooldown largo (en esta build)",
        function() return BW() and BW():Config().on end,
        function(v) if BW() then BW():SetEnabled(v) end end)
    self.waitCb:SetPoint("TOPLEFT", self.buildLabel, "BOTTOMLEFT", 0, -6)

    local maxLabel, maxDD = RotaEditor.CreateDropDown(c, "RotaEditorBuffWaitMax", "Espera máxima:", {
        { text = "3 segundos", value = 3 }, { text = "5 segundos (recomendado)", value = 5 },
        { text = "8 segundos", value = 8 }, { text = "10 segundos", value = 10 },
    }, function() return BW() and BW():Config().max or 5 end,
        function(v) if BW() then BW():SetMax(v) end end, 180)
    maxLabel:SetPoint("TOPLEFT", self.waitCb, "BOTTOMLEFT", 0, -14)
    self.maxDropDown = maxDD

    local listLabel = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    listLabel:SetFontObject(GameFontNormal)
    listLabel:SetText("Buffs a esperar, separados por punto y coma: un nombre, o uno o más IDs separados por coma")
    listLabel:SetPoint("TOPLEFT", maxLabel, "BOTTOMLEFT", 0, -18)

    local edit = RotaEditor.CreateStyledEditBox(c, 700, 24, "")
    edit:SetPoint("TOPLEFT", listLabel, "BOTTOMLEFT", 0, -6)
    local function Save()
        if BW() then BW():SetText(edit:GetText()) end
        self:Refresh()
    end
    edit:SetScript("OnEnterPressed", function(eb) Save(); eb:ClearFocus() end)
    edit:SetScript("OnEditFocusLost", Save)
    edit:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
    self.edit = edit

    self.status = RotaEditor.CreateHelp(c, "", 700)
    self.status:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -6)

    local function Add(text)
        if BW() then BW():Add(text) end
        self:Refresh()
    end
    self.Add = Add
    local known = {}
    for _, k in ipairs((BW() and BW().KNOWN) or {}) do known[#known + 1] = { text = k.label, value = k.text } end
    local knownLabel, knownDD = RotaEditor.CreateDropDown(c, "RotaEditorBuffWaitKnown", "Agregar de la tabla:", known,
        nil, Add, 300)
    knownLabel:SetPoint("TOPLEFT", self.status, "BOTTOMLEFT", 0, -16)
    self.knownDropDown = knownDD

    -- Los buffs que tenes ahora: la lista se arma al abrir el desplegable
    local curLabel, curDD = RotaEditor.CreateDropDown(c, "RotaEditorBuffWaitCurrent", "Agregar de mis buffs actuales:",
        function()
            local out = {}
            for _, b in ipairs(BW() and BW().Current() or {}) do
                out[#out + 1] = { text = b.id and (b.name .. " (" .. b.id .. ")") or b.name, value = b.name }
            end
            return out
        end, nil, Add, 260)
    curLabel:SetPoint("TOPLEFT", knownLabel, "BOTTOMLEFT", 0, -20)
    self.currentDropDown = curDD

    local idHelp = RotaEditor.CreateHelp(c, "Los IDs de los buffs se buscan en db.whitemane.gg (Frostmourne > Spells). "
        .. "El tiempo mínimo entre activaciones de cada buff se aprende solo, mirando cuándo aparece.", 700)
    idHelp:SetPoint("TOPLEFT", curLabel, "BOTTOMLEFT", 0, -18)
    self:Refresh()
end

function TabBuffWait:Refresh()
    local bw = BW()
    if not (self.container and bw) then return end
    local ir = RotaCore.Profiles and RotaCore.Profiles:GetActiveProfile()
    self.buildLabel:SetText("|cFFFFFF00Build:|r " .. tostring(ir and ir.meta and ir.meta.name or "ninguna")
        .. "  |cFFAAAAAA(cada build guarda su propia lista)|r")
    self.waitCb.Refresh()
    self.maxDropDown.Refresh()
    if not (self.edit.HasFocus and self.edit:HasFocus()) then self.edit:SetText(bw:Config().text or "") end
    local n, active, now = #bw.entries, 0, (_G.GetTime and _G.GetTime()) or 0
    for _, e in ipairs(bw.entries) do if (e.expires or 0) > now then active = active + 1 end end
    self.status:SetText(n == 0 and "|cFFAAAAAANo hay buffs en la lista: el addon no espera.|r"
        or string.format("|cFFAAAAAA%d en la lista, %d activos ahora.|r", n, active))
end

return TabBuffWait
