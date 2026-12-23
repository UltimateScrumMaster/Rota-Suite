# Contexto para asistentes de IA

Leé esto antes de tocar código. Las reglas de `CONTRIBUTING.md` también aplican.

## Qué es

Addon de sugerencias de rotación para WoW 3.3.5a (Interface 30300, Lua 5.1), servidor privado Frostmourne Rebuffed.
Cada 0.05 s (20 Hz) se actualiza un estado y se evalúan dos listas de reglas: `main` (icono grande, habilidades en
GCD) y `off` (icono chico, cooldowns fuera de GCD).

## Mapa

| Ruta | Qué hay |
|---|---|
| `RotaCore/State.lua` | estado por tick (`stateData`, tabla única preasignada); providers de cada clase; reloj de golpes blancos del jugador (`State:SwingIn`, helper `swingIn()`; `State:ShowDot` para el panel de DoTs, lo llaman los módulos de Brujo y Sacerdote) |
| `RotaCore/Sandbox.lua` | entorno de las reglas: funciones generales (`ready`, `mana`, `targetType`, ...) y `Sandbox:AddHelper` |
| `RotaCore/Compiler.lua` | compila un preset a evaluadores; `RotaCore.Rule`, `RotaCore.Situational`, `RotaCore.Flatten`, `RotaCore.V1Of`; `Compiler.IsSituational` |
| `RotaCore/Profiles.lua` | presets registrados, rotaciones custom por personaje, selector v1 |
| `RotaCore/RotaCore.lua` | carga de clase/build, `UpdateAndEvaluate`, comandos `/rota`, `CheckRequires` |
| `RotaCore/UI.lua`, `Options.lua`, `Minimap.lua` | HUD, panel de opciones (solo lo del addon en sí: pantalla, build, AoE, Burst, diagnóstico), botón del minimapa |
| `RotaCore/Snapshot.lua` | captura de "situaciones" del juego (para tests) y comparador v1/nueva |
| `RotaCore/Glyphs.lua` | toggles de glifos por build (`preset.glyphs`, `glyphOn()`), apagado por personaje hasta cambiar de talentos |
| `RotaCore/BuffWait.lua` | qué cooldown espera qué buff (`alignWait(alias[, buffs, max])`); tabla propia `KNOWN`; buffs leídos en UNIT_AURA |
| `RotaCore/Prepull.lua` | botón Pre-Pull: lista `prepull` una vez, cortada por combate, fin de lista o tiempo |
| `RotaClass_<X>/RotaClass_<X>.lua` | datos de la clase: IDs, provider de estado (`state.dk`, `state.rog`...), detección de build, funciones propias para reglas |
| `RotaClass_<X>/Presets.lua` | las builds: catálogo de hechizos, `vars`, `meta.requires`, listas de reglas |
| `RotaEditor/` | editor en el juego: todo lo que cambia lo que sugiere (Reglas, Código, Ajustes = `TabSettings.lua`, Esperar buffs = `TabBuffWait.lua`), IDs, Ayuda; carga bajo demanda. `ToggleBar.lua`: barra de casillas de situacionales y opciones de la build |
| `tools/wowmock.lua` | mock de la API de WoW para correr todo offline |
| `tools/test_runner.lua` | tests (un solo script) |
| `tools/golden.lua`, `tools/scenario.lua`, `tools/golden/` | referencias: 200 situaciones por build y lo que sugiere |
| `deploy.sh`, `tools/local_texts.lua` | copia al juego; aplica `.textos-locales.tsv` (fuera de git) solo a esa copia |
| `tools/dksim.lua` | simulador de pelea del DK Unholy: sigue las sugerencias y mide uptime, DnD atrasado, cambios de opinión y Gárgola |
| `tools/changelog.lua`, `.github/workflows/changelog.yml` | cambios de clases del changelog de Rebuffed sin revisar (por pantalla; el workflow abre un issue cada 2 días) |
| `docs/FUNCIONES.md` | funciones para escribir reglas |
| `docs/REBUFFED.md` | cambios de clases del servidor respecto de WotLK original |
| `PROJECT_STATE.md` | qué hace hoy el addon y qué falta |

## Cómo es una regla

```lua
R("ret_cons", "CONS", "Consecration con mana >= 40%", [[
if ready("CONS") and mana() >= 40 then return "CONS" end
]]),
```

- La primera regla que devuelve un alias del catálogo gana. Sin `return` se pasa a la siguiente.
- `return false` corta la lista. `return wait("X", seg)` muestra la habilidad "esperando".
- Nombres sin definir caen al estado: `dru.rip`, `rog.cp`, `runes.bloodReady`, `power` (ojo: `power` es una
  función; usá `power()`).
- Glifos que cambian un poco la rotación: declaralos en `preset.glyphs` con `name` (en inglés), `spell` (ID del
  hechizo que el glifo modifica: con eso se detecta "Glyph of"/"Glifo de" + el nombre traducido por el cliente) y,
  si los conocés, `ids` (IDs del hechizo del glifo). Preguntá `glyphOn("clave")` en las
  reglas (no `glyph()`, que ignora el toggle). Si un glifo cambia mucho la rotación, es otra build. Un test falla si
  `glyphOn` usa una clave que no está en `preset.glyphs`.
- `lists.prepull` (opcional): solo lo de antes del pull. Poné `meta.prepullLead` (segundos) y `meta.prepullNote`
  (texto del tooltip). El pre-pull no lo frena Burst OFF. La poción es un objeto: usá `potion("SPEED_POT")` /
  `potion("WILD_POT")` o `RotaCore.PrepullPotion("melee"|"caster")`, nunca `ready`.
- Reglas de burst o situacionales: una habilidad por regla (así cada una tiene su casilla en el editor) y marcadas con
  `RotaCore.Situational(R(...))` o `situational = true`. Las de `isBurst` y las que piden un alias de burst
  (`GARG`, `AOTD`, pociones, guantes, `RACIAL`, `ERW`...) ya cuentan. Lo que el jugador apaga se guarda en
  `RotaCoreDB.charRuleOff[pj][build]` (`Profiles:SetRuleOff`) y el compilador deshabilita esas reglas al compilar:
  el tick no paga nada.
- Burst: `settings.burstMode` es `true` (ON), `false` (OFF) o `"AUTO"`; `State:Update` lo resuelve en
  `state.burstMode` (siempre true/false: AUTO = jefe en el objetivo, `State:IsBossTarget`). Las reglas usan `burst()`;
  `targetBoss()`, `dk.targetIsBoss` y `wl.isBoss` usan el mismo detector.
  Leé y cambiá el ajuste con `RotaCore.BurstSetting()` / `RotaCore.SetBurst(modo)`, no a mano.
- Pociones, guantes y racial apagados en Opciones quedan en `State.blocked` (alias): `hasSpell`, `spellReady`,
  `gloves()` y `potion()` los dan por no disponibles. Una regla nueva que pida una racial con alias propio funciona sola
  si el nombre del hechizo está en `RACIAL_NAMES` (`RotaCore/State.lua`).
- `RACIAL` no depende de la raza (Rebuffed deja elegirla): `Spells:ResolveRacial` lo apunta a la racial ofensiva del
  libro al compilar y al escanear el libro. El `RACIAL` de `Presets.lua` es solo el valor antes de escanear.
- Opciones propias de una build (lightning weaving, doble Flametongue, panel de DoTs, buffs equivalentes...): se declaran en
  `preset.options = { { name, desc, on = false si arranca desmarcada, old = ajuste global viejo } }` y la regla pregunta
  `option("Nombre")`. Salen como casillas en la barra de Reglas y Código, solo para esa build; cualquier `option("X")` en
  el código de una regla también crea la suya. Se guardan en `RotaCoreDB.charOptions[pj][build]`
  (`Profiles:SetOption`, `OptionDefs`, `RefreshOptions`). Nombre de hasta 22 letras (entra en la casilla).
- Buffs equivalentes: una regla que mantiene un buff de daño acepta el de maná/defensa solo con
  `equivBuffs()` (opción "Buffs de maná/defensa", desmarcada por defecto; declarala en `options`), p. ej.
  `not (equivBuffs() and myBuff("Earth Shield") > 0)`. Desmarcada, la regla tiene que dar lo mismo que antes.
- Esperar buffs (apagado por defecto): el jugador elige por cooldown qué buff espera. El compilador lo aplica solo a lo que
  pida cualquier regla (`HoldForBuff`): en `main` sigue con la regla que viene; en `off` prueba los otros cooldowns y, si no
  hay, muestra `WAITBUFF`. Una regla que llama `alignWait("ALIAS"[, buffs, max, all])` maneja su propia espera (hoy solo
  `uh_off_garg`, que espera antes de Unholy Presence). Apagado, todo da lo mismo que antes. La tabla propia de buffs es `BuffWait.KNOWN`
  (`RotaCore/BuffWait.lua`): IDs verificados en https://db.whitemane.gg (API `entities/spell/<id>`). Se guarda en
  `RotaCoreDB.charBuffWait[pj][build].cds[alias]`; `Profiles:SetActiveProfile` recarga la lista de la build nueva. La ventana
  de espera se reinicia al entrar y al salir de combate (`BuffWait:ResetWindows`) y al usar ese hechizo (`OnCast`). La espera del icono chico se ve
  aparte (`state.offWaiting`): gris, borde ámbar y segundos; `RotaCore.BurstLog` (`/rota burstlog`) anota cada cambio
  del icono chico en filas reusadas. `RotaCore.CastLog` (`/rota castlog`) anota cada casteo en combate (SENT/SUCCEEDED)
  con lo que pedían los iconos y los stacks de Maelstrom; `State.swing.late` cuenta golpes que llegaron > 0.3 s tarde.
- Pestaña Código: el encabezado de cada regla es `-- [customLua: id] [disabled] [burst] [situacional] [accion=X] -- nota`
  y las listas van con `-- @list: main|off|prepull`. Si agregás un campo a las reglas, que sobreviva esa ida y vuelta.
- Dónde va cada ajuste (lo pidió el dueño): lo propio de una clase o build, como opción de la build o variable en Reglas /
  Código, nunca en Ajustes; lo general que cambia lo que sugiere (pociones, guantes, racial, glifos, rotación vieja), en
  `RotaEditor/TabSettings.lua`; en Opciones solo lo del addon en sí (pantalla, build, modo AoE, cooldowns largos, modo
  aprendizaje, diagnóstico). Todo comportamiento nuevo tiene que poder tocarse desde el código de una regla.
- Los cooldowns de burst van en `off` (icono chico) aunque usen GCD (Gárgola, Unholy Presence / Blood Presence de la
  Gárgola, Avenging Wrath...): el jugador decide cuándo tirarlos y `main` sigue con la rotación normal (lo pidió el
  dueño; en `main` cortaban la rotación aunque no quisiera tirar burst). Si el burst necesita un recurso, `main`
  lo reserva (ej. `reserveU`: una runa Unholy para Unholy Presence mientras la Gárgola está lista).
- Runas del DK en el cliente: slots 1-2 Blood, 3-4 Unholy, 5-6 Frost (`wowmock` y el generador del golden siguen ese
  orden).
- La lógica compleja de una clase va en una función del módulo registrada con `Sandbox:AddHelper` y documentada en
  `docs/FUNCIONES.md` (ej. predicción de runas del DK). Una función devuelve datos o el alias a mostrar; la
  prioridad tiene que quedar visible en las reglas.

## Restricciones duras

- **Lua 5.1 / WoW 3.3.5a**: sin `goto`, sin `//`, sin APIs de retail (`C_Spell`, `UnitAura` con filtros nuevos...).
  Si una API no está en `tools/wowmock.lua`, probablemente no existe en 3.3.5a: verificalo.
- **Cero asignaciones en el hot path**: nada de `{}`, closures ni concatenación de strings dentro de reglas,
  providers, evaluadores ni en lo que la pantalla actualiza cada tick (`UI:UpdateDisplay`, `UI:UpdateButtonStates`):
  armá el texto solo cuando cambia. Tablas reusables a nivel de módulo. `golden.lua check` falla si una build crea
  basura y un test mide la de la pantalla. En `tools/wowmock.lua`, que los métodos de frames tampoco creen tablas
  (en Lua 5.1 una función `function(...) end` crea la tabla `arg` en cada llamada).
- **No editar** `tools/golden/*.lua` a mano. Si cambiás lo que sugiere una build a propósito:
  `lua5.1 tools/golden.lua update <preset>` (conserva las situaciones y lista los casos que cambiaron). No uses
  `record --force` en builds existentes.
- **No tocar** presets `*_v1` ni los evaluadores viejos (`Evaluate*`) de los módulos.
- **Fuente de rotaciones**: guías de Wowhead WotLK + `docs/REBUFFED.md`. Para ver qué cambió en el servidor desde la
  última revisión: `lua5.1 tools/changelog.lua`; al pasarlo a `docs/REBUFFED.md`, actualizá su fecha "revisado hasta".
- Textos que se ven en el juego (opciones, tooltips, chat, notas de reglas, ayuda del editor): español neutro con
  "tú" (tienes, puedes, desmarca), sin voseo ni modismos rioplatenses ("enemigo", no "bicho"; "aquí", no "acá";
  "marcar/desmarcar", no "tildar"), y sin jerga técnica. Lo usa gente de toda Latinoamérica y España. `README.md` y
  `docs/USER_GUIDE.md` también van en neutro (los leen los jugadores). Comentarios del código y el resto de los
  markdowns siguen en el tono del proyecto. El dueño juega con una variante local (`.textos-locales.tsv`,
  la aplica `deploy.sh`): si cambiás un texto del juego que está ahí, avisale que actualice esa línea.
- Un local por variable: el archivo de tests ya está cerca del límite de 200 locales del chunk principal; meté
  suites nuevas dentro de una función.

## Verificar

```bash
lua5.1 tools/test_runner.lua
lua5.1 tools/golden.lua check
luacheck .
```

Las tres tienen que pasar. Si `golden.lua check` marca diferencias en una build que no tocaste, el cambio rompió
algo compartido (núcleo, sandbox, mocks): arreglalo, no regrabes.
