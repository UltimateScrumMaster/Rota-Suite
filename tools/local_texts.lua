-- tools/local_texts.lua — Cambia textos del juego en una copia local (la usa deploy.sh)
--
-- El repo tiene los textos del juego en español neutro. Si querés otra variante en TU juego (por ejemplo
-- rioplatense), poné los reemplazos en .textos-locales.tsv (fuera de git), uno por línea:
--   texto del repo<TAB>texto en tu juego
-- deploy.sh copia los addons y después corre esto sobre la copia; el repo no se toca.
-- Uso: lua5.1 tools/local_texts.lua archivo.tsv carpeta1 [carpeta2 ...]

local function Plain(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

local function ReadPairs(path)
    local pairs_ = {}
    for line in io.lines(path) do
        if line ~= "" and not line:match("^#") then
            local from, to = line:match("^([^\t]+)\t(.*)$")
            if from then pairs_[#pairs_ + 1] = { from = from, to = to, hits = 0 } end
        end
    end
    return pairs_
end

local function LuaFiles(dir)
    local out = {}
    local p = io.popen('find "' .. dir .. '" -name "*.lua" -type f 2>/dev/null')
    if p then
        for f in p:lines() do out[#out + 1] = f end
        p:close()
    end
    return out
end

--- Aplica los reemplazos a los .lua de las carpetas. Devuelve la lista de reemplazos y cuántos archivos cambió.
local function Apply(tsv, dirs)
    local list = ReadPairs(tsv)
    local changed = 0
    for _, dir in ipairs(dirs) do
        for _, file in ipairs(LuaFiles(dir)) do
            local fh = assert(io.open(file, "rb"))
            local src = fh:read("*a")
            fh:close()
            local new = src
            for _, r in ipairs(list) do
                local n
                new, n = new:gsub(Plain(r.from), (r.to:gsub("%%", "%%%%")))
                r.hits = r.hits + n
            end
            if new ~= src then
                fh = assert(io.open(file, "wb"))
                fh:write(new)
                fh:close()
                changed = changed + 1
            end
        end
    end
    return list, changed
end

if arg and arg[1] and arg[2] then
    local dirs = {}
    for i = 2, #arg do dirs[#dirs + 1] = arg[i] end
    local list, changed = Apply(arg[1], dirs)
    local missing = 0
    for _, r in ipairs(list) do
        if r.hits == 0 then
            missing = missing + 1
            print("[AVISO] Texto local sin uso (cambió en el repo?): " .. r.from)
        end
    end
    print(string.format("[OK] Textos locales: %d reemplazos, %d archivos cambiados, %d sin uso", #list, changed, missing))
end

return { Apply = Apply }
