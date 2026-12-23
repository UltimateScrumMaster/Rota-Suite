-- RotaCore/Profiles.lua — Profile Management & Dual Spec Support (WoW 3.3.5a)
local RotaCore = _G.RotaCore or {}
_G.RotaCore = RotaCore

local Profiles = {
    presets = {},
    activeProfile = nil,
    activeEvaluator = nil,
}
RotaCore.Profiles = Profiles

local defaultDB = {
    version = 1,
    settings = {
        iconSize = 48,
        offIconSize = 32,
        locked = true,
        showKeybinds = false,
        showMinimap = true,
        minimapPos = 45,
        alpha = 1.0,
        x = 0,
        y = -120,
        aoeMode = "AUTO",
        autoAoE = true,
    },
    aoeFusion = "union",
    aoeSwingSignal = true,
    useCCExclusion = false,
    aoeLogWindow = 4.0,
    activeSpecProfiles = {}, -- [talentGroup] = profileId
    classProfiles = {},      -- [classToken] = profileId
    charProfiles = {},       -- [charKey] = profileId
    classBuilds = {},        -- [classToken] = buildKey
    charBuilds = {},         -- [charKey] = buildKey
    charCustomProfiles = {}, -- [charKey] = { [profileId] = IR table con meta.custom = true }
    spellOverrides = {},     -- [aliasOrName] = overrideSpellId
}

--- Initializes SavedVariables and loads active profile.
function Profiles:InitDB()
    if not _G.RotaCoreDB then
        _G.RotaCoreDB = {}
    end

    local db = _G.RotaCoreDB
    for k, v in pairs(defaultDB) do
        if db[k] == nil then
            if type(v) == "table" then
                db[k] = {}
                for subK, subV in pairs(v) do
                    db[k][subK] = subV
                end
            else
                db[k] = v
            end
        end
    end

    -- Limpieza: versiones viejas guardaban copias de los presets (sin meta.custom) que tapaban los presets nuevos,
    -- y una copia de cuenta (customProfiles) que se filtraba a los otros PJ. Solo quedan las rotaciones custom por PJ.
    db.customProfiles = nil
    for _, perChar in pairs(db.charCustomProfiles or {}) do
        if type(perChar) == "table" then
            for id, p in pairs(perChar) do
                if type(p) ~= "table" or not (p.meta and p.meta.custom) then perChar[id] = nil end
            end
        end
    end

    -- Restore spell overrides if present
    if db.spellOverrides and RotaCore.Spells then
        for aliasOrName, overrideId in pairs(db.spellOverrides) do
            RotaCore.Spells:SetOverride(aliasOrName, overrideId)
        end
    end
end

--- Registers an official class/spec preset RotationIR.
-- @param presetIR table RotationIR table
function Profiles:RegisterPreset(presetIR)
    if not presetIR or not presetIR.meta or not presetIR.meta.id then
        return
    end
    Profiles.presets[presetIR.meta.id] = presetIR
end

--- Retrieves a preset by ID.
function Profiles:GetPreset(profileId)
    return Profiles.presets[profileId]
end

local function DeepCopy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = DeepCopy(v) end
    return c
end

--- true si la tabla es el preset registrado (no una copia)
local function IsPreset(ir)
    return type(ir) == "table" and ir.meta ~= nil and Profiles.presets[ir.meta.id] == ir
end

--- Copia de trabajo de un preset: el editor modifica la copia, nunca el preset
local function WorkingCopy(preset)
    local c = DeepCopy(preset)
    c.meta.isPresetCopy = true
    return c
end

--- Retrieves current character key ("Name - Realm")
local keyName, keyRealm, keyCached -- "Nombre - Reino" armado una vez (se pide seguido)
function Profiles:GetCharKey()
    if _G.UnitName then
        local realm = (_G.GetRealmName and _G.GetRealmName()) or "Unknown"
        local charName = _G.UnitName("player") or "Unknown"
        if charName ~= keyName or realm ~= keyRealm then
            keyName, keyRealm, keyCached = charName, realm, charName .. " - " .. realm
        end
        return keyCached
    end
    return nil
end

--- Guarda una rotacion custom solo para el PJ actual (tapa al preset con el mismo ID en este PJ).
-- Los presets registrados nunca se guardan: asi los cambios del addon siempre llegan.
function Profiles:SaveProfile(profileIR)
    if not profileIR or not profileIR.meta or not profileIR.meta.id then return end
    if IsPreset(profileIR) then return end
    local charKey = self:GetCharKey()
    if not charKey then return end
    if not _G.RotaCoreDB then _G.RotaCoreDB = {} end
    local db = _G.RotaCoreDB
    db.charCustomProfiles = db.charCustomProfiles or {}

    profileIR.meta.custom = true
    profileIR.meta.isPresetCopy = nil
    local id = profileIR.meta.id
    db.charCustomProfiles[charKey] = db.charCustomProfiles[charKey] or {}
    db.charCustomProfiles[charKey][id] = profileIR
    db.charProfiles = db.charProfiles or {}
    db.charProfiles[charKey] = id
end

--- Rotacion custom de este PJ para un ID, o nil
-- Lista armada solo con ganchos a evaluadores de modulo (formato v1)
local function IsV1Hook(ir)
    local main = ir.lists and ir.lists.main
    if type(main) ~= "table" then return false end
    for _, r in ipairs(main) do
        local code = type(r) == "table" and r.code
        if type(code) == "string" and (code:find("state%.evaluate") or code:find("RotaClass_%u+%.Evaluate")) then
            return true
        end
    end
    return false
end

function Profiles:GetCustom(profileId)
    local charKey = self:GetCharKey()
    local db = _G.RotaCoreDB
    local perChar = charKey and db and db.charCustomProfiles and db.charCustomProfiles[charKey]
    local p = perChar and perChar[profileId]
    if type(p) == "table" and p.meta and p.meta.custom then
        -- Custom hecha sobre la v1 (solo el gancho al evaluador del modulo) de un preset que ya es reglas: tapaba
        -- la rotacion nueva. Se descarta una vez; la copia de la v1 sigue disponible con la casilla "usar la vieja".
        local preset = Profiles.presets[profileId]
        if preset and preset.meta and preset.meta.v1 and IsV1Hook(p) then
            perChar[profileId] = nil
            if _G.DEFAULT_CHAT_FRAME and _G.DEFAULT_CHAT_FRAME.AddMessage then
                _G.DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[RotaCore]|r Tu rotacion custom de " .. tostring(preset.meta.name)
                    .. " era de la version vieja: se reemplazo por la nueva (reglas editables).")
            end
            return nil
        end
        return p
    end
    return nil
end

--- Rotacion custom de este PJ si existe; si no, el preset
function Profiles:GetProfile(profileId)
    return self:GetCustom(profileId) or Profiles.presets[profileId]
end

--- Borra la rotacion custom de este PJ y vuelve al preset (si estaba activa)
function Profiles:ResetProfile(profileId)
    local charKey = self:GetCharKey()
    local db = _G.RotaCoreDB
    local perChar = charKey and db and db.charCustomProfiles and db.charCustomProfiles[charKey]
    if perChar then perChar[profileId] = nil end
    local active = Profiles.activeProfile
    if active and active.meta and active.meta.id == profileId and Profiles.presets[profileId] then
        self:SetActiveProfile(profileId)
    end
end

--- Sets the active rotation profile and triggers IR compilation.
-- @param profileIdOrIR string|table
function Profiles:SetActiveProfile(profileIdOrIR)
    local ir = profileIdOrIR
    if type(profileIdOrIR) == "string" then
        -- Casilla "usar rotación vieja": un preset ya migrado vuelve a su versión v1 (meta.v1), si no hay custom
        local p = Profiles.presets[profileIdOrIR]
        local useV1 = _G.RotaCoreDB and _G.RotaCoreDB.settings and _G.RotaCoreDB.settings.useV1
        if p and p.meta and p.meta.v1 and useV1 and useV1[profileIdOrIR] and Profiles.presets[p.meta.v1]
            and not self:GetCustom(profileIdOrIR) then
            profileIdOrIR = p.meta.v1
        end
        ir = self:GetProfile(profileIdOrIR) or Profiles.presets[profileIdOrIR]
        if IsPreset(ir) then ir = WorkingCopy(ir) end
    elseif type(profileIdOrIR) == "table" then
        if IsPreset(ir) then
            ir = WorkingCopy(ir)
        elseif not (ir.meta and ir.meta.isPresetCopy) then
            self:SaveProfile(ir)     -- tabla nueva (importada o editada): rotacion custom de este PJ
        end
    end

    if not ir then
        return false, "Profile not found"
    end

    Profiles.activeProfile = ir
    -- La versión v1 de un preset migrado se guarda con el id del preset nuevo: la casilla decide al recargar
    local saveId = ir.meta and (ir.meta.v1Of or ir.meta.id)

    if _G.UnitClass then
        local _, classToken = _G.UnitClass("player")
        if classToken and _G.RotaCoreDB then
            _G.RotaCoreDB.classProfiles = _G.RotaCoreDB.classProfiles or {}
            if saveId then
                _G.RotaCoreDB.classProfiles[classToken] = saveId
            end
            if _G.UnitName then
                local realm = (_G.GetRealmName and _G.GetRealmName()) or "Unknown"
                local charName = _G.UnitName("player") or "Unknown"
                local charKey = charName .. " - " .. realm
                _G.RotaCoreDB.charProfiles = _G.RotaCoreDB.charProfiles or {}
                if saveId then
                    _G.RotaCoreDB.charProfiles[charKey] = saveId
                end
            end
        end
    end

    self:RefreshOptions()
    if RotaCore.Compiler then
        local compiled = RotaCore.Compiler:Compile(ir)
        Profiles.activeEvaluator = compiled
        RotaCore.activeEvaluator = compiled
    end
    -- Esperar buffs se guarda por build: tomar la lista de la build nueva
    if RotaCore.BuffWait and RotaCore.BuffWait.Reload then RotaCore.BuffWait:Reload() end

    return true
end

--- Reglas situacionales apagadas por el jugador para una build: { [ruleId] = true } o nil.
-- Se guardan por personaje y por build (RotaCoreDB.charRuleOff[pj][build]), aparte de la rotacion custom: apagar
-- una casilla no convierte la build en custom y le siguen llegando los cambios del addon.
local function BuildId(ir)
    local m = type(ir) == "table" and ir.meta
    return m and (m.v1Of or m.id) or (type(ir) == "string" and ir) or nil
end

function Profiles:GetRuleOff(ir)
    local id, charKey, db = BuildId(ir), self:GetCharKey(), _G.RotaCoreDB
    local perChar = id and charKey and db and db.charRuleOff and db.charRuleOff[charKey]
    local off = perChar and perChar[id]
    return (off and next(off)) and off or nil
end

--- Prende (off = false) o apaga (off = true) una regla situacional y recompila si es la build activa.
-- Las reglas que ya no existen en la build se borran de lo guardado.
function Profiles:SetRuleOff(ir, ruleId, off)
    local id, charKey = BuildId(ir), self:GetCharKey()
    if not id or not charKey or not ruleId then return end
    _G.RotaCoreDB = _G.RotaCoreDB or {}
    local db = _G.RotaCoreDB
    db.charRuleOff = db.charRuleOff or {}
    db.charRuleOff[charKey] = db.charRuleOff[charKey] or {}
    local set = db.charRuleOff[charKey][id] or {}
    set[ruleId] = off and true or nil
    if type(ir) == "table" and ir.lists then
        local exists = {}
        for _, list in pairs(ir.lists) do
            for _, r in ipairs(list) do if r.id then exists[r.id] = true end end
        end
        for rid in pairs(set) do
            if not exists[rid] and rid ~= ruleId then set[rid] = nil end
        end
    end
    db.charRuleOff[charKey][id] = next(set) and set or nil

    local active = Profiles.activeProfile
    if active and BuildId(active) == id and RotaCore.Compiler then
        local compiled = RotaCore.Compiler:Compile(active)
        Profiles.activeEvaluator = compiled
        RotaCore.activeEvaluator = compiled
    end
end

--- Casillas propias de una build, en orden: las que declara el preset (preset.options) y las que aparecen en el codigo
-- de las reglas como option("Nombre") u option("Nombre", false). sourceIR: de donde leer las reglas (por defecto ir).
-- Devuelve una lista de { name, desc, on = valor por defecto, old = ajuste global viejo }.
function Profiles:OptionDefs(ir, sourceIR)
    local out, seen = {}, {}
    local preset = Profiles.presets[BuildId(ir) or ""]
    for _, d in ipairs((preset and preset.options) or (ir and ir.options) or {}) do
        out[#out + 1], seen[d.name] = d, true
    end
    local lists = ((sourceIR or ir) or {}).lists or {}
    for _, listName in ipairs({ "main", "off", "prepull" }) do
        for _, r in ipairs(lists[listName] or {}) do
            for name, rest in tostring(r.code or ""):gmatch('option%(%s*"([^"]+)"%s*([^%)]*)%)') do
                if not seen[name] then
                    seen[name] = true
                    out[#out + 1] = { name = name, desc = r.note, on = not rest:find("false", 1, true) }
                end
            end
        end
    end
    return out
end

local function SavedOptions(id, create)
    local db, charKey = _G.RotaCoreDB, Profiles:GetCharKey()
    if not (db and charKey and id) then return nil end
    if create then
        db.charOptions = db.charOptions or {}
        db.charOptions[charKey] = db.charOptions[charKey] or {}
        db.charOptions[charKey][id] = db.charOptions[charKey][id] or {}
    end
    local perChar = db.charOptions and db.charOptions[charKey]
    return perChar and perChar[id]
end

--- Valor de una casilla: lo guardado para este personaje y esta build; si no, el ajuste global viejo; si no, el de la build
function Profiles:OptionValue(ir, def)
    local saved = SavedOptions(BuildId(ir))
    if saved and saved[def.name] ~= nil then return saved[def.name] end
    local settings = def.old and _G.RotaCoreDB and _G.RotaCoreDB.settings
    if settings and settings[def.old] ~= nil then return settings[def.old] == true end
    return def.on ~= false
end

--- Rearma Profiles.options ({ [nombre] = true/false }) de la build activa: las reglas lo leen con option("...") en cada
-- tick, asi que se calcula aca una vez.
Profiles.options = {}
function Profiles:RefreshOptions()
    local opts, ir = Profiles.options, Profiles.activeProfile
    for k in pairs(opts) do opts[k] = nil end
    if not ir then return end
    for _, d in ipairs(self:OptionDefs(ir)) do opts[d.name] = self:OptionValue(ir, d) end
end

--- Marca o desmarca una casilla de una build (se guarda por personaje y por build; no vuelve Custom la rotacion)
function Profiles:SetOption(ir, name, on)
    local saved = SavedOptions(BuildId(ir), true)
    if not saved then return end
    saved[name] = on and true or false
    self:RefreshOptions()
end

--- Gets the currently active profile IR.
function Profiles:GetActiveProfile()
    return Profiles.activeProfile
end

--- Gets the compiled evaluator bundle { evaluatorMain, evaluatorOff, resetSequences }.
function Profiles:GetActiveEvaluator()
    return Profiles.activeEvaluator
end

--- Handles talent group changes (Dual Spec in 3.3.5a).
function Profiles:OnTalentGroupChanged(newGroup)
    if not _G.RotaCoreDB then return end
    local specProfiles = _G.RotaCoreDB.activeSpecProfiles
    if specProfiles and specProfiles[newGroup] then
        Profiles:SetActiveProfile(specProfiles[newGroup])
    end
end

return Profiles
