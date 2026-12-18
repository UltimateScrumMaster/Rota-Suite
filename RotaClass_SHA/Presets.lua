-- RotaClass_SHA/Presets.lua — Shaman RotationIR Presets (WoW 3.3.5a)
-- Cada preset es un gancho al motor del modulo (RotaClass_SHA.lua) + sus variables de ajuste.
local RotaCore = _G.RotaCore or {}
_G.RotaCore = RotaCore

local Presets = {}

local function S(name, id)
    return { name = name, defaultId = id, overrideId = nil, matchById = false }
end

local function RacialSpell()
    local race
    if _G.UnitRace then
        local _, r = _G.UnitRace("player")
        race = r
    end
    if race == "Troll" then return S("Berserking", 26297) end
    if race == "Draenei" then return S("Gift of the Naaru", 59547) end
    return S("Blood Fury", 33697)
end

local function CommonSpells()
    return {
        LB = S("Lightning Bolt", 49238),       CL = S("Chain Lightning", 49271),
        LVB = S("Lava Burst", 60043),          FS = S("Flame Shock", 49233),
        ES = S("Earth Shock", 49231),          TS = S("Thunderstorm", 59159),
        EM = S("Elemental Mastery", 16166),    FET = S("Fire Elemental Totem", 2894),
        TOW = S("Totem of Wrath", 57722),      MAGMA = S("Magma Totem", 58734),
        FN = S("Fire Nova", 61657),            SS = S("Stormstrike", 17364),
        LL = S("Lava Lash", 60103),            FSPIRIT = S("Feral Spirit", 51533),
        SR = S("Shamanistic Rage", 30823),     LS = S("Lightning Shield", 49281),
        WS = S("Water Shield", 57960),         FTW = S("Flametongue Weapon", 58790),
        WFW = S("Windfury Weapon", 58804),     FRS = S("Frost Shock", 49236),
        GLOVES = S("Hyperspeed Acceleration", 54758),
        RACIAL = RacialSpell(),
    }
end

local function Hook(id, action, note, fnName)
    return {
        id = id,
        enabled = true,
        type = "customLua",
        action = action,
        note = note,
        code = "if state." .. fnName .. " then return state." .. fnName .. "(state) end\nreturn nil",
    }
end

local R = RotaCore.Rule

local function GlovesRacial(prefix)
    return R(prefix .. "_gloves", "GLOVES", "Guantes", [[
if combat() and burst() and gloves() then return "GLOVES" end
]]), R(prefix .. "_racial", "RACIAL", "Racial", [[
if combat() and burst() and ready("RACIAL") then return "RACIAL" end
]])
end

-- Datos del modulo en "sha": flameShock (segundos de tu Flame Shock), maelstrom (stacks), fireTotem (nombre del
-- totem de fuego o nil), fireElemental, magma, lightningShield, waterShield, mainImbue, offImbue, dualWield, moving.
-- Flame Shock, Earth Shock y Frost Shock comparten cooldown: ready("ES") dice si hay shock disponible.

-- 1. ELEMENTAL (Wowhead)
Presets.SHA_ELEMENTAL_PVE = {
    meta = {
        id = "sha_elemental_pve",
        name = "Elemental Shaman PvE",
        shortName = "[ELE]",
        class = "SHAMAN",
        spec = "Elemental",
        buildType = "elemental",
        schema = 1,
        interface = 30300,
    },
    spells = CommonSpells(),
    vars = {
        aoeTargets = 3,
        thunderstormMana = 60,    -- Thunderstorm por mana debajo de este %
        fireElemental = 1,        -- 1: sugerir Fire Elemental Totem con Burst ON
    },
    lists = {
        main = {
            R("ele_moving", "FRS", "En movimiento: Flame Shock si se cayo, si no Frost Shock", [[
if sha.moving and ready("ES") then
    if sha.flameShock <= gcd() and known("FS") then return "FS" end
    if known("FRS") then return "FRS" end
end
]]),
            R("ele_aoe", "CL", "AoE: Magma > Fire Nova > Chain Lightning > Flame Shock > Lava Burst > Thunderstorm > Lightning Bolt", [[
if aoe() then
    if not sha.fireTotem and ready("MAGMA") then return "MAGMA" end
    if sha.fireTotem and not sha.fireElemental and ready("FN") then return "FN" end
    if ready("CL") then return "CL" end
    if sha.flameShock <= gcd() and ready("ES") and known("FS") then return "FS" end
    if sha.flameShock > gcd() + 1.5 and ready("LVB") then return "LVB" end
    if powerPct() < var("thunderstormMana", 60) and ready("TS") then return "TS" end
    return "LB"
end
]]),
            R("ele_fs", "FS", "Flame Shock", [[
if sha.flameShock <= gcd() and ready("ES") and known("FS") then return "FS" end
]]),
            R("ele_lvb", "LVB", "Lava Burst si Flame Shock sigue puesto al terminar el casteo", [[
if sha.flameShock > gcd() + 1.5 and ready("LVB") then return "LVB" end
]]),
            R("ele_ts", "TS", "Thunderstorm por mana", [[
if powerPct() < var("thunderstormMana", 60) and ready("TS") then return "TS" end
]]),
            R("ele_tow", "TOW", "Totem of Wrath si no hay totem de fuego", [[
if combat() and not sha.fireTotem and ready("TOW") then return "TOW" end
]]),
            R("ele_lb", "LB", "Lightning Bolt", [[
return "LB"
]]),
        },
        off = {
            R("ele_shield", "WS", "Water Shield (o Lightning Shield; con buffs equivalentes, tu Earth Shield)", [[
if sha.waterShield <= 0 and sha.lightningShield <= 0 and not (equivBuffs() and myBuff("Earth Shield") > 0)
    and ready("WS") then
    return "WS"
end
]]),
            R("ele_imbue", "FTW", "Fuera de combate: Flametongue Weapon", [[
if not combat() and not sha.mainImbue and known("FTW") then return "FTW" end
]]),
            RotaCore.Situational(R("ele_em", "EM", "Elemental Mastery", [[
if combat() and burst() and ready("EM") then return "EM" end
]])),
            RotaCore.Situational(R("ele_fet", "FET", "Fire Elemental Totem (var fireElemental)", [[
if combat() and burst() and var("fireElemental", 1) == 1 and not sha.fireElemental and ready("FET") then return "FET" end
]])),
            GlovesRacial("ele"),
        },
    },
}

-- 2. ENHANCEMENT (Wowhead)
Presets.SHA_ENHANCEMENT_PVE = {
    meta = {
        id = "sha_enhancement_pve",
        name = "Enhancement Shaman PvE",
        shortName = "[ENH]",
        class = "SHAMAN",
        spec = "Enhancement",
        buildType = "enhancement",
        schema = 1,
        interface = 30300,
    },
    spells = CommonSpells(),
    vars = {
        aoeTargets = 3,
        maelstromMin = 5,          -- stacks de Maelstrom Weapon para Lightning Bolt / Chain Lightning instantaneo
        weaveMin = 3,              -- lightning weaving (opcion en Ajustes): desde cuantos stacks castear entre golpes
        weaveMargin = 0.3,         -- segundos de sobra antes del golpe (reaccion + latencia)
        shamanisticRageMana = 100, -- Shamanistic Rage con mana <= este %; 100 = a cooldown (Wowhead)
        fireElemental = 1,
    },
    lists = {
        main = {
            R("enh_aoe_totems", "MAGMA", "AoE: Magma Totem, despues Fire Nova", [[
if aoe() then
    if not sha.fireTotem and ready("MAGMA") then return "MAGMA" end
    if sha.fireTotem and not sha.fireElemental and ready("FN") then return "FN" end
end
]]),
            R("enh_maelstrom", "LB", "Maelstrom Weapon lleno: Lightning Bolt (Chain Lightning en AoE)", [[
if sha.maelstrom >= var("maelstromMin", 5) then
    if (aoe() or var("weaveCL", 0) == 1) and ready("CL") then return "CL" end
    return "LB"
end
]]),
            R("enh_weave", "LB", "Lightning weaving (opcion en Ajustes): 3-4 Maelstrom, solo si el casteo termina antes "
                .. "del proximo golpe blanco", [[
local m = sha.maelstrom
if weave() and m >= var("weaveMin", 3) and m < var("maelstromMin", 5) and combat() and not sha.moving then
    local spell = ((aoe() or var("weaveCL", 0) == 1) and ready("CL")) and "CL" or "LB"
    local ct = castTime(spell)
    -- descontado por el juego, nunca pasa de base * (1 - 0.2 * stacks) (el haste solo lo baja); si pasa, el juego no
    -- descuenta el Maelstrom y se descuenta aca
    if ct > (spell == "CL" and 2.0 or 2.5) * (1 - 0.2 * m) + 0.01 then ct = ct * (1 - 0.2 * m) end
    local extra = var("weaveMargin", 0.3) + latency()
    -- Lightning Bolt no entra: Chain Lightning castea mas rapido (Ouro, WeakAura de Ralgathor)
    if spell == "LB" and gcd() + ct + extra >= swingIn() and ready("CL") then
        local c2 = castTime("CL")
        if c2 > 2.0 * (1 - 0.2 * m) + 0.01 then c2 = c2 * (1 - 0.2 * m) end
        if c2 > 0 and gcd() + c2 + extra < swingIn() then spell, ct = "CL", c2 end
    end
    -- la espera (enh_weave_wait) usa la misma cuenta: su 0 es cuando esta regla pide el casteo
    if ct > 0 then showWeave(ct + extra, spell) end
    -- el casteo arranca cuando termina el GCD
    if ct > 0 and gcd() + ct + extra < swingIn() then
        say("Lightning weaving: el casteo termina antes del proximo golpe")
        return spell
    end
end
]]),
            R("enh_ss", "SS", "Stormstrike", [[
if ready("SS") then return "SS" end
]]),
            R("enh_fs", "FS", "Flame Shock", [[
if ready("ES") and sha.flameShock <= gcd() and known("FS") then return "FS" end
]]),
            R("enh_es", "ES", "Earth Shock (antes que Magma y Lightning Shield, como wowsims)", [[
if ready("ES") then return "ES" end
]]),
            R("enh_magma", "MAGMA", "Magma Totem", [[
if combat() and not sha.fireTotem and ready("MAGMA") then return "MAGMA" end
]]),
            R("enh_ls", "LS", "Lightning Shield (con buffs equivalentes: Water Shield o tu Earth Shield alcanzan)", [[
if sha.lightningShield <= 0 and known("LS")
    and not (equivBuffs() and (sha.waterShield > 0 or myBuff("Earth Shield") > 0)) then
    return "LS"
end
]]),
            R("enh_fn", "FN", "Fire Nova", [[
if sha.fireTotem and not sha.fireElemental and ready("FN") then return "FN" end
]]),
            R("enh_ll", "LL", "Lava Lash", [[
if ready("LL") then return "LL" end
]]),
            R("enh_weave_wait", "LB", "Lightning weaving: nada para apretar y la ventana despues del proximo golpe "
                .. "alcanza: esperar el golpe (cuenta regresiva) y castear en 0", [[
if weaveNeed > 0 and combat() and not sha.moving then
    local open, len = nextWindow()
    if open > 0 and len > weaveNeed then
        say("Lightning weaving: castea cuando la cuenta llegue a 0 (despues del golpe)")
        return wait(weaveSpell or "LB", open)
    end
end
]]),
            R("enh_wait", "SS", "Nada listo: esperar Stormstrike", [[
return wait("SS")
]]),
        },
        off = {
            R("enh_imbues", "WFW", "Fuera de combate: Windfury Weapon (o Flametongue con doble Flametongue en Ajustes) y "
                .. "Flametongue en la otra mano", [[
if not combat() then
    if not sha.mainImbue and doubleFT() and known("FTW") then return "FTW" end
    if not sha.mainImbue and known("WFW") then return "WFW" end
    if sha.dualWield and not sha.offImbue and known("FTW") then return "FTW" end
end
]]),
            R("enh_sr", "SR", "Shamanistic Rage (var shamanisticRageMana; 100 = a cooldown)", [[
if combat() and powerPct() <= var("shamanisticRageMana", 100) and ready("SR") then return "SR" end
]]),
            RotaCore.Situational(R("enh_spirit", "FSPIRIT", "Feral Spirit", [[
if combat() and burst() and ready("FSPIRIT") then return "FSPIRIT" end
]])),
            RotaCore.Situational(R("enh_fet", "FET", "Fire Elemental Totem (var fireElemental)", [[
if combat() and burst() and var("fireElemental", 1) == 1 and not sha.fireElemental and ready("FET") then return "FET" end
]])),
            GlovesRacial("enh"),
        },
    },
}
Presets.SHA_ELEMENTAL_PVE_V1 = RotaCore.V1Of(Presets.SHA_ELEMENTAL_PVE, {
    main = { Hook("sha_ele_main", "LB", "Elemental Shaman: prioridad principal", "evaluateShaElemental") },
    off = { Hook("sha_ele_off", "EM", "Elemental Shaman: escudos, imbue y cooldowns", "evaluateShaElementalOff") },
})
Presets.SHA_ENHANCEMENT_PVE_V1 = RotaCore.V1Of(Presets.SHA_ENHANCEMENT_PVE, {
    main = { Hook("sha_enh_main", "SS", "Enhancement Shaman: prioridad principal", "evaluateShaEnhancement") },
    off = { Hook("sha_enh_off", "FSPIRIT", "Enhancement Shaman: imbues y cooldowns", "evaluateShaEnhancementOff") },
})

-- Pre-pull (boton Pre-Pull, una vez)
Presets.SHA_ELEMENTAL_PVE.lists.prepull = {
    RotaCore.PrepullPotion("caster"),
    R("ele_pre_lb", "LB", "Lightning Bolt precasteado", [[
if known("LB") then return "LB" end
]]),
}
Presets.SHA_ELEMENTAL_PVE.meta.prepullLead = 3
Presets.SHA_ELEMENTAL_PVE.meta.prepullNote = "Poción y Lightning Bolt unos 3 s antes."
Presets.SHA_ENHANCEMENT_PVE.lists.prepull = {
    R("enh_pre_spirit", "FSPIRIT", "Feral Spirit mientras te acercas", [[
if ready("FSPIRIT") then return "FSPIRIT" end
]]),
    RotaCore.PrepullPotion("melee"),
}
Presets.SHA_ENHANCEMENT_PVE.meta.prepullLead = 3
Presets.SHA_ENHANCEMENT_PVE.meta.prepullNote = "Feral Spirit y poción unos 3 s antes."

-- Hechizos de talento sin los que la build no funciona: si falta alguno, RotaCore avisa una vez por chat
Presets.SHA_ELEMENTAL_PVE.meta.requires = { "TS" }
Presets.SHA_ENHANCEMENT_PVE.meta.requires = { "SS" }   -- Lava Lash no: hay builds sin el talento

-- Variantes de Mejora para probar el weaving (las ideas del consejo con los 4 videos, Wowhead y la WeakAura). Misma
-- base; cambia el orden de las reglas y algunas variables. /rota castlog compara lo que pidio con lo que tiraste.
local function DeepCopy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = DeepCopy(v) end
    return c
end
local function EnhVariant(id, name, short, order, vars)
    local p = DeepCopy(Presets.SHA_ENHANCEMENT_PVE)
    p.meta.id, p.meta.name, p.meta.shortName = id, name, short
    local byId = {}
    for _, r in ipairs(p.lists.main) do byId[r.id] = r end
    p.lists.main = {}
    for _, rid in ipairs(order) do p.lists.main[#p.lists.main + 1] = byId[rid] end
    for k, v in pairs(vars or {}) do p.vars[k] = v end
    return p
end
-- Ouro: weave debajo de Stormstrike y Flame Shock; la espera del weave antes que Earth Shock
local OURO = { "enh_aoe_totems", "enh_maelstrom", "enh_ss", "enh_fs", "enh_weave", "enh_weave_wait", "enh_es",
    "enh_magma", "enh_ls", "enh_fn", "enh_ll", "enh_wait" }
Presets.SHA_ENH_OURO_PVE = EnhVariant("sha_enh_ouro_pve", "Enhancement Shaman PvE (weave Ouro)", "[EOU]", OURO)
-- Chain Lightning primero (tambien en single target y con 5 stacks): castea mas rapido, entra mas seguido
Presets.SHA_ENH_CL_PVE = EnhVariant("sha_enh_cl_pve", "Enhancement Shaman PvE (weave CL)", "[ECL]", OURO,
    { weaveCL = 1 })
-- Weave solo con 4 stacks (Holderhek: "mucho mas facil a 4 que a 3")
Presets.SHA_ENH_4_PVE = EnhVariant("sha_enh_4_pve", "Enhancement Shaman PvE (weave a 4)", "[EW4]", OURO,
    { weaveMin = 4 })
-- Sin weave: solo con 5 stacks (para comparar)
Presets.SHA_ENH_NOWEAVE_PVE = EnhVariant("sha_enh_noweave_pve", "Enhancement Shaman PvE (sin weave)", "[ENW]",
    { "enh_aoe_totems", "enh_maelstrom", "enh_ss", "enh_fs", "enh_es", "enh_magma", "enh_ls", "enh_fn", "enh_ll",
        "enh_wait" })

if RotaCore.Profiles and RotaCore.Profiles.RegisterPreset then
    for _, key in ipairs({ "SHA_ELEMENTAL_PVE", "SHA_ENHANCEMENT_PVE" }) do
        RotaCore.Profiles:RegisterPreset(Presets[key])
        RotaCore.Profiles:RegisterPreset(Presets[key .. "_V1"])
    end
    for _, key in ipairs({ "SHA_ENH_OURO_PVE", "SHA_ENH_CL_PVE", "SHA_ENH_4_PVE", "SHA_ENH_NOWEAVE_PVE" }) do
        RotaCore.Profiles:RegisterPreset(Presets[key])
    end
end

return Presets
