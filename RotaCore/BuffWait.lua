-- RotaCore/BuffWait.lua — Esperar un buff antes de un cooldown largo (opcional, apagado por defecto)
--
-- El jugador elige, para cada cooldown de la build, que buffs esperar (editor de rotacion > Esperar buffs): por nombre,
-- por ID o por varios IDs ("es uno de estos"), o de la tabla propia de abajo. Cuando una regla pide ese cooldown:
--   - si uno de esos buffs esta activo, 0 (usarlo ya: la Gargola copia el AP al invocarla);
--   - si ninguno puede llegar (el trinket esta en su tiempo minimo entre procs, aprendido mirando los buffs), 0;
--   - si no, los segundos que quedan de espera, hasta el maximo elegido (5 s por defecto). Al vencer, 0.
-- Lo aplica el compilador (HoldForBuff) a cualquier regla. Una regla que llama alignWait maneja su propia espera:
-- alignWait("GARG") usa lo elegido en el editor; alignWait("AW", "Unholy Strength; 71401", 5) lo dice ahi mismo.
-- Con "todos a la vez" (all) espera a tener juntos todos los de la lista, por ejemplo los dos trinkets.
-- Si no reconoce nada, no espera. Los buffs se leen en UNIT_AURA (no en cada tick) y la espera no crea tablas.
-- Medicion (simulacion de 2000 peleas): esperar <= 5 s solo si el buff puede llegar da de 0 a +1% del dano de la
-- Gargola y nunca pierde; esperar 15 s llega a perder 4% porque atrasa las Gargolas siguientes.
local RotaCore = _G.RotaCore or {}
_G.RotaCore = RotaCore

local BuffWait = {
    entries = {},   -- todos los buffs que se miran: { label, name, ids = { [id] = true }, expires, lastGain, icd }
    rules = {},     -- [alias] = { on, max, all, entries }: lo elegido en el editor para la build activa
    specs = {},     -- [texto] = { entries }: listas escritas en el codigo de una regla
    starts = {},    -- [alias] = cuando empezo a esperar
    DEFAULT_MAX = 5,
    MAX_LIMIT = 10,
}
RotaCore.BuffWait = BuffWait

-- Tabla propia: buffs de AP / fuerza / poder con hechizos que conviene tener (verificados en la base de datos de Whitemane).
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
    { label = "Mirror of Truth (Reflection of Torment)", text = "Reflection of Torment" },
    { label = "Dying Curse (poder con hechizos)", text = "Dying Curse" },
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

--- Ajustes de este personaje para la build activa: { [alias] = { on, max, text, all } }, un ajuste por cooldown
-- (RotaCoreDB.charBuffWait[pj][build].cds): a Frost puede no interesarle y a UH Morb+SS si.
function BuffWait:Build()
    local db = Settings()
    db.charBuffWait = db.charBuffWait or {}
    local key, build = CharKey(), BuildId()
    local perChar = db.charBuffWait[key]
    -- Migracion: antes habia un solo ajuste por personaje ({ on, max, text }); pasa a la build activa
    if type(perChar) == "table" and (perChar.text ~= nil or perChar.on ~= nil or perChar.max ~= nil) then
        perChar = { [build] = { on = perChar.on, max = perChar.max, text = perChar.text } }
    end
    perChar = perChar or {}
    db.charBuffWait[key] = perChar
    local b = perChar[build]
    if not (b and b.cds) then
        -- Migracion: despues hubo uno por build, que solo usaba la Gargola
        b = { cds = { GARG = b and (b.text or "") ~= "" and { on = b.on, max = b.max, text = b.text } or nil } }
        perChar[build] = b
    end
    return b.cds
end

--- Ajuste de un cooldown (se crea apagado y sin buffs)
function BuffWait:Config(alias)
    local cds = self:Build()
    cds[alias] = cds[alias] or { on = false, max = self.DEFAULT_MAX, text = "" }
    return cds[alias]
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

--- Suma los buffs de un texto a los que se miran. El mismo buff en dos cooldowns es una sola entrada.
function BuffWait:Watch(text, old)
    local out = BuffWait.Parse(text)
    for i, e in ipairs(out) do
        local same
        for _, x in ipairs(self.entries) do if x.label == e.label then same = x end end
        if same then
            out[i] = same
        else
            local o = old and old[e.label]
            e.expires, e.lastGain, e.icd = 0, o and o.lastGain or nil, o and o.icd or 0
            self.entries[#self.entries + 1] = e
        end
    end
    return out
end

--- Rearma todo desde los ajustes (al entrar al juego, al cambiar de build o de opcion). Wait() lo lee sin buscar (20 Hz).
function BuffWait:Reload()
    local old = {}
    for _, e in ipairs(self.entries) do old[e.label] = e end
    self.entries, self.rules, self.specs, self.waitingFor = {}, {}, {}, nil
    for alias, cfg in pairs(self:Build()) do
        self.rules[alias] = { on = cfg.on == true, max = cfg.max or self.DEFAULT_MAX,
            all = cfg.all == true, entries = self:Watch(cfg.text, old) }
    end
    self:Scan()
end

function BuffWait:SetText(alias, text)
    self:Config(alias).text = text or ""
    self:Reload()
end

function BuffWait:SetEnabled(alias, on)
    self:Config(alias).on = on and true or false
    self:Reload()
end

--- Esperar a que esten todos los buffs de la lista a la vez (false: alcanza con uno)
function BuffWait:SetAll(alias, on)
    self:Config(alias).all = on and true or nil
    self:Reload()
end

function BuffWait:SetMax(alias, secs)
    secs = tonumber(secs) or self.DEFAULT_MAX
    if secs < 1 then secs = 1 elseif secs > self.MAX_LIMIT then secs = self.MAX_LIMIT end
    self:Config(alias).max = secs
    self:Reload()
end

--- Agrega una entrada al final de la lista de un cooldown (de la tabla o de los buffs actuales), sin repetir
function BuffWait:Add(alias, text)
    local cur = self:Config(alias).text or ""
    for _, e in ipairs(BuffWait.Parse(cur)) do if e.label == text then return end end
    self:SetText(alias, (cur:match("%S") and (cur .. "; ") or "") .. text)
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

--- Segundos que conviene esperar antes de usar `alias` (0 = usarlo ya). Sin crear tablas, salvo la primera vez que
-- aparece un `text`. text / max / all: buffs, espera maxima y "todos a la vez" escritos en la regla; sin ellos, lo elegido en el editor.
function BuffWait:Wait(alias, now, text, max, all)
    local rule = self.rules[alias]
    if text then
        rule = self.specs[text]
        if not rule then
            rule = { entries = self:Watch(text) }
            self.specs[text] = rule
            self:Scan(now)
        end
    elseif not (rule and rule.on) then
        return 0
    end
    local entries = rule.entries
    if #entries == 0 then return 0 end
    now = now or Now()
    if not text then all = rule.all end
    local limit = max or rule.max or self.DEFAULT_MAX
    local active, canCome, cannotCome = 0, false, false
    for i = 1, #entries do
        local e = entries[i]
        if (e.expires or 0) > now + 0.5 then
            active = active + 1
        else
            local icdLeft = ((e.icd or 0) > 0 and e.lastGain) and (e.lastGain + e.icd - now) or 0
            if icdLeft <= 0 then canCome = true end
            if icdLeft > limit then cannotCome = true end
        end
    end
    if active == #entries or (active > 0 and not all) then return 0 end -- ya esta: usarlo ahora
    -- ninguno puede llegar a tiempo (con "todos a la vez": falta uno que no llega): no tiene sentido esperar
    if all then
        if cannotCome then return 0 end
    elseif not canCome then
        return 0
    end
    -- Una sola espera por cada vez que el cooldown queda listo: no se reinicia aunque la regla deje de preguntar un
    -- rato (antes se reiniciaba cada vez que una plaga bajaba de 4.5 s). Una ventana nueva recien cuando el jugador
    -- usa ese hechizo o al entrar / salir de combate (antes tambien cada 60 s: si la Gargola seguia lista sin
    -- usarse, la espera volvia una y otra vez).
    local start = self.starts[alias]
    if not start then
        start = now
        self.starts[alias] = now
    end
    local left = limit - (now - start)
    if left <= 0 then return 0 end
    self.waitingFor = rule
    return left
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

--- Icono de "esperando un buff" (alias WAITBUFF del icono chico): el del primer buff que espera ese cooldown si se conoce su ID
-- (escrito o visto alguna vez), si no un reloj. No es un boton para apretar: se espera.
local WAIT_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"
function BuffWait:Info()
    local e = (self.waitingFor and self.waitingFor.entries[1]) or self.entries[1]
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
    --- segundos que conviene esperar un buff antes de usar `alias` (0 = usarlo ya). Sin mas datos, los buffs elegidos en
    -- el editor; con buffs ("Nombre; 71401, 71541") y max (segundos), los de la regla; all = true: todos a la vez.
    RotaCore.Sandbox:AddHelper("alignWait", function(alias, buffs, max, all)
        local st = RotaCore.Sandbox.current
        return BuffWait:Wait(alias, st and st.now, buffs, max, all)
    end)
end

return BuffWait
