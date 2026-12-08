-- RotaCore/BuffWait.lua — Esperar un buff antes de un cooldown largo (opcional, apagado por defecto)
--
-- El jugador elige que buffs esperar (editor de rotacion > Esperar buffs): por nombre, por ID o por varios IDs ("es uno de
-- estos"), o de la tabla propia de abajo. Una regla de burst pregunta alignWait("GARG"):
--   - si uno de esos buffs esta activo, 0 (usarlo ya: la Gargola copia el AP al invocarla);
--   - si ninguno puede llegar (el trinket esta en su tiempo minimo entre procs, aprendido mirando los buffs), 0;
--   - si no, los segundos que quedan de espera, hasta el maximo elegido (5 s por defecto). Al vencer, 0.
-- Si no reconoce nada, no espera. Los buffs se leen en UNIT_AURA (no en cada tick) y la espera no crea tablas.
-- Medicion (simulacion de 2000 peleas): esperar <= 5 s solo si el buff puede llegar da de 0 a +1% del dano de la
-- Gargola y nunca pierde; esperar 15 s llega a perder 4% porque atrasa las Gargolas siguientes.
local RotaCore = _G.RotaCore or {}
_G.RotaCore = RotaCore

local BuffWait = {
    entries = {},   -- { label, name, ids = { [id] = true }, expires, lastGain, icd }
    starts = {},    -- [alias] = cuando empezo a esperar
    DEFAULT_MAX = 5,
    MAX_LIMIT = 10,
}
RotaCore.BuffWait = BuffWait

-- Tabla propia: buffs de AP / fuerza que conviene tener al invocar (verificados en la base de datos de Whitemane).
-- text = lo que se agrega a la lista del jugador: el nombre, o los IDs si el nombre se repite en otros hechizos.
BuffWait.KNOWN = {
    { label = "Rune of the Fallen Crusader (Unholy Strength)", text = "Unholy Strength" },
    { label = "Darkmoon Card: Greatness (fuerza)", text = "60229" },
    { label = "Death's Verdict / Death's Choice (Paragon)", text = "Paragon" },
    { label = "Deathbringer's Will (fuerza)", text = "Strength of the Taunka" },
    { label = "Deathbringer's Will (poder de ataque)", text = "Power of the Taunka" },
    { label = "Whispering Fanged Skull (Icy Rage)", text = "Icy Rage" },
    { label = "Sharpened Twilight Scale (Piercing Twilight)", text = "Piercing Twilight" },
    { label = "Banner of Victory (Fury)", text = "67671" },
}

local function Settings()
    _G.RotaCoreDB = _G.RotaCoreDB or {}
    return _G.RotaCoreDB
end

local function CharKey()
    local P = RotaCore.Profiles
    return (P and P.GetCharKey and P:GetCharKey()) or "?"
end

-- Build activa (la v1 de un preset migrado cuenta como el preset nuevo)
local function BuildId()
    local P = RotaCore.Profiles
    local ir = P and P.GetActiveProfile and P:GetActiveProfile()
    local m = ir and ir.meta
    return m and (m.v1Of or m.id) or "?"
end
BuffWait.BuildId = BuildId

--- Ajustes de este personaje para la build activa: { on, max, text }. Cada build tiene los suyos
-- (RotaCoreDB.charBuffWait[pj][build]): a Frost puede no interesarle y a UH Morb+SS si.
function BuffWait:Config()
    local db = Settings()
    db.charBuffWait = db.charBuffWait or {}
    local key, build = CharKey(), BuildId()
    local perChar = db.charBuffWait[key]
    -- Migracion: antes habia un solo ajuste por personaje ({ on, max, text }); pasa a la build activa
    if type(perChar) == "table" and (perChar.text ~= nil or perChar.on ~= nil or perChar.max ~= nil) then
        perChar = { [build] = { on = perChar.on, max = perChar.max, text = perChar.text } }
        db.charBuffWait[key] = perChar
    end
    perChar = perChar or {}
    db.charBuffWait[key] = perChar
    perChar[build] = perChar[build] or { on = false, max = self.DEFAULT_MAX, text = "" }
    return perChar[build]
end

--- "Unholy Strength; 71401, 71541" -> lista de entradas (nombre o IDs). Devuelve la lista.
function BuffWait.Parse(text)
    local out = {}
    for part in (text or ""):gmatch("[^;\n]+") do
        local p = part:gsub("^%s+", ""):gsub("%s+$", "")
        if p ~= "" then
            local ids, onlyNumbers = {}, true
            for tok in p:gmatch("[^,%s]+") do
                local n = tonumber(tok)
                if n then ids[n] = true else onlyNumbers = false end
            end
            if onlyNumbers and next(ids) then
                out[#out + 1] = { label = p, ids = ids }
            else
                out[#out + 1] = { label = p, name = p }
            end
        end
    end
    return out
end

--- Rearma la lista desde los ajustes (al entrar al juego o al cambiar la opcion)
function BuffWait:Reload()
    local cfg = self:Config()
    self.cfg = cfg          -- el de la build activa; Wait() lo lee sin buscar (corre a 20 Hz)
    local old = {}
    for _, e in ipairs(self.entries) do old[e.label] = e end
    self.entries = BuffWait.Parse(cfg.text)
    for _, e in ipairs(self.entries) do
        local o = old[e.label]
        e.expires, e.lastGain, e.icd = 0, o and o.lastGain or nil, o and o.icd or 0
    end
    self:Scan()
end

function BuffWait:SetText(text)
    self:Config().text = text or ""
    self:Reload()
end

function BuffWait:SetEnabled(on)
    self.cfg = self:Config()
    self.cfg.on = on and true or false
end

function BuffWait:SetMax(secs)
    secs = tonumber(secs) or self.DEFAULT_MAX
    if secs < 1 then secs = 1 elseif secs > self.MAX_LIMIT then secs = self.MAX_LIMIT end
    self.cfg = self:Config()
    self.cfg.max = secs
end

--- Agrega una entrada al final de la lista (de la tabla o de los buffs actuales), sin repetir
function BuffWait:Add(text)
    local cur = self:Config().text or ""
    for _, e in ipairs(BuffWait.Parse(cur)) do if e.label == text then return end end
    self:SetText((cur:match("%S") and (cur .. "; ") or "") .. text)
end

local function Now() return (_G.GetTime and _G.GetTime()) or 0 end

--- Lee los buffs del jugador (UNIT_AURA): cuales de la lista estan activos y aprende el tiempo minimo entre procs
function BuffWait:Scan(now)
    now = now or Now()
    local entries = self.entries
    if #entries == 0 or not _G.UnitBuff then return end
    for _, e in ipairs(entries) do e.seen = false end
    for i = 1, 40 do
        local name, _, _, _, _, _, exp, _, _, _, sid = _G.UnitBuff("player", i)
        if not name then break end
        for _, e in ipairs(entries) do
            if (e.name and e.name == name) or (e.ids and sid and e.ids[sid]) then
                e.seen = true
                if sid and sid > 0 then e.lastSid = sid end
                local expires = (exp and exp > 0) and exp or math.huge
                if (e.expires or 0) <= now then
                    -- buff nuevo: el tiempo desde el anterior es una cota del tiempo minimo entre procs
                    if e.lastGain and now - e.lastGain > 1 and (e.icd == 0 or now - e.lastGain < e.icd) then
                        e.icd = now - e.lastGain
                    end
                    e.lastGain = now
                end
                e.expires = expires
            end
        end
    end
    for _, e in ipairs(entries) do
        if not e.seen then e.expires = 0 end
    end
end

--- Segundos que conviene esperar antes de usar `alias` (0 = usarlo ya). Sin crear tablas.
function BuffWait:Wait(alias, now)
    local cfg = self.cfg
    if not cfg or not cfg.on then return 0 end
    local entries = self.entries
    if #entries == 0 then return 0 end
    now = now or Now()
    local canCome = false
    for i = 1, #entries do
        local e = entries[i]
        if (e.expires or 0) > now + 0.5 then return 0 end -- ya esta: usarlo ahora
        if (e.icd or 0) == 0 or not e.lastGain or now - e.lastGain >= e.icd then canCome = true end
    end
    if not canCome then return 0 end -- ninguno puede llegar a tiempo: no tiene sentido esperar
    -- Una sola espera por cada vez que el cooldown queda listo: no se reinicia aunque la regla deje de preguntar un
    -- rato (antes se reiniciaba cada vez que una plaga bajaba de 4.5 s). Una ventana nueva recien cuando el jugador
    -- usa ese hechizo o al entrar / salir de combate (antes tambien cada 60 s: si la Gargola seguia lista sin
    -- usarse, la espera volvia una y otra vez).
    local start = self.starts[alias]
    if not start then
        start = now
        self.starts[alias] = now
    end
    local left = (cfg.max or self.DEFAULT_MAX) - (now - start)
    return left > 0 and left or 0
end

--- Al entrar y al salir de combate cada cooldown vuelve a tener su espera: si la Gargola estaba lista antes del pull,
-- la ventana no arranca fuera de combate y vence antes de pelear.
function BuffWait:ResetWindows()
    for k in pairs(self.starts) do self.starts[k] = nil end
end

--- El jugador uso un hechizo: si es uno que esperaba (la Gargola), la proxima vez que quede listo espera de nuevo
function BuffWait:OnCast(spellName)
    local Spells = RotaCore.Spells
    if not (spellName and Spells and Spells.GetInfo) then return end
    for alias in pairs(self.starts) do
        if Spells:GetInfo(alias) == spellName then self.starts[alias] = nil end
    end
end

--- Icono de "esperando un buff" (alias WAITBUFF del icono chico): el del primer buff de la lista si se conoce su ID
-- (escrito o visto alguna vez), si no un reloj. No es un boton para apretar: se espera.
local WAIT_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"
function BuffWait:Info()
    local e = self.entries[1]
    if not e then return "Esperando un buff", "", WAIT_ICON end
    local id = e.lastSid
    if e.ids then
        for i in pairs(e.ids) do if not id or i < id then id = i end end
    end
    if id and _G.GetSpellInfo then
        local name, rank, icon = _G.GetSpellInfo(id)
        if name and icon then return name, rank or "", icon end
    end
    return e.label, "", WAIT_ICON
end

--- Buffs que tenes ahora (para elegir en Opciones): lista de { name, id }
function BuffWait.Current()
    local out = {}
    if not _G.UnitBuff then return out end
    for i = 1, 40 do
        local name, _, _, _, _, _, _, _, _, _, sid = _G.UnitBuff("player", i)
        if not name then break end
        out[#out + 1] = { name = name, id = sid }
    end
    return out
end

--- Texto para el motivo: el primer buff de la lista (armado al cambiar la lista, no por tick)
function BuffWait:WaitingLabel()
    local e = self.entries[1]
    return e and e.label or ""
end

-- Leer buffs en UNIT_AURA del jugador y rearmar la lista al entrar
if _G.CreateFrame then
    local f = _G.CreateFrame("Frame")
    f:RegisterEvent("UNIT_AURA")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    f:SetScript("OnEvent", function(_, event, unit, spellName)
        if event == "PLAYER_ENTERING_WORLD" then BuffWait:Reload()
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then BuffWait:ResetWindows()
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if unit == "player" then BuffWait:OnCast(spellName) end
        elseif unit == "player" then BuffWait:Scan() end
    end)
    BuffWait.frame = f
end

if RotaCore.Sandbox and RotaCore.Sandbox.AddHelper then
    --- segundos que conviene esperar un buff elegido antes de usar `alias` (0 = usarlo ya). Ver RotaCore/BuffWait.lua
    RotaCore.Sandbox:AddHelper("alignWait", function(alias)
        local st = RotaCore.Sandbox.current
        return BuffWait:Wait(alias, st and st.now)
    end)
end

return BuffWait
