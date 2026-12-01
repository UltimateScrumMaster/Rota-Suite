-- tools/changelog.lua — Cambios de clases del changelog de Rebuffed (Frostmourne) que todavía no se revisaron
--
-- Lee https://whitemane.gg/en/changelog?type=frostmourne (los datos vienen dentro de la página, en el atributo
-- props de su componente), se queda con las entradas del reino frostmourne posteriores a la fecha
-- "revisado hasta AAAA-MM-DD" de docs/REBUFFED.md y arma un reporte en markdown con las secciones de clases y lo que
-- habla de raciales o de todas las clases.
--
-- Uso:
--   lua5.1 tools/changelog.lua                     reporte por pantalla (baja la página con curl)
--   lua5.1 tools/changelog.lua --out reporte.md    escribe el archivo solo si hay cambios nuevos
--   lua5.1 tools/changelog.lua --since 2026-11-01  otra fecha de corte
--   lua5.1 tools/changelog.lua --file pagina.html  sin bajar nada (para probar)
-- Después de pasar los cambios a docs/REBUFFED.md (y a las reglas), actualizá ahí la fecha "revisado hasta".

local URL = "https://whitemane.gg/en/changelog?type=frostmourne"
local REALM = "frostmourne"

-- JSON mínimo (objetos, listas, textos con escapes, números, true/false/null) -----------------------------------
local function Utf8(cp)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
    return string.char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
end

local ESC = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

local function DecodeJSON(s)
    local pos = 1
    local function ws() pos = s:find("[^ \t\r\n]", pos) or #s + 1 end
    local value
    local function str()
        local out, i = {}, pos + 1
        while true do
            local c = s:sub(i, i)
            if c == "" then error("texto sin cerrar en " .. pos) end
            if c == '"' then pos = i + 1; return table.concat(out) end
            if c == "\\" then
                local e = s:sub(i + 1, i + 1)
                if e == "u" then
                    local cp = tonumber(s:sub(i + 2, i + 5), 16)
                    if cp >= 0xD800 and cp <= 0xDBFF and s:sub(i + 6, i + 7) == "\\u" then
                        local lo = tonumber(s:sub(i + 8, i + 11), 16)
                        cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
                        i = i + 6
                        out[#out + 1] = string.char(0xF0 + math.floor(cp / 262144), 0x80 + math.floor(cp / 4096) % 64,
                            0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
                    else
                        out[#out + 1] = Utf8(cp)
                    end
                    i = i + 6
                else
                    out[#out + 1] = ESC[e] or e
                    i = i + 2
                end
            else
                local j = s:find('["\\]', i) or #s + 1
                out[#out + 1] = s:sub(i, j - 1)
                i = j
            end
        end
    end
    function value()
        ws()
        local c = s:sub(pos, pos)
        if c == "{" then
            local obj = {}
            pos = pos + 1; ws()
            if s:sub(pos, pos) == "}" then pos = pos + 1; return obj end
            while true do
                ws()
                local k = str()
                ws(); pos = pos + 1 -- ':'
                obj[k] = value()
                ws()
                local d = s:sub(pos, pos); pos = pos + 1
                if d == "}" then return obj end
            end
        elseif c == "[" then
            local arr = {}
            pos = pos + 1; ws()
            if s:sub(pos, pos) == "]" then pos = pos + 1; return arr end
            while true do
                arr[#arr + 1] = value()
                ws()
                local d = s:sub(pos, pos); pos = pos + 1
                if d == "]" then return arr end
            end
        elseif c == '"' then
            return str()
        elseif s:sub(pos, pos + 3) == "true" then pos = pos + 4; return true
        elseif s:sub(pos, pos + 4) == "false" then pos = pos + 5; return false
        elseif s:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil
        else
            local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
            if not num or num == "" then error("JSON raro en " .. pos .. ": " .. s:sub(pos, pos + 20)) end
            pos = pos + #num
            return tonumber(num)
        end
    end
    return value()
end

local function Unescape(s)
    return (s:gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"))
end

-- El componente guarda cada valor como [0, valor] y cada lista como [1, [...]]
local function Unwrap(x)
    if type(x) ~= "table" then return x end
    if x[1] == 1 and type(x[2]) == "table" and #x == 2 then
        local out = {}
        for i, v in ipairs(x[2]) do out[i] = Unwrap(v) end
        return out
    end
    if x[1] == 0 and #x <= 2 then return Unwrap(x[2]) end
    local out = {}
    for k, v in pairs(x) do out[k] = Unwrap(v) end
    return out
end

--- Entradas del changelog desde el HTML de la página
local function Entries(html)
    local best
    for p in html:gmatch('props="([^"]*)"') do
        if not best or #p > #best then best = p end
    end
    if not best then return nil, "la página no trae datos (¿cambió el sitio?)" end
    local ok, data = pcall(DecodeJSON, Unescape(best))
    if not ok or type(data) ~= "table" or not data.entries then return nil, "no se pudo leer: " .. tostring(data) end
    return Unwrap(data.entries)
end

-- Fuera de la seccion de clases solo interesa lo que toca raciales o a todas las clases (nombrar una clase al pasar,
-- como "Druid flights" o "Sunfury Warlocks", no es un cambio de clase)
local function Mentions(text)
    local t = text:lower()
    return (t:find("racial") or t:find("all classes") or t:find("every class")) and true or false
end

local function Links(text)
    return (text:gsub("%[(%a+)=(%d+)%]", "[%1 %2](https://www.wowhead.com/wotlk/%1=%2)"):gsub("%s+$", ""))
end

--- Reporte markdown de los cambios de clases posteriores a `since` (nil si no hay)
local function Report(entries, since)
    local out, count = {}, 0
    table.sort(entries, function(a, b) return (a.date or "") < (b.date or "") end)
    for _, e in ipairs(entries) do
        if e.realm == REALM and (e.date or "") > since then
            local lines = {}
            for _, sec in ipairs(e.sections or {}) do
                local h = sec.heading or ""
                local isClass = (h == "Classes" or h == "Class")
                for _, sub in ipairs(sec.subSections or {}) do
                    if isClass then
                        lines[#lines + 1] = "### " .. (sub.heading or h)
                        for _, it in ipairs(sub.items or {}) do lines[#lines + 1] = "- " .. Links(it.text or "") end
                    end
                end
                local own = {}
                for _, it in ipairs(sec.items or {}) do
                    if isClass or Mentions(it.text or "") then own[#own + 1] = "- " .. Links(it.text or "") end
                end
                if #own > 0 then
                    lines[#lines + 1] = "### " .. h
                    for _, l in ipairs(own) do lines[#lines + 1] = l end
                end
            end
            if #lines > 0 then
                count = count + 1
                out[#out + 1] = "## " .. e.date
                for _, l in ipairs(lines) do out[#out + 1] = l end
                out[#out + 1] = ""
            end
        end
    end
    if count == 0 then return nil end
    table.insert(out, 1, "Cambios de clases en el changelog de Frostmourne posteriores a " .. since
        .. " (la fecha \"revisado hasta\" de `docs/REBUFFED.md`). Fuente: " .. URL .. "\n")
    out[#out + 1] = "Para cerrar esto: pasar lo que cambia la rotación a `docs/REBUFFED.md` y a las reglas, y actualizar "
        .. "ahí la fecha \"revisado hasta\"."
    return table.concat(out, "\n"), count
end

local function SinceFromDocs(path)
    local f = io.open(path or "docs/REBUFFED.md")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s:match("revisado hasta (%d%d%d%d%-%d%d%-%d%d)")
end

local M = { DecodeJSON = DecodeJSON, Entries = Entries, Report = Report, SinceFromDocs = SinceFromDocs }

if arg and arg[0] and arg[0]:find("changelog%.lua$") then
    local opts, i = {}, 1
    while arg[i] do
        if arg[i]:sub(1, 2) == "--" then opts[arg[i]:sub(3)] = arg[i + 1]; i = i + 2 else i = i + 1 end
    end
    local html
    if opts.file then
        local f = assert(io.open(opts.file, "rb")); html = f:read("*a"); f:close()
    else
        local p = io.popen('curl -sL --max-time 60 -A "Mozilla/5.0" "' .. URL .. '"')
        html = p and p:read("*a") or ""
        if p then p:close() end
    end
    local since = opts.since or SinceFromDocs() or "0000-00-00"
    local entries, err = Entries(html or "")
    if not entries then
        io.stderr:write("[ERROR] " .. err .. "\n")
        os.exit(1)
    end
    local report, n = Report(entries, since)
    if not report then
        print("[OK] Sin cambios de clases nuevos desde " .. since)
    elseif opts.out then
        local f = assert(io.open(opts.out, "w")); f:write(report, "\n"); f:close()
        print(string.format("[NUEVO] %d entradas con cambios de clases desde %s -> %s", n, since, opts.out))
    else
        print(report)
    end
end

return M
