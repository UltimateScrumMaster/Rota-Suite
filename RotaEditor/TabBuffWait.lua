-- RotaEditor/TabBuffWait.lua — Pestana "Esperar buffs" (RotaCore/BuffWait.lua)
--
-- Antes de un cooldown largo que copia el poder de ataque al usarlo (hoy: la Gargola del DK Unholy), esperar unos
-- segundos un buff elegido: por nombre, por ID o varios IDs, de la tabla propia o de los buffs que tenes ahora.
local RotaEditor = _G.RotaEditor or {}
_G.RotaEditor = RotaEditor
local RotaCore = _G.RotaCore

local TabBuffWait = {
    container = nil,
    -- Busqueda por nombre (como WeakAuras): el juego no busca hechizos por nombre, asi que se recorren los IDs de
    -- estos rangos de a poco (STEP por frame) y se guardan los que tienen ese nombre. 925xxxx-926xxxx son hechizos
    -- propios de Rebuffed (por ejemplo las versiones de Meteorite Whetstone).
    SEARCH_RANGES = { { 1, 90000 }, { 9200000, 9300000 } },
    STEP = 4000,
    MAX_ICONS = 12,
    ROWS = 4,
    found = {},      -- [nombre] = { ids = { ... }, done = bool }
}
RotaEditor.TabBuffWait = TabBuffWait

local function BW() return RotaCore and RotaCore.BuffWait end

--- Arranca (o retoma desde el principio) la busqueda de los nombres que todavia no se buscaron
function TabBuffWait:StartSearch()
    local pending = false
    for _, e in ipairs((BW() and BW().entries) or {}) do
        if e.name and not self.found[e.name] then
            self.found[e.name] = { ids = {}, done = false }
            pending = true
        end
    end
    if pending then self.cursor = { range = 1, id = self.SEARCH_RANGES[1][1] } end
end

--- Un paso de la busqueda (OnUpdate): STEP IDs. Devuelve true si termino.
function TabBuffWait:SearchStep()
    local cur = self.cursor
    if not cur or not _G.GetSpellInfo then return true end
    local budget = self.STEP
    while budget > 0 do
        local range = self.SEARCH_RANGES[cur.range]
        if not range then break end
        if cur.id > range[2] then
            cur.range = cur.range + 1
            local nextRange = self.SEARCH_RANGES[cur.range]
            if nextRange then cur.id = nextRange[1] end
        else
            local name = _G.GetSpellInfo(cur.id)
            local f = name and self.found[name]
            if f and not f.done and #f.ids < self.MAX_ICONS then f.ids[#f.ids + 1] = cur.id end
            cur.id = cur.id + 1
            budget = budget - 1
        end
    end
    if not self.SEARCH_RANGES[cur.range] then
        for _, f in pairs(self.found) do f.done = true end
        self.cursor = nil
        return true
    end
    return false
end

function TabBuffWait:Init(parent)
    local c = _G.CreateFrame("Frame", "RotaEditorTabBuffWaitFrame", parent)
    c:SetAllPoints(parent)
    self.container = c

    local help = RotaEditor.CreateHelp(c, "Antes de un cooldown largo que copia tu poder de ataque al usarlo (hoy: la "
        .. "Gárgola del DK Unholy), espera unos segundos a que aparezca un buff tuyo; si ya está, no puede llegar a "
        .. "tiempo o pasa el máximo, lo usa igual. Los IDs se buscan en db.whitemane.gg (Frostmourne > Spells).", 720)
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


    local function Add(text)
        if BW() then BW():Add(text) end
        self:Refresh()
    end
    self.Add = Add
    local known = {}
    for _, k in ipairs((BW() and BW().KNOWN) or {}) do known[#known + 1] = { text = k.label, value = k.text } end
    local knownLabel, knownDD = RotaEditor.CreateDropDown(c, "RotaEditorBuffWaitKnown", "Agregar de la tabla:", known,
        nil, Add, 300)
    knownLabel:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -16)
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

    -- Vista previa (como WeakAuras): una fila por buff de la lista, con el icono de cada hechizo que coincide
    self.status = RotaEditor.CreateHelp(c, "", 720)
    self.status:SetPoint("TOPLEFT", curLabel, "BOTTOMLEFT", 0, -16)
    self.rows = {}
    local prev = self.status
    for r = 1, self.ROWS do
        local row = _G.CreateFrame("Frame", nil, c)
        row:SetSize(720, 26)
        row:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, r == 1 and -4 or -2)
        row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
        row.label:SetWidth(200)
        row.label:SetJustifyH("LEFT")
        row.icons = {}
        for i = 1, self.MAX_ICONS do
            local b = _G.CreateFrame("Button", nil, row)
            b:SetSize(24, 24)
            b:SetPoint("LEFT", row, "LEFT", 204 + (i - 1) * 26, 0)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetAllPoints(b)
            b:SetScript("OnEnter", function(btn)
                if not (btn.spellId and _G.GameTooltip) then return end
                _G.GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
                if _G.GameTooltip.SetHyperlink then _G.GameTooltip:SetHyperlink("spell:" .. btn.spellId) end
                _G.GameTooltip:AddLine("ID: " .. btn.spellId, 0.6, 0.8, 1)
                _G.GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
            row.icons[i] = b
        end
        row.more = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.more:SetPoint("LEFT", row, "LEFT", 204 + self.MAX_ICONS * 26, 0)
        self.rows[r] = row
        prev = row
    end
    c:SetScript("OnUpdate", function()
        if self.cursor then
            if self:SearchStep() then self:RefreshPreview() end
        end
    end)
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
    self:StartSearch()
    self:RefreshPreview()
end

--- Filas con los iconos de cada buff de la lista (por ID: ese hechizo; por nombre: todos los que se llaman asi)
function TabBuffWait:RefreshPreview()
    local bw = BW()
    if not (self.rows and bw) then return end
    local n, active, now = #bw.entries, 0, (_G.GetTime and _G.GetTime()) or 0
    for _, e in ipairs(bw.entries) do if (e.expires or 0) > now then active = active + 1 end end
    self.status:SetText(n == 0 and "|cFFAAAAAANo hay buffs en la lista: el addon no espera.|r"
        or string.format("|cFFAAAAAA%d en la lista, %d activos ahora. Con el mouse sobre un icono ves el hechizo y su ID; el "
            .. "tiempo mínimo entre activaciones se aprende solo.|r", n, active))
    for r, row in ipairs(self.rows) do
        local e = bw.entries[r]
        local ids, note = {}, ""
        if e then
            if e.ids then
                for id in pairs(e.ids) do ids[#ids + 1] = id end
                table.sort(ids)
            else
                local f = self.found[e.name]
                if f then for _, id in ipairs(f.ids) do ids[#ids + 1] = id end end
                if f and not f.done then note = "|cFFAAAAAAbuscando...|r"
                elseif #ids == 0 then note = "|cFFFF6666no hay ningún hechizo con ese nombre|r" end
            end
            local label = e.label
            if e.ids and #ids == 1 then
                local name = _G.GetSpellInfo and _G.GetSpellInfo(ids[1])
                if name and name ~= tostring(ids[1]) then label = name .. " (" .. ids[1] .. ")" end
            end
            row.label:SetText(label)
            row:Show()
        else
            row:Hide()
        end
        for i, b in ipairs(row.icons) do
            local id = ids[i]
            local icon = id and _G.GetSpellInfo and select(3, _G.GetSpellInfo(id))
            if id then
                b.spellId, b.iconPath = id, icon or "Interface\\Icons\\INV_Misc_QuestionMark"
                b.tex:SetTexture(b.iconPath)
                b:Show()
            else
                b.spellId = nil
                b:Hide()
            end
        end
        if #ids > self.MAX_ICONS then note = "+" .. (#ids - self.MAX_ICONS) end
        row.more:SetText(note)
    end
end

return TabBuffWait
