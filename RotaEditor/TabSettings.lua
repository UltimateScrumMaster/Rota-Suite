-- RotaEditor/TabSettings.lua — Pestana "Ajustes": lo que cambia lo que sugiere la rotacion, fuera de las reglas
--
-- Burst AUTO con cooldown a mano, pedir pociones / guantes / racial, buffs equivalentes, glifos de la build y la
-- rotacion vieja (v1), Chaman Mejora (weaving, latencia, panel de golpes, doble Flametongue) y panel de DoTs. Antes en
-- Opciones; Opciones quedo para el addon en si.
local RotaEditor = _G.RotaEditor or {}
_G.RotaEditor = RotaEditor
local RotaCore = _G.RotaCore

local TabSettings = { container = nil }
RotaEditor.TabSettings = TabSettings

local function Settings()
    _G.RotaCoreDB = _G.RotaCoreDB or {}
    _G.RotaCoreDB.settings = _G.RotaCoreDB.settings or {}
    return _G.RotaCoreDB.settings
end

local function ActiveProfile()
    return RotaCore and RotaCore.Profiles and RotaCore.Profiles:GetActiveProfile()
end

-- Id de la build activa si tiene version vieja (v1); la v1 de un preset migrado cuenta como el preset nuevo
local function ActiveMigratedId()
    local ir = ActiveProfile()
    local id = ir and ir.meta and (ir.meta.v1Of or ir.meta.id)
    local p = id and RotaCore.Profiles.presets[id]
    return (p and p.meta and p.meta.v1) and id or nil
end

local function RefreshBlocked()
    if RotaCore.State and RotaCore.State.RefreshBlocked then RotaCore.State:RefreshBlocked(ActiveProfile()) end
end

local function Tooltip(frame, title, lines)
    frame:SetScript("OnEnter", function(f)
        if not _G.GameTooltip then return end
        _G.GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
        _G.GameTooltip:AddLine(title, 1, 1, 0)
        for _, l in ipairs(lines) do _G.GameTooltip:AddLine(l, 1, 1, 1, true) end
        _G.GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
end

function TabSettings:Init(parent)
    local c = _G.CreateFrame("Frame", "RotaEditorTabSettingsFrame", parent)
    c:SetAllPoints(parent)
    self.container = c
    local Check, Help = RotaEditor.CreateCheck, RotaEditor.CreateHelp

    local intro = Help(c, "Cambian lo que te sugiere la rotación, para todas las builds de este personaje (los glifos "
        .. "y la rotación vieja, para la build activa). Las reglas se cambian en Reglas y Código.", 700)
    intro:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -6)

    local function Header(text, rel, y)
        local fs = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetFontObject(GameFontNormal)
        fs:SetText("|cFFFFFF00" .. text .. "|r")
        fs:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", 0, y)
        return fs
    end
    local function Below(ctrl, rel, y) ctrl:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", 0, y or -2) end

    -- Cooldowns largos
    local hCd = Header("Cooldowns largos", intro, -12)
    self.cascadeCb = Check(c, "En Burst AUTO: si uso un cooldown a mano contra un enemigo común, sugerir los demás",
        function() return Settings().burstCascade == true end,
        function(v) Settings().burstCascade = v end)
    Below(self.cascadeCb, hCd, -4)

    -- Pedir objetos y racial (State.blocked)
    local hUse = Header("Qué puede pedir", self.cascadeCb, -10)
    local function UseCheck(text, key)
        return Check(c, text, function() return Settings()[key] ~= false end,
            function(v) Settings()[key] = v; RefreshBlocked() end)
    end
    self.potionCb = UseCheck("Pedir pociones", "usePotions")
    Below(self.potionCb, hUse, -4)
    self.glovesCb = UseCheck("Pedir guantes de ingeniería", "useGloves")
    Below(self.glovesCb, self.potionCb)
    self.racialCb = UseCheck("Pedir racial (la ofensiva que tengas en el libro de hechizos)", "useRacial")
    Below(self.racialCb, self.glovesCb)
    self.equivCb = Check(c, "Aceptar buffs de maná o defensa en lugar del de daño",
        function() return Settings().acceptEquivBuffs == true end,
        function(v) Settings().acceptEquivBuffs = v end)
    Below(self.equivCb, self.racialCb)
    Tooltip(self.equivCb, "Buffs equivalentes", {
        "Marcada: si tienes puesto uno de estos, no te pide el de daño.",
        "Chamán: Water Shield o tu Earth Shield en vez de Lightning Shield.",
        "Paladín: Seal of Wisdom o Seal of Light en vez del sello de daño.",
        "Cazador: Aspect of the Viper puesto no se cambia a Dragonhawk.",
        "Desmarcada (recomendado para hacer daño): siempre te pide el de daño.",
    })

    -- Build activa: rotacion vieja y glifos
    local hBuild = Header("Build activa", self.equivCb, -10)
    self.useV1Cb = Check(c, "Usar la rotación vieja (v1) en esta build",
        function()
            local id = ActiveMigratedId()
            return id ~= nil and Settings().useV1 ~= nil and Settings().useV1[id] == true
        end,
        function(v)
            local id = ActiveMigratedId()
            if not id then return end
            Settings().useV1 = Settings().useV1 or {}
            Settings().useV1[id] = v or nil
            RotaCore.Profiles:SetActiveProfile(id)
        end)
    Below(self.useV1Cb, hBuild, -4)

    -- Chaman Mejora: columna de la derecha, al lado de "Build activa"
    local hSha = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    hSha:SetFontObject(GameFontNormal)
    hSha:SetText("|cFFFFFF00Chamán Mejora|r")
    hSha:SetPoint("TOPLEFT", hBuild, "TOPLEFT", 380, 0)
    self.weaveCb = Check(c, "Lightning weaving (3-4 Maelstrom entre golpes)",
        function() return Settings().lightningWeave ~= false end,
        function(v) Settings().lightningWeave = v end)
    Below(self.weaveCb, hSha, -4)
    Tooltip(self.weaveCb, "Lightning weaving", {
        "Marcada: con 3 o 4 cargas de Maelstrom Weapon pide Lightning Bolt (Chain Lightning en AoE)",
        "solo si el casteo termina antes de tu próximo golpe blanco, para no perderlo.",
        "Con 5 cargas lo pide siempre, como antes. Gasta más maná.",
        "Desmarcada: solo con 5 cargas.",
    })
    self.weaveLatCb = Check(c, "Sumar tu latencia al margen del weaving",
        function() return Settings().weaveLatency ~= false end,
        function(v) Settings().weaveLatency = v end)
    Below(self.weaveLatCb, self.weaveCb)
    Tooltip(self.weaveLatCb, "Latencia", {
        "Marcada: al margen de 0.3 s le suma tu latencia (la del juego, en ms).",
        "Pide menos weaves, pero los que pide te dan los tiempos.",
    })
    self.weaveBarCb = Check(c, "Panel de golpes (ventana para castear)",
        function() return Settings().weaveBar ~= false end,
        function(v) Settings().weaveBar = v end)
    Below(self.weaveBarCb, self.weaveLatCb)
    Tooltip(self.weaveBarCb, "Panel de golpes", {
        "Arriba de los iconos, en combate: el ciclo de tu arma principal (relleno gris), dónde va la otra",
        "arma (marca verde, amarilla o roja), lo último para empezar Lightning Bolt (marca azul) y el fin",
        "del GCD (sombra). Castea si las dos armas están antes de la marca azul. Como la WeakAura de weaving.",
    })
    self.doubleFtCb = Check(c, "Doble Flametongue (también en la principal)",
        function() return Settings().shaDoubleFT == true end,
        function(v) Settings().shaDoubleFT = v end)
    Below(self.doubleFtCb, self.weaveBarCb)
    Tooltip(self.doubleFtCb, "Doble Flametongue", {
        "Marcada: fuera de combate pide Flametongue Weapon en las dos armas, en vez de Windfury en la principal.",
        "En Rebuffed el +25% de Flametongue va solo a Flametongue Attack.",
    })
    local hDot = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    hDot:SetFontObject(GameFontNormal)
    hDot:SetText("|cFFFFFF00Brujo y Sacerdote Sombras|r")
    Below(hDot, self.doubleFtCb, -10)
    self.dotPanelCb = Check(c, "Panel de DoTs (cuándo renovar sin perder el último tick)",
        function() return Settings().dotPanel ~= false end,
        function(v) Settings().dotPanel = v end)
    Below(self.dotPanelCb, hDot, -4)
    Tooltip(self.dotPanelCb, "Panel de DoTs", {
        "Arriba de los iconos, en combate: una barra por DoT con casteo (Unstable Affliction, Immolate,",
        "Vampiric Touch) que se llena hasta el momento de empezar a castearlo. En la zona verde, el casteo",
        "llega justo después del último tick; antes lo corta y lo pierdes. A la derecha, cuánto falta.",
    })
    self.glyphHeader = c:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.glyphHeader:SetFontObject(GameFontNormal)
    self.glyphHeader:SetText("Glifos que cambian esta rotación:")
    Below(self.glyphHeader, self.useV1Cb, -8)
    self.glyphChecks = {}
    local prev = self.glyphHeader
    -- shortcut: 3 casillas alcanzan para los glifos de hoy (1 por build); si una build declara mas, agregar casillas
    for i = 1, 3 do
        local cb
        cb = Check(c, "", function() return false end, function(on)
            local ir = ActiveProfile()
            if ir and cb.key and RotaCore.Glyphs then RotaCore.Glyphs:SetOff(ir, cb.key, not on) end
        end)
        Below(cb, prev, -2)
        cb:SetScript("OnEnter", function(f)
            if not (f.tooltipText and _G.GameTooltip) then return end
            _G.GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
            _G.GameTooltip:AddLine(f.tooltipText, 1, 1, 1, true)
            _G.GameTooltip:AddLine(f.detected and "Si lo apagas, queda apagado hasta que cambies de talentos."
                or "No lo tienes puesto: cuando lo pongas, se activa solo.", 0.7, 0.7, 0.7, true)
            _G.GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
        self.glyphChecks[i] = cb
        prev = cb
    end
    self:Refresh()
end

--- Vuelve a leer todo (al mostrar la pestana o al cambiar de build)
function TabSettings:Refresh()
    if not self.container then return end
    for _, cb in ipairs({ self.cascadeCb, self.potionCb, self.glovesCb, self.racialCb, self.equivCb, self.weaveCb,
        self.weaveLatCb, self.weaveBarCb, self.doubleFtCb, self.dotPanelCb, self.useV1Cb }) do
        cb.Refresh()
    end
    local hasV1 = ActiveMigratedId() ~= nil
    self.useV1Cb.label:SetText(hasV1 and "Usar la rotación vieja (v1) en esta build"
        or "|cFF888888Usar la rotación vieja (esta build no tiene)|r")
    local ir = ActiveProfile()
    local keys = {}
    for k in pairs((ir and ir.glyphs) or {}) do keys[#keys + 1] = k end
    table.sort(keys)
    self.glyphHeader:SetText(#keys > 0 and "Glifos que cambian esta rotación:"
        or "|cFF888888Esta build no tiene glifos que cambien la rotación.|r")
    for i, cb in ipairs(self.glyphChecks) do
        local key = keys[i]
        cb.key = key
        if key then
            local def = ir.glyphs[key]
            local detected = RotaCore.Glyphs and RotaCore.Glyphs:Detected(def)
            cb:SetChecked(detected and not RotaCore.Glyphs:IsOff(ir, key))
            cb.label:SetText(detected and def.name or ("|cFF888888" .. def.name .. " (no lo tienes puesto)|r"))
            cb.tooltipText, cb.detected = def.desc, detected
            if cb.Enable then if detected then cb:Enable() else cb:Disable() end end
            cb:Show()
        else
            cb:Hide()
        end
    end
end

return TabSettings
