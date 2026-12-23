# Arquitectura

## Flujo

```
OnUpdate (20 veces por segundo)
  └─ State:Update()            estado del tick en una tabla única (recursos, auras, CDs, runas, enemigos)
       └─ provider de la clase  completa state.dk / state.rog / state.dru ... (sin crear tablas)
  └─ lista prepull (si el botón Pre-Pull está armado) en lugar de main, hasta el pull
  └─ lista main                 reglas en orden: la primera que devuelve una habilidad va al icono grande
  └─ lista off                  igual, para el icono chico (fuera del GCD)
  └─ UI:UpdateDisplay()         iconos, espiral de espera, motivo (modo aprendizaje)
```

## Piezas

| Archivo | Qué hace |
|---|---|
| `RotaCore/State.lua` | estado por tick, conteo de enemigos (placas y registro de combate), providers de clase, reloj de golpes blancos del jugador (del registro de combate; el de 3.3.5 no dice la mano, se asigna a la que ya debía golpear) |
| `RotaCore/Sandbox.lua` | entorno donde corren las reglas: funciones generales, funciones de clase (`AddHelper`), errores aislados (una regla que falla 3 veces se apaga) |
| `RotaCore/Compiler.lua` | convierte un preset en las funciones que evalúan sus listas |
| `RotaCore/Spells.lua` | catálogo alias -> hechizo, IDs del servidor y cambios manuales de ID; `ResolveRacial` apunta `RACIAL` a la racial del libro |
| `RotaCore/Profiles.lua` | builds registradas, rotaciones custom por personaje, guardado en `RotaCoreDB` |
| `RotaCore/RotaCore.lua` | carga del módulo de clase, elección de build, ciclo de evaluación, comandos `/rota` |
| `RotaCore/UI.lua`, `Options.lua`, `Minimap.lua` | HUD, panel de opciones, botón del minimapa |
| `RotaCore/CodeGen.lua`, `ParserLua.lua` | pasan un preset a texto y de vuelta (pestaña Código del editor) |
| `RotaCore/Snapshot.lua` | graba situaciones reales del juego para usarlas como tests |
| `RotaCore/Glyphs.lua` | glifos de cada build (`preset.glyphs`): detección, apagado por personaje hasta cambiar de talentos, `glyphOn()` |
| `RotaCore/BuffWait.lua` | qué cooldown espera qué buff: lista del jugador por cooldown (nombre / IDs), tabla propia, buffs leídos en UNIT_AURA, tiempo mínimo entre procs aprendido, el compilador lo aplica a cualquier regla (`HoldForBuff`), `alignWait()` para las que manejan su propia espera; la ventana de espera se reinicia al entrar y salir de combate |
| `RotaCore/Prepull.lua` | botón Pre-Pull: arma una vez la lista `prepull` y la corta al entrar en combate, al terminarse o por tiempo; opcional, lo arma el temporizador de pull de DBM |
| `RotaClass_<CLASE>/` | provider de estado, detección de build, funciones propias y `Presets.lua` con las builds |
| `RotaEditor/` | editor en el juego (se carga al abrirlo): todo lo que cambia lo que sugiere. Reglas, Código, Ajustes (`TabSettings.lua`), Esperar buffs (`TabBuffWait.lua`, con vista previa de iconos y búsqueda por nombre en los IDs, de a poco por frame), IDs de hechizos, Ayuda; `ToggleBar.lua` arma la barra de habilidades situacionales |
| `RotaProbe/` | escaneo de hechizos, talentos y APIs del servidor |

## Un preset

```lua
{
    meta = { id = "dru_feral_pve", class = "DRUID", requires = { "MANGLE", "BERSERK" },
             prepullLead = 4, prepullNote = "...", ... },               -- prepull*: tooltip del botón Pre-Pull
    spells = { RIP = { name = "Rip", defaultId = 49800 }, ... },  -- alias -> hechizo
    vars = { maintainFF = 1, ... },                                -- ajustes que lee var("nombre")
    options = { { name = "Mi opción", desc = "...", on = false } }, -- casillas de la build que lee option("Mi opción")
    glyphs = { omen = { name = "Glyph of Omen of Clarity", spell = 16864, desc = "..." } },  -- toggles: glyphOn("omen")
    lists = { main = { regla, ... }, off = { ... }, prepull = { ... } },  -- prepull es opcional (botón Pre-Pull)
}
```

Cada regla es `RotaCore.Rule(id, alias, descripción, código)`. El código corre en el sandbox y devuelve un alias,
nada (sigue la siguiente), `false` (corta la lista) o `wait(alias, segundos)`.

**Burst y objetos:** `State:Update` resuelve `state.burstMode` (true/false) desde el ajuste ON / OFF / AUTO (AUTO =
jefe en el objetivo, o cooldown de burst tirado a mano con la opción `burstCascade`). Pociones, guantes y racial
apagados en Opciones van a `State.blocked`, que miran las funciones de disponibilidad.

**Situacionales:** una regla marcada `situational` (`RotaCore.Situational(R(...))`), de Burst (`isBurst`) o que pide
un alias de burst tiene una casilla en el editor. Lo apagado se guarda aparte de la rotación, en
`RotaCoreDB.charRuleOff[pj][build]` (`Profiles:GetRuleOff` / `SetRuleOff`), y el compilador deja esas reglas
deshabilitadas (y saltea su habilidad en el opener) al compilar.

## Contratos

- **Cero basura en el hot path:** providers, reglas y evaluadores no crean tablas, closures ni strings por tick.
  `tools/golden.lua check` lo mide en todas las builds.
- **Solo API de 3.3.5a** (Lua 5.1). Las APIs propias de Rebuffed se usan con detección y `pcall`
  (`docs/REBUFFED_API.md`).
- **Rotaciones v1:** cada build conserva su versión anterior como `<id>_v1` (gancho al evaluador del módulo),
  usable con la casilla "Usar la rotación vieja". Se borran en la versión 2.0.0.

## Changelog del servidor

`tools/changelog.lua` baja https://whitemane.gg/en/changelog?type=frostmourne (los datos vienen en el atributo `props`
del componente de la página, como JSON), se queda con las entradas del reino `frostmourne` posteriores a la fecha
"revisado hasta" de `docs/REBUFFED.md` y arma un reporte: secciones de clases y lo que habla de raciales o de todas
las clases. `.github/workflows/changelog.yml` lo corre cada 2 días y abre, actualiza o cierra un issue con la etiqueta
`changelog`.

## Copia local (deploy.sh)

`deploy.sh` copia los addons a la carpeta del juego (ruta en `WOW_ADDONS_DIR` o `.wow-addons-path`). El repo trae los
textos del juego en español neutro; si existe `.textos-locales.tsv` (fuera de git, una línea por texto:
`texto del repo<TAB>texto local`), `tools/local_texts.lua` los cambia solo en esa copia y avisa los que ya no
encuentra.

## Pruebas

`tools/wowmock.lua` imita la API del juego (runas del DK en el orden del cliente: Blood, Unholy, Frost).
`tools/dksim.lua` juega una pelea del DK Unholy siguiendo las sugerencias, para ver cambios de opinión y DnD
atrasado. `tools/test_runner.lua` corre los tests. `tools/golden.lua` reproduce
200 situaciones por build (`tools/scenario.lua` arma cada una en el mock) y compara con lo grabado en
`tools/golden/`.
