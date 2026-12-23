-- tools/dksim.lua — Simulador de pelea del DK Unholy (offline, con los mocks)
--
-- Juega una pelea siguiendo lo que sugiere el addon: cada 0.1 s evalua la rotacion y, si el GCD esta libre y la
-- sugerencia se puede usar, la "aprieta" (gasta runas, pone CDs, enfermedades, Desolation...). Mide lo que el
-- jugador nota en el juego:
--   - cambios de opinion: la sugerencia cambia sin que hayas apretado nada ni haya vuelto una runa;
--   - DnD atrasado: segundos con Death and Decay fuera de CD pero sin runas para tirarlo;
--   - uptime de Frost Fever, Blood Plague, Desolation y Ghoul Frenzy; usos de cada habilidad; Gargola.
-- Modelo simple (sin haste ni procs, GCD 1.5 / 1.0 en Unholy Presence, runas de 10 s con 2.5 s de gracia).
--
-- Uso: lua5.1 tools/dksim.lua [preset] [segundos] [st|aoe] [jefe|normal] [burst on|auto|off] [--log] [--esperar]
--   lua5.1 tools/dksim.lua dk_unholy_morb_pve 120 st jefe auto
--   lua5.1 tools/dksim.lua dk_unholy_morb_pve 60 aoe normal on --log

local cli = {}
for i, a in ipairs(_G.arg or {}) do cli[i] = a end
_G.arg = { "none" }
local f = assert(io.open("tools/golden.lua")):read("*a")
f = f:gsub("local cmd = arg%[1%].*$", "return { wowmock = wowmock, RotaCore = RotaCore, SetBuild = SetBuild }")
local G = assert(loadstring(f))()
local wm, RC, SetBuild = G.wowmock, G.RotaCore, G.SetBuild

local PRESET = cli[1] or "dk_unholy_morb_pve"
local DURATION = tonumber(cli[2]) or 120
local AOE = cli[3] == "aoe"
local BOSS = cli[4] ~= "normal"
local BURST = (cli[5] or "on"):upper()
local LOG, WAITBUFF = false, false
for _, a in ipairs(cli) do
    if a == "--log" then LOG = true end
    if a == "--esperar" then WAITBUFF = true end -- Esperar buffs prendido con "Unholy Strength" (el sim no tiene procs)
end
local BUILD = { dk_unholy_morb_pve = "unholy_morb", dk_unholy_dw_ss_pve = "unholy_dw_ss", dk_unholy_2h_pve = "unholy_2h",
    dk_frost_pve = "frost" }

-- Costos y efectos: b/f/u = runas, rp = poder runico (+ gana, - gasta), cd, gcd = usa GCD, aura = {unidad, nombre, s}
local A = {
    IT = { f = 1, rp = 10, aura = { "target", "Frost Fever", 21 } },
    PS = { u = 1, rp = 10, aura = { "target", "Blood Plague", 21 } },
    BS = { b = 1, rp = 10, aura = { "player", "Desolation", 20 } },
    BB = { b = 1, rp = 10 },
    PEST = { b = 1, rp = 10, pest = true },
    DND = { b = 1, f = 1, u = 1, rp = 15, cd = 15 },
    SS = { f = 1, u = 1, rp = 15 },
    GF = { u = 1, cd = 10, aura = { "pet", "Ghoul Frenzy", 30 } },
    DC = { rp = -40 },
    HOW = { rp = 10, cd = 20, aura = { "player", "Horn of Winter", 120 } },
    UP = { u = 1, presence = "Unholy Presence" },
    BP = { b = 1, presence = "Blood Presence" },
    GARG = { rp = -60, cd = 180 },
    AOTD = { b = 1, f = 1, u = 1, cd = 600, channel = 4 },
    BT = { gcd = false, cd = 60, bt = true },
    ERW = { gcd = false, cd = 300, erw = true, rp = 25 },
    BF = { gcd = false, cd = 120 }, RACIAL = { gcd = false, cd = 120 }, BERSERKING = { gcd = false, cd = 180 },
    HYPER = { gcd = false, cd = 60 }, SPEED_POT = { gcd = false, cd = 9999 },
}

local preset = RC.Profiles.presets[PRESET]
assert(preset, "preset desconocido: " .. PRESET)
wm.setClass("Death Knight", "DEATHKNIGHT")
wm.setTime(1000)
wm.inCombat = true
wm.auras = { player = {}, target = {}, pet = {} }
wm.clearSpellCDs()
wm.unknownSpells = {}
wm.spellbook.knownSpells = {}
local NAME = {}
for alias, s in pairs(preset.spells) do
    NAME[alias] = s.name
    if not wm.spells[s.name] then wm.registerSpell(s.defaultId, s.name) end
    wm.spellbook.knownSpells[s.defaultId] = true
end
if PRESET == "dk_unholy_morb_pve" then wm.setSpellUnknown("Scourge Strike") end
wm.setSpellUnknown("Blood Fury"); wm.setSpellUnknown("Berserking")
wm.initRunes()
for i = 1, 6 do local r = wm.runes[i]; r.start, r.duration, r.readyAt, r.ready = 980, 10, 990, true end
wm.setPower("player", 6, 0, 130)
wm.setHealth("player", 30000, 30000)
wm.setHealth("target", 1e8, 1e8)
wm.classification = { target = BOSS and "worldboss" or "normal" }
wm.levels = wm.levels or {}
wm.levels.target = BOSS and -1 or 80
wm.petExists = true
wm.setAura("player", { name = "Blood Presence", duration = 0, expirationTime = 0 })
local db = _G.RotaCoreDB
db.settings.aoeMode = AOE and "ON" or "OFF"
db.settings.burstMode = (BURST == "AUTO" and "AUTO") or (BURST ~= "OFF")
SetBuild(BUILD[PRESET] or "auto")
RC.State:ScanTalentsAndGlyphs()
RC.Profiles:SetActiveProfile(PRESET)
if WAITBUFF then RC.BuffWait:SetText("GARG", "Unholy Strength"); RC.BuffWait:SetEnabled("GARG", true) end

local function now() return wm.now end
local function rp() return wm.power.player[6] or 0 end
local function setRP(v) wm.setPower("player", 6, math.max(0, math.min(130, v)), 130) end

local function auraRem(unit, name)
    for _, a in ipairs(wm.auras[unit] or {}) do
        if a.name == name then
            if a.expirationTime == 0 then return 9999 end
            return math.max(0, a.expirationTime - now())
        end
    end
    return 0
end
local function setAura(unit, name, secs)
    local list = wm.auras[unit]
    for i = #list, 1, -1 do if list[i].name == name then table.remove(list, i) end end
    wm.setAura(unit, { name = name, duration = secs, expirationTime = now() + secs, unitCaster = "player",
        filter = unit == "target" and "HARMFUL" or "HELPFUL" })
end
local function dropAura(unit, name)
    local list = wm.auras[unit]
    for i = #list, 1, -1 do if list[i].name == name then table.remove(list, i) end end
end

-- Runas: elegir slots para pagar (tipo exacto primero, despues death)
local TYPE_OF = { b = 1, f = 3, u = 2 }
local function pickRunes(cost)
    local used, chosen = {}, {}
    for _, k in ipairs({ "b", "f", "u" }) do
        for _ = 1, (cost[k] or 0) do
            local slot
            for i = 1, 6 do
                local r = wm.runes[i]
                if not used[i] and r.ready and r.currentType == TYPE_OF[k] then slot = i; break end
            end
            if not slot then
                for i = 1, 6 do
                    local r = wm.runes[i]
                    if not used[i] and r.ready and r.currentType == 4 then slot = i; break end
                end
            end
            if not slot then return nil end
            used[slot] = true
            chosen[#chosen + 1] = slot
        end
    end
    return chosen
end

local function cdRem(alias)
    local e = NAME[alias] and wm.spells[NAME[alias]]
    if not e or not e.cdStart or e.cdStart == 0 then return 0 end
    return math.max(0, e.cdStart + e.cdDuration - now())
end
local function startCD(alias, secs)
    local e = NAME[alias] and wm.spells[NAME[alias]]
    if e then e.cdStart, e.cdDuration = now(), secs end
end

local gcdUntil, channelUntil = 0, 0
local stats = { uses = {}, flips = 0, flipLog = {}, dndLate = 0, up = { ff = 0, bp = 0, des = 0, gf = 0 }, garg = {} }

local function canUse(alias)
    local a = A[alias]
    if not a then return false end
    if a.cd and cdRem(alias) > 0 then return false end
    if a.rp and a.rp < 0 and rp() < -a.rp then return false end
    if (a.b or a.f or a.u) and not pickRunes(a) then return false end
    return true
end

local function use(alias)
    local a = A[alias]
    local slots = pickRunes(a) or {}
    for _, s in ipairs(slots) do wm.useRune(s) end
    if a.rp then setRP(rp() + a.rp) end
    if a.cd then startCD(alias, a.cd) end
    if a.aura then setAura(a.aura[1], a.aura[2], a.aura[3]) end
    if a.presence then
        dropAura("player", "Blood Presence"); dropAura("player", "Unholy Presence")
        setAura("player", a.presence, 0)
        local list = wm.auras.player
        list[#list].expirationTime = 0
    end
    if a.pest and AOE then stats.pestAt = now() end
    if a.bt then
        for i = 1, 2 do
            local r = wm.runes[i]
            if not r.ready then r.ready, r.readyAt = true, now(); r.currentType = 4; break end
            if i == 2 then wm.runes[1].currentType = 4 end
        end
    end
    if a.erw then for i = 1, 6 do local r = wm.runes[i]; r.ready, r.readyAt = true, now() end end
    if alias == "GARG" then stats.garg[#stats.garg + 1] = now() - 1000 end
    if a.gcd ~= false then
        local gcd = auraRem("player", "Unholy Presence") > 0 and 1.0 or 1.5
        gcdUntil = now() + gcd
        wm.triggerGCD(gcd)
        if a.channel then channelUntil = now() + a.channel; gcdUntil = channelUntil end
    end
    stats.uses[alias] = (stats.uses[alias] or 0) + 1
end

local function runeSig()
    local s = ""
    for i = 1, 6 do s = s .. (wm.runes[i].ready and "1" or "0") .. wm.runes[i].currentType end
    return s
end

local prevMain, prevSig, acted = nil, nil, true
local t0 = now()
local DT = 0.1
local lastOff = 0
local nextSwing, rng = 0, 12345
local function rand() rng = (rng * 1103515245 + 12345) % 2147483648; return rng / 2147483648 end
while now() - t0 < DURATION do
    wm.advanceTime(DT)
    -- Fallen Crusader: golpes melee cada 0.4 s (dos armas), 8% de proc, "Unholy Strength" 15 s (con --esperar)
    if WAITBUFF and now() >= nextSwing then
        nextSwing = now() + 0.4
        if rand() < 0.08 then
            setAura("player", "Unholy Strength", 15)
            if LOG then print(string.format("%6.1fs  ** proc Unholy Strength", now() - t0)) end
        end
        RC.BuffWait:Scan(now())
    end
    -- en AoE se reaplican las plagas a los demas con Pestilence; aca solo cuenta el objetivo
    local st = RC.State:Update(now())
    st.inCombat = true
    st.aoeCount = AOE and 4 or 1
    st.aoePlateCount = AOE and 4 or 0
    if AOE then RC.State.data.dk.aoeDiseasedCount = (stats.pestAt and now() - stats.pestAt < 21) and 4 or 1 end
    st.isWaiting, st.reason, st.waitTime = false, nil, nil
    local b = RC.Profiles:GetActiveEvaluator()
    local main = b.evaluatorMain(st)
    local waiting = st.isWaiting
    local reason = st.reason
    st.isWaiting = false
    local off = b.evaluatorOff(st)
    local offWaiting = st.isWaiting
    if LOG and off ~= stats.lastOffShown then
        print(string.format("%6.1fs  (icono chico: %s)", now() - t0, tostring(off)))
        stats.lastOffShown = off
    end
    local key = tostring(main) .. (waiting and "~" or "")
    local sig = runeSig()
    if prevMain and key ~= prevMain and not acted and sig == prevSig then
        stats.flips = stats.flips + 1
        if #stats.flipLog < 40 then
            local cds = ""
            for i = 1, 6 do local r = wm.runes[i]; cds = cds .. string.format("%.1f ", r.ready and 0 or (r.readyAt - now())) end
            stats.flipLog[#stats.flipLog + 1] = string.format("%6.1fs  %s -> %s  (%s)  gcd=%.1f rp=%d runas=[%s] dnd=%.1f",
                now() - t0, prevMain, key, tostring(reason), math.max(0, gcdUntil - now()), rp(), cds, cdRem("DND"))
        end
    end
    prevMain, prevSig, acted = key, sig, false

    -- uptimes
    if auraRem("target", "Frost Fever") > 0 then stats.up.ff = stats.up.ff + DT end
    if auraRem("target", "Blood Plague") > 0 then stats.up.bp = stats.up.bp + DT end
    if auraRem("player", "Desolation") > 0 then stats.up.des = stats.up.des + DT end
    if auraRem("pet", "Ghoul Frenzy") > 0 then stats.up.gf = stats.up.gf + DT end
    if cdRem("DND") <= 0 and now() >= gcdUntil and not canUse("DND") then stats.dndLate = stats.dndLate + DT end

    -- off-GCD: una cada 0.3 s como maximo
    if offWaiting then -- luacheck: ignore 542
        -- el icono chico esta esperando (por ejemplo un buff para la Gargola): no se aprieta nada
    elseif off and A[off] and A[off].gcd == false and now() - lastOff >= 0.3 and canUse(off) then
        if LOG then print(string.format("%6.1fs  [off] %s", now() - t0, off)) end
        use(off); lastOff = now(); acted = true
    elseif off and A[off] and A[off].gcd ~= false and now() >= gcdUntil and canUse(off) then
        -- burst del icono chico que usa GCD (Unholy Presence, Gargola, Blood Presence): el jugador lo tira apenas sale
        if LOG then print(string.format("%6.1fs  [chico] %s", now() - t0, off)) end
        use(off); acted = true
    end
    if main and not waiting and now() >= gcdUntil and A[main] and canUse(main) then
        if LOG then
            local rs = ""
            for i = 1, 6 do local r = wm.runes[i]; rs = rs .. (r.ready and "*" or ".") end
            print(string.format("%6.1fs  %-5s rp=%3d runas=%s  des=%4.1f ff=%4.1f bp=%4.1f dnd=%4.1f  %s", now() - t0, main,
                rp(), rs, auraRem("player", "Desolation"), auraRem("target", "Frost Fever"),
                auraRem("target", "Blood Plague"), cdRem("DND"), tostring(reason)))
        end
        use(main); acted = true
    end
end

local function pct(x) return string.format("%3d%%", math.floor(x / DURATION * 100 + 0.5)) end
print(string.format("\n%s  %ds  %s  %s  burst %s", PRESET, DURATION, AOE and "AoE (4)" or "un objetivo",
    BOSS and "jefe" or "no jefe", BURST))
print(string.format("Uptime: Frost Fever %s  Blood Plague %s  Desolation %s  Ghoul Frenzy %s", pct(stats.up.ff),
    pct(stats.up.bp), pct(stats.up.des), pct(stats.up.gf)))
print(string.format("DnD listo pero sin runas: %.1f s   Cambios de opinion sin apretar nada: %d", stats.dndLate, stats.flips))
local keys = {}
for k in pairs(stats.uses) do keys[#keys + 1] = k end
table.sort(keys)
local parts = {}
for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. stats.uses[k] end
print("Usos: " .. table.concat(parts, " "))
print("Gargola a los: " .. (#stats.garg > 0 and table.concat(stats.garg, ", ") .. " s" or "nunca"))
if #stats.flipLog > 0 then
    print("Cambios de opinion (primeros):")
    for _, l in ipairs(stats.flipLog) do print("  " .. l) end
end
