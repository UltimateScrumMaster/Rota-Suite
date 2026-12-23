# Funciones para escribir rotaciones

Cada rotación es una lista de reglas, de arriba hacia abajo. La primera regla que devuelve una habilidad gana.

```lua
-- Consecration solo con 40% de mana o más
if ready("CONS") and mana() >= 40 then return "CONS" end
```

- `return "ALIAS"`: sugiere esa habilidad. Los alias están en el catálogo del preset (`spells`).
- Sin `return`: la regla no aplica y se pasa a la siguiente.
- `return false`: corta la lista. No se mira ninguna regla más.
- `return wait("ALIAS", segundos)`: muestra la habilidad "esperando", con espiral y segundos en el icono.
- Para guardar un valor: `local m = mana()`.
- Una regla de burst o situacional (que el jugador puede querer no usar) va con `RotaCore.Situational(R(...))`: el
  editor le pone una casilla para dejar de sugerirla. Las de Burst (`isBurst`) y las que piden Gárgola, Army,
  pociones, guantes, racial o ERW ya la tienen solas. En la pestaña Código es la marca `[situacional]`.
- Una build puede tener una lista `prepull`: la muestra el botón Pre-Pull una vez y termina al entrar en combate.
  Ahí solo va lo de antes del pull (poción, precasteos, Army of the Dead); lo de después va en `main` / `off`.
- La poción es un objeto, no un hechizo: usá `potion("SPEED_POT")` o `potion("WILD_POT")`, que devuelve el alias si
  se puede usar o `nil`. Para la lista prepull está `RotaCore.PrepullPotion("melee")` / `("caster")` en el preset.
- Lo que el jugador apaga en Opciones (pedir pociones, guantes o racial) ya lo resuelven `potion()`, `gloves()`,
  `ready()` y `known()`: dan "no disponible". `RACIAL` es la racial ofensiva del libro de hechizos, no la de la raza.

## Generales (todas las clases)

| Función | Devuelve |
|---|---|
| `ready("X")` | conocida y fuera de cooldown al terminar el GCD |
| `known("X")` | la conocés |
| `cd("X")` | segundos de cooldown (0 = lista) |
| `gcd()` | segundos que faltan del GCD |
| `castTime("X")` | tiempo de casteo real en segundos, con haste (0 si es instantáneo) |
| `mana()` | % de mana (0 en clases sin mana) |
| `rage()`, `energy()`, `runic()` | valor de ira, energía, poder rúnico |
| `power()`, `powerPct()` | recurso principal: valor y % |
| `combo()` | combo points en el objetivo |
| `hp()` | % de vida propia |
| `targetHP()` | % de vida del objetivo |
| `targetType()` | `"Undead"`, `"Demon"`, `"Beast"`, `"Humanoid"`, `"Elemental"`, `"Dragonkin"`, `"Giant"`, `"Mechanical"`, `"Critter"` (también con el cliente en español) |
| `targetBoss()` | el objetivo es un jefe: en banda solo el que el juego marca como jefe; en mazmorra también calavera o élite 2 niveles arriba tuyo; afuera, jefe o calavera. El mismo detector que Burst AUTO |
| `buff("Nombre")` o `buff(ID)` | segundos que le quedan a un buff tuyo (con el ID funciona en cualquier idioma del cliente) |
| `buffStacks("Nombre")` | stacks de un buff |
| `debuff("Nombre")` | segundos de un debuff tuyo en el objetivo |
| `debuffStacks("Nombre")` | stacks de un debuff tuyo |
| `debuffAny("Nombre")` | segundos de un debuff de cualquiera (ej. Faerie Fire de otro druida) |
| `myBuff("Nombre")` | segundos de un buff tuyo puesto por vos (ej. tu Earth Shield, no el de otro chamán) |
| `option("Nombre")` | casilla propia de la build, arriba de Reglas y Código (`option("Nombre", false)` arranca desmarcada). Usarla en una regla ya crea la casilla; para darle explicación, declararla en `preset.options`. Hoy: "Lightning weaving", "Siempre con 3 cargas", "Sumar latencia", "Doble Flametongue" (Chamán Mejora). `weave()` y `doubleFT()` siguen andando en rotaciones custom viejas |
| `latency()` | tu latencia en segundos (la del juego) |
| `wl.immolate` (Brujo) | lo que le queda a tu Immolate; la regla lo renueva cuando le queda el casteo (`castTime("IMM")`) más el GCD, sin cortar el último tick |
| `totemHitting()` | hay tótem de fuego del Chamán y le pega a tu objetivo (o todavía no se sabe). Falso si Magma no lo toca en 4.5 s o si tu última Fire Nova no pegó |
| `needMagma()` | no hay tótem de fuego, o es un Magma que no le pega a tu objetivo mientras peleas cuerpo a cuerpo. Con el Fire Elemental afuera siempre es falso |
| `swingIn()` | segundos hasta tu próximo golpe blanco, de cualquier mano; 0 si no se sabe (sin golpes recientes o fuera de rango) |
| `equivBuffs()` | la build tiene marcada la opción "Buffs de maná/defensa": aceptar uno de esos en lugar del de daño (desmarcada por defecto) |
| `aoe()` | modo AoE activo |
| `enemies()` | enemigos contados para el AoE |
| `combat()` | en combate |
| `moving()` | te estás moviendo |
| `channeling()` | estás canalizando (Army of the Dead, Mind Flay...) |
| `itemCount(ID)` | cuántos tenés de un objeto en las bolsas, ej. `itemCount(40211)` para Potion of Speed |
| `potion("SPEED_POT")` / `potion("WILD_POT")` | la poción si está lista (la tenés, sin cooldown y sin su buff), si no `nil`: `local p = potion("SPEED_POT") if p then return p end` |
| `alignWait("ALIAS")` | segundos que conviene esperar un buff antes de usar esa habilidad (0 = usarla ya). Así, usa lo elegido para ese cooldown en Editar rotación > Esperar buffs; `alignWait("ALIAS", "Unholy Strength; 71401, 71541", 5)` lleva en la regla los buffs y el máximo en segundos (un `true` al final: esperar todos a la vez). `local h = alignWait("GARG") if h > 0 then return wait("WAITBUFF", h) end`. Solo hace falta si la regla quiere manejar su propia espera: a las demás se la aplica el compilador sola |
| `burst()` | usar cooldowns largos ahora: Burst ON, o AUTO con un jefe en el objetivo (o con un cooldown tirado a mano, si está esa opción) |
| `gloves()` | guantes de ingeniero listos |
| `glyph("Nombre")` | tenés el glifo puesto (sin importar los toggles) |
| `glyphOn("clave")` | el glifo de la build (`preset.glyphs`) está puesto y no lo apagaste en Opciones: usá esta para cambiar la rotación |
| `talent("Nombre")` | tenés al menos 1 punto en el talento |
| `var("nombre", defecto)` | variable del preset (se ajusta en el editor) |
| `say("texto")` | motivo que se ve en modo aprendizaje |
| `soonest("A", "B")` | de esas habilidades, la que sale antes de cooldown |

Además, cada clase deja sus datos en una tabla: `pal`, `dk`, `war`, `rog`, `dru`, `sha`, `wl`, `mag`, `pri`, `hun`. Ejemplos: `dru.rip` (segundos de tu Rip), `rog.cp`, `war.rage`, `runes.bloodReady`. El comentario arriba de cada preset lista los campos.

## Por clase

| Clase | Funciones |
|---|---|
| Paladín | `judgement()` (Judgement listo, con anti-traba), `reckoning()` |
| DK | `unholy()` y `frost()` (contexto de la evaluación), `canCast(b, f, u)`, `runeDeficit(b, f, u)`, `runeWait("blood"/"unholy"/"frost")`, `keepsRune(tipo, segundos)`, `canWithRunes(segundos, b, f, u, guardarBlood)`, `grace(tipo)`, `bloodTapFor("X")`, `bloodTapReady()`, `healthOK()`, `longFight()`, `lastPestilence()` |
| Guerrero | `opWeaving()` (build Fury con Overpower), `shatteringReady()`, `spellReady("X")` |
| Pícaro | `show("X")` (marca "esperando" si falta energía), `canAfford("X")`, `needExpose()` |
| Druida | `catCost("X")`, `poolFor("X")`, `shredLeavesFor(segundos, "X")` |
| Brujo | `curse(defecto)`, `lifeTapNeeded()`, `shadowMasteryNeeded()`, `affLifeTapNeeded()`, `affShadowMasteryNeeded()`, `affCorrNeeded()`, `affCurse(defecto)`, `affHauntNeeded()`, `affBefore("X")` |

Las rotaciones v1 (antes de las reglas) quedan guardadas como `<preset>_v1`. En Opciones, la casilla "Usar la rotación vieja" las activa.
