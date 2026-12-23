-- RotaEditor/ToggleBar.lua — Barra de habilidades situacionales (pestañas Bloques y Código)
--
-- Una casilla por cada regla situacional de la build (Compiler.IsSituational: marcadas situational, de Burst, o que
-- piden Gárgola, pociones, guantes, racial...). Sacar la tilde deja de sugerir esa regla: se guarda por personaje y
-- por build (Profiles:SetRuleOff), sin tocar la rotación ni convertirla en custom.
-- Debajo, las opciones propias de la build (Profiles:OptionDefs): las que declara el preset y cualquier
-- option("Nombre") que aparezca en el código de una regla. Se guardan igual, con Profiles:SetOption.
local RotaEditor = _G.RotaEditor or {}
_G.RotaEditor = RotaEditor
local RotaCore = _G.RotaCore

local PER_ROW, CELL_W, CELL_H, TITLE_H = 4, 152, 22, 18
local LIST_PREFIX = { prepull = "Pre-pull: " }

local function StyleCheck(cb)
    cb:SetSize(20, 20)
    if cb.SetNormalTexture then
        cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
        cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
        cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
        cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    end
end

--- Reglas situacionales de una build, en orden: main, off, pre-pull
local function SituationalRules(ir)
    local out = {}
    local Compiler = RotaCore and RotaCore.Compiler
    if not (ir and ir.lists and Compiler and Compiler.IsSituational) then return out end
    for _, listName in ipairs({ "main", "off", "prepull" }) do
        for _, rule in ipairs(ir.lists[listName] or {}) do
            if rule.id and Compiler.IsSituational(rule) then
                out[#out + 1] = { rule = rule, list = listName }
            end
        end
    end
    return out
end
RotaEditor.SituationalRules = SituationalRules

local function Label(entry, seen)
    local alias = entry.rule.action or entry.rule.id
    local name = alias
    local Spells = RotaCore and RotaCore.Spells
    if Spells and Spells.GetInfo then
        local n = Spells:GetInfo(alias)
        if n then name = n end
    end
    -- La racial es la que tengas en el libro (Rebuffed deja elegirla): si no tenes ninguna ofensiva, decirlo
    if alias == "RACIAL" and Spells and Spells.racialName == false then name = "Racial (no tienes)" end
    name = (LIST_PREFIX[entry.list] or "") .. name
    seen[name] = (seen[name] or 0) + 1
    if seen[name] > 1 then name = name .. " (" .. seen[name] .. ")" end
    if #name > 22 then name = name:sub(1, 20) .. ".." end
    return name
end

--- Crea la barra. bar:SetRules(storeIR, sourceIR) la arma: storeIR = build donde se guarda lo apagado (la activa),
-- sourceIR = de donde salen las reglas (por defecto la misma; la pestaña Código pasa lo que hay escrito).
-- bar.onChange se llama al tocar una casilla. bar.height = alto que ocupa (0 si no hay reglas situacionales).
function RotaEditor.CreateToggleBar(parent, width)
    local bar = _G.CreateFrame("Frame", nil, parent)
    bar:SetSize(width or (PER_ROW * CELL_W), TITLE_H)
    bar.height = 0
    bar.checks = {}

    local title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetFontObject(GameFontNormal)
    title:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    title:SetText("|cFFFFFF00Habilidades situacionales:|r |cFFBBBBBBdesmarca la casilla para que no la sugiera|r")
    bar.title = title
    local optTitle = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    optTitle:SetFontObject(GameFontNormal)
    optTitle:SetText("|cFFFFFF00Opciones de esta build:|r |cFFBBBBBBcambian cómo se usan sus habilidades|r")
    bar.optTitle = optTitle

    local function GetCheck(i)
        local cb = bar.checks[i]
        if cb then return cb end
        cb = _G.CreateFrame("CheckButton", nil, bar)
        StyleCheck(cb)
        local label = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        cb.label = label
        if cb.RegisterForClicks then cb:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
        cb:SetScript("OnClick", function(b, button)
            -- Clic derecho: mostrar la regla en su lista (no cambia la casilla)
            if button == "RightButton" then
                b:SetChecked(not b:GetChecked())
                if bar.onShowList and b.list then bar.onShowList(b.list) end
                return
            end
            local store = bar.storeIR
            if store and b.optionName then
                RotaCore.Profiles:SetOption(store, b.optionName, b:GetChecked())
            elseif store and b.ruleId and RotaCore.Profiles and RotaCore.Profiles.SetRuleOff then
                RotaCore.Profiles:SetRuleOff(store, b.ruleId, not b:GetChecked())
            end
            if bar.onChange then bar.onChange() end
        end)
        cb:SetScript("OnEnter", function(b)
            if not _G.GameTooltip then return end
            _G.GameTooltip:SetOwner(b, "ANCHOR_TOP")
            _G.GameTooltip:AddLine(b.label:GetText() or "", 1, 1, 0)
            if b.note then _G.GameTooltip:AddLine(b.note, 1, 1, 1, true) end
            if b.optionName then
                _G.GameTooltip:AddLine("Se guarda para este personaje y esta build. En Código: option(\"" .. b.optionName
                    .. "\")", 0.7, 0.7, 0.7, true)
                _G.GameTooltip:Show()
                return
            end
            local listName = RotaEditor.LIST_NAME and RotaEditor.LIST_NAME[b.list]
            if listName then
                _G.GameTooltip:AddLine("Está en la lista: " .. listName .. (bar.onShowList and " (clic derecho para verla)" or ""),
                    0.6, 0.8, 1, true)
            end
            _G.GameTooltip:AddLine("Marcada: la rotación la sugiere cuando corresponde. Desmarcada: nunca. "
                .. "Se guarda para este personaje y esta build.", 0.7, 0.7, 0.7, true)
            _G.GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
        bar.checks[i] = cb
        return cb
    end

    function bar:SetRules(storeIR, sourceIR)
        self.storeIR = storeIR
        local entries = SituationalRules(sourceIR or storeIR)
        local off = (storeIR and RotaCore.Profiles and RotaCore.Profiles.GetRuleOff
            and RotaCore.Profiles:GetRuleOff(storeIR)) or {}
        local options = (storeIR and RotaCore.Profiles and RotaCore.Profiles.OptionDefs
            and RotaCore.Profiles:OptionDefs(storeIR, sourceIR)) or {}
        local seen, y = {}, 0
        local function Place(first, count)   -- grilla de casillas debajo de un titulo que esta en y
            for k = 1, count do
                local cb = GetCheck(first + k)
                local row, col = math.floor((k - 1) / PER_ROW), (k - 1) % PER_ROW
                cb:ClearAllPoints()
                cb:SetPoint("TOPLEFT", self, "TOPLEFT", col * CELL_W, -(y + TITLE_H + row * CELL_H))
                cb:Show()
            end
            if count > 0 then y = y + TITLE_H + math.ceil(count / PER_ROW) * CELL_H + 4 end
        end
        Place(0, #entries)
        for i, e in ipairs(entries) do
            local cb = self.checks[i]
            cb.ruleId, cb.note, cb.list, cb.optionName = e.rule.id, e.rule.note, e.list, nil
            cb.label:SetText(Label(e, seen))
            cb:SetChecked(not off[e.rule.id])
        end
        optTitle:ClearAllPoints()
        optTitle:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
        Place(#entries, #options)
        for i, d in ipairs(options) do
            local cb = self.checks[#entries + i]
            cb.ruleId, cb.note, cb.list, cb.optionName = nil, d.desc, nil, d.name
            cb.label:SetText(d.name)
            cb:SetChecked(RotaCore.Profiles:OptionValue(storeIR, d))
        end
        for i = #entries + #options + 1, #self.checks do self.checks[i]:Hide() end
        self.count = #entries
        self.height = y
        self:SetHeight(math.max(y, 1))
        if #entries > 0 then title:Show() else title:Hide() end
        if #options > 0 then optTitle:Show() else optTitle:Hide() end
        if y > 0 then self:Show() else self:Hide() end
    end

    return bar
end

return RotaEditor
