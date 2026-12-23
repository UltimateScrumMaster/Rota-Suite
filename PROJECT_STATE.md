# Estado del proyecto

Rota Suite: addon de sugerencias de rotación para WoW 3.3.5a (Interface 30300), servidor Frostmourne Rebuffed
(Whitemane). Este archivo describe qué hace hoy el addon y qué falta. Se actualiza con cada cambio.

## Qué hace

- **HUD:** icono grande con la próxima habilidad en GCD, icono chico con cooldowns y habilidades fuera de GCD.
  Si la habilidad todavía no se puede usar (runas, energía, cooldown), el icono muestra una espiral y los segundos.
- **Mini-barra:** build activa, modo AoE (automático / siempre / nunca), Burst (ON / AUTO = solo contra jefes /
  OFF) y botón de opciones.
- **Opciones** (lo del addon en sí): un solo panel, el mismo desde el botón del minimapa y desde Interfaz > AddOns >
  Rota Suite, con tres pestañas: Rotación (build, modo AoE, cooldowns largos, modo aprendizaje), Pantalla y Avanzado.
- **Editor de rotaciones** (click derecho en el minimapa; todo lo que cambia lo que sugiere): pestañas Reglas (listas
  principal, fuera del GCD y pre-pull), Código, Ajustes, Esperar buffs, IDs de hechizos y Ayuda. Lo que se cambia en
  Reglas o Código queda como rotación custom del personaje; "Restaurar" vuelve a la original.
- **Racial según el libro de hechizos:** el alias `RACIAL` apunta a la racial ofensiva que tengas (en Rebuffed no
  depende de la raza): Blood Fury, Berserking o Arcane Torrent. Sin ninguna, no se pide.
- **Textos del juego en español neutro** (con "tú"), para jugadores de toda Latinoamérica y España.
- **Pociones, guantes y racial:** casillas en Editar rotación > Ajustes para no pedirlos nunca (todas las builds).
- **Opciones por build:** debajo de las situacionales, en Reglas y Código, casillas propias de la build activa
  (`preset.options`, `option("Nombre")` en las reglas). Reemplazan las de clase que estaban en Ajustes: un Chamán ya no ve
  las del Brujo. Lo que estaba marcado en Ajustes se respeta. Una regla custom con `option("X")` trae su casilla.
- **Buffs equivalentes** (opción de build "Buffs de maná/defensa", desmarcada por defecto): marcada, no pide el buff de daño si tenés
  puesto uno de maná o defensa: Water Shield o tu Earth Shield (Chamán), Seal of Wisdom / Light (Paladín), Aspect of
  the Viper (Cazador).
- **Esperar buffs** (Editar rotación > Esperar buffs, apagado por defecto): se elige por cooldown de la build qué buff espera y cuánto (antes solo servía para la Gárgola;
  lo guardado pasa a ella). Casilla para esperar todos los buffs a la vez. También desde una regla: `alignWait("ALIAS", "buffs", max, todos)`. Espera una vez (por cada
  vez que queda lista; en el icono chico se ve el buff esperado, no el cooldown; los otros cooldowns salen igual) hasta 5 s un buff
  elegido (por nombre, ID, varios IDs, tabla propia o "mis buffs actuales"); si el buff ya está o no puede llegar,
  lo pide ya. Mientras espera, el icono chico queda gris con borde ámbar y los segundos encima (no apretar); listo
  para usar, a color con borde verde. La espera arranca de nuevo al entrar y al salir de combate y cuando usás la Gárgola (no cada 60 s: si seguía lista sin usarse, volvía a esperar una y otra vez). Aprende solo el tiempo mínimo entre procs. Se guarda por personaje y por build. En el editor, cada
  buff de la lista muestra sus iconos como WeakAuras (por ID ese hechizo; por nombre, todos los que se llaman así,
  buscados de a poco en los IDs 1-90000 y en los propios de Rebuffed 9200000-9300000).
- **Lightning weaving** (Chamán Mejora, opción de build, prendido por defecto como en wowsims): con 3-4 Maelstrom pide
  Lightning Bolt (Chain Lightning en AoE) solo si el GCD que falta, el casteo y 0.3 s de margen terminan antes del
  próximo golpe blanco (reloj de golpes propio, del registro de combate). Fuente: Wowhead WotLK ("3+ stacks, do not
  clip white hits") y la APL "Default WF" de wowsims. Variables `weaveMin` (3) y `weaveMargin` (-0.3).
- **Tótem de fuego lejos** (Chamán): `totemHitting()` y `needMagma()` (`RotaClass_SHA.lua`) miran en el registro de
  combate si Magma (cada 2 s) o Fire Nova del jugador le pegan al objetivo (en AoE, a cualquiera). Magma sin pegar 4.5 s
  peleando cuerpo a cuerpo: se pide de nuevo; si el nuevo tampoco llega, recién a los 15 s. Fire Elemental u otro tótem:
  no se reemplaza; si Fire Nova no pega, no se pide por 20 s, y con
  menos de `novaProbeMana` (40%) de maná no se prueba (si la tira el jugador y pega, se vuelve a pedir).
  Mejora, un solo objetivo: sin Fire Nova con menos de `novaMinMana` (10%) de maná. El juego nombra los tótems con rango ("Magma Totem VII").
- **Fire Nova con el Fire Elemental afuera** (Mejora y Elemental): se pide también. Sale de cualquier tótem de fuego
  (texto del hechizo 61657 en la base de Whitemane; wowsims solo exige un tótem de fuego). Antes estaba prohibido y
  dejaba huecos de 4-5 s durante los 2 minutos del elemental (video del autor). La rotación vieja (v1) no cambió.
- **Cartel `[CC CERCANO]`:** solo si otro enemigo cercano (no tu objetivo) tiene un control que se corta al pegarle
  (Polymorph, Hex, Sap, Freezing Trap...; lista `BREAKABLE_CC` en `State.lua`). Antes usaba `UnitIsControlled`, que
  también da true con un silencio, y contaba al propio objetivo: salía casi siempre contra el muñeco.
- **Weave: las cargas mandan** (pedido del autor): con 3-4 Maelstrom, `enh_weave` pide LB antes que Stormstrike si
  termina antes del próximo golpe o lo atrasa hasta 0.3 s (casteo + GCD + latencia + `weaveMargin` -0.3). Si no entra, habilidades normales; si no
  queda ninguna, `enh_weave_fill` pide LB igual. Sin cuentas regresivas. CL solo en AoE (de reserva no rendía más).
  **En Rebuffed un casteo con Maelstrom atrasa el golpe, no lo pierde** (Wowhead dice que se pierde): visto en 3
  casteos de un video del autor, donde el golpe sale apenas termina el casteo. Antes el icono lo dejaba más de 4 s
  esperando Stormstrike con 3 cargas. Simulación aproximada con sus velocidades (1.3-1.9 s), armas juntas y sueltas,
  contra no hacer weave: margen 0 +2.8% a +3.1% de promedio; la anterior (margen 0.3 y espera) +0.4%.
  Segunda simulación (daños del Details del autor): tolerar 0 a 0.5 s de atraso rinde igual (diferencia de 0.3% o menos);
  "3 cargas siempre" rinde 0.8% menos. Se eligió 0.3 s: menos Stormstrike con 3 cargas, sin costo.
- **"Siempre con 3 cargas"** (opción de Mejora, marcada por defecto; pedido del autor y de otros jugadores): LB con 3-4 cargas sin
  mirar el golpe. Con los daños de raid de su Details (LB pega más en proporción) la simulación da 0.3% menos que tolerar
  0.3 s: ruido, a cambio de una regla que se puede seguir. Desmarcada vuelve a la cuenta de golpes.
- **Burst AUTO** toma a los muñecos de entrenamiento como jefe (el de nivel 80 no lo era: nunca pedía Fire Elemental ni lobos).
- **Reloj de golpes:** al cambiar la velocidad (Flurry) se escala lo que falta una sola vez, en ese momento. Antes se
  escalaba desde el golpe y se corría hasta 0.3 s.
  Descartado: esperar el golpe en gris, barrita en el icono, panel tipo WeakAura, barras del tiempo para castear.
- **Panel de DoTs** (Brujo y Sacerdote Sombras, opción de build): arriba del HUD. El módulo
  de clase llama `State:ShowDot(slot, alias, queda, empezarA)` (UA o Immolate en el Brujo, Vampiric Touch en el
  Sacerdote; no mientras ya lo castea). Barra violeta que se llena hasta que el DoT vence, zona verde = el tiempo de
  casteo: empezar ahí hace que llegue justo después del último tick. Se ve en combate cuando faltan <= 6 s para
  empezar. Immolate (Demo y Destro) ahora se renueva cuando le queda el casteo + GCD (antes con 2 s + GCD: cortaba
  el último tick).
- **Doble Flametongue** (Chamán Mejora, opción de build): fuera de combate pide Flametongue también en la
  principal. Viene de la build que topea en Rebuffed (Details: Flametongue Attack 22% sin Windfury Attack). Ojo: el
  +25% de Flametongue es el bonus de Lava Lash (solo a Lava Lash desde 2026-11-04), no de Flametongue Attack.
- **Changelog de Rebuffed revisado hasta 2026-12-15** (issue `changelog` del workflow): lo único que cambia una
  rotación es Kill Command sin mascota (ahora falla): el Cazador lo pide solo con la mascota viva (`hun.pet`).
- **Chamán Mejora:** Earth Shock va antes que Magma Totem y Lightning Shield, como en la APL de wowsims.
- **Burst AUTO:** cooldowns largos solo contra jefes (en banda solo lo que el juego marca como jefe; en mazmorra
  también calavera o élite 2 niveles arriba tuyo; afuera, jefe o calavera). El burst sale en el icono chico: el
  jugador decide cuándo tirarlo y el grande sigue con la rotación. Opción (Editar rotación >
  Ajustes): si tirás uno a mano contra un enemigo común, sugerir los demás hasta salir de combate. `targetBoss()` en las reglas usa el mismo
  detector.
- **Habilidades situacionales:** arriba de Reglas y de Código del editor, una casilla por cada habilidad de burst o
  situacional de la build (Gárgola, Army of the Dead, pociones, guantes, racial...). Desmarcada, no se sugiere.
  Clic derecho en una casilla lleva a la lista donde está su regla. Se guarda por personaje y build, sin volver
  Custom la rotación.
- **Modo aprendizaje:** muestra debajo del icono por qué sugiere cada habilidad (y, en celeste, el motivo del icono
  chico). El icono chico tiene su propia espera: la espiral sale sobre él, no sobre el grande.
- **`/rota castlog`:** últimos 40 casteos en combate: qué tiraste, qué pedían los iconos (marca si el grande estaba en
  espera), stacks de Maelstrom y "golpe tarde" (un golpe blanco que llegó > 0.3 s tarde después, aprox.). Resumen:
  casteos, % como pedía, LB/CL con < 5 MW, golpes tarde y la build activa. Para comparar variantes con Details.
  Cuenta una vez los casteos que el juego avisa dos veces (Stormstrike, Fire Nova, Totemic Recall) y empieza de cero
  al cambiar de build. Los procs (Berserking) no cuentan.
- **Mejora, fuentes:** 4 videos (Ouro, Jeb, Holderhek, BRETTY; subtítulos con yt-dlp), Wowhead, la WeakAura de Ralgathor
  y el changelog. Ninguno explica weaving durante el burst. Ouro pone SS y FS antes del weave; acá va al revés (ver
  arriba). Se probaron y borraron variantes (CL primero: sin maná). Además: sin weave en movimiento, descuento de
  Maelstrom corregido (descontado nunca pasa de base * (1 - 0.2 * stacks)), reloj de golpes que escala lo que falta
  si cambia el haste (Flurry) y Lava Lash ya no es obligatorio.
- **`/rota burstlog`:** los últimos 30 cambios del icono chico (qué mostró, si esperaba, modo Burst, si había jefe,
  tipo de instancia y motivo), para revisar con datos un "recomendó mal el burst".
- **Aviso de talentos:** si la build elegida necesita un hechizo de talento que el personaje no tiene, avisa una
  vez por chat al entrar en combate.
- **Botón Pre-Pull** (movible por separado): todas las builds tienen lista de pre-pull (poción más lo propio de cada
  una). Muestra una vez esa rotación, con la etiqueta PRE, hasta el pull. Se oculta en combate y vuelve al salir.
  También con `/rota prepull` (para macros). Opcional y apagado por defecto: lo arma el temporizador de pull de DBM.
- **Glifos que cambian la rotación:** toggles en Editar rotación > Ajustes, detectados solos; si se apaga uno, queda
  apagado (para todas las builds del personaje, por talento dual) hasta cambiar de talentos. Se detectan con el
  cliente en inglés o en español. Hoy: Army of the Dead (DK), Shattering Throw (Guerrero), Omen of Clarity
  (Druida Feral), Life Tap (Brujo).

## Cómo funcionan las rotaciones

Cada build es una lista de reglas legibles en `RotaClass_<CLASE>/Presets.lua`. Se leen de arriba hacia abajo y la
primera que sugiere algo gana. Las reglas usan funciones generales (`ready`, `mana`, `targetType`, `buff`...) y
funciones propias de cada clase (por ejemplo, la predicción de runas del DK). La lista completa está en
`docs/FUNCIONES.md`.

Fuente de las rotaciones: guías de Wowhead WotLK más los cambios del servidor (`docs/REBUFFED.md`).

## Clases y builds

| Clase | Builds |
|---|---|
| Death Knight | Frost, UH Morb (DW), UH Morb+SS (DW+SS), UH (2H) |
| Paladín | Retribution |
| Guerrero | Fury, Fury con Overpower, Arms |
| Pícaro | Assassination, Combat, Subtlety, Subtlety (daga) |
| Chamán | Elemental, Enhancement |
| Brujo | Affliction, Demonology, Destruction |
| Mago | Arcane, Fire, Frost |
| Sacerdote | Shadow |
| Cazador | Beast Mastery, Marksmanship, Survival |
| Druida | Balance, Feral |

La build se elige en Opciones o en la mini-barra (es la misma), o con AUTO, que la detecta por talentos. Se guarda
por personaje. Al entrar al juego los talentos pueden tardar en cargar: mientras tanto AUTO deja la última build
usada y vuelve a mirar cada segundo, y el aviso de talentos faltantes espera.

DK y Paladín se juegan en el servidor. El resto de las clases sigue las guías y pasa las pruebas offline, pero
**falta feedback de gente que las juegue**: ver README.

## Módulos

| Carpeta | Qué hace | Carga |
|---|---|---|
| `RotaCore` | estado, reglas, HUD, opciones, perfiles | siempre |
| `RotaClass_<CLASE>` | datos de la clase y sus builds | siempre (se usa solo la de tu clase) |
| `RotaEditor` | editor de rotaciones | cuando se abre |
| `RotaProbe` | escaneo de hechizos, talentos y APIs del servidor | cuando se usa |

## Pruebas

Todo se verifica offline, sin el juego (el CI de GitHub lo corre en cada PR):

- `lua5.1 tools/test_runner.lua`: 1268 tests (incluye la basura que crea la pantalla por tick).
- `lua5.1 tools/golden.lua check`: cada build se compara con su referencia (200 situaciones: un tercio de un
  objetivo, un tercio con 2 enemigos y un tercio AoE) y se mide que no cree basura en memoria a 20 evaluaciones por
  segundo.
- `luacheck .`: sin advertencias.

Simulador del DK Unholy: `lua5.1 tools/dksim.lua dk_unholy_morb_pve 120 st jefe auto` juega una pelea siguiendo las
sugerencias y mide uptime de plagas / Desolation / Ghoul Frenzy, segundos de DnD atrasado, cambios de opinión sin
apretar nada y cuándo sale la Gárgola (`aoe` / `normal` / `on|off`, `--log` para ver cada GCD, `--esperar` con
Esperar buffs prendido).

Cambios del servidor: `lua5.1 tools/changelog.lua` lista los cambios de clases del changelog de Rebuffed posteriores a
la fecha "revisado hasta" de `docs/REBUFFED.md`. El workflow `changelog` de GitHub lo corre cada 2 días y abre un issue
(etiqueta `changelog`) si hay algo sin revisar; se cierra solo cuando la fecha se pone al día.

Cuando un cambio modifica a propósito lo que sugiere una build, se actualiza solo esa referencia con
`lua5.1 tools/golden.lua update <preset>`: conserva las situaciones y lista los casos que cambiaron.

## Pendiente

1. Feedback de las clases que el autor no juega.
2. Esperar buffs, siguientes pasos: probar en el juego la espera por cooldown en otras clases, armar la tabla propia con un script que lea la base de datos de Whitemane (API JSON con los hechizos; las fichas de
   objetos todavía no traen el efecto Use/Equip) y probar en el juego que los nombres de los buffs coinciden.
3. Probar en el juego el lightning weaving: que `GetSpellInfo` dé el tiempo de casteo (con o sin el descuento de
   Maelstrom; la regla se arregla con los dos), que el reloj de golpes acierte con Windfury y doble arma, y que el
   la espera del weaving (Lightning Bolt gris con cuenta, a color en 0) coincida con el golpe real. Panel de DoTs: probarlo con un
   Brujo o Sacerdote Sombras (feedback de un jugador).
4. "Recomienda mal el burst" (reporte del autor con UH Morb): el `/rota burstlog` mostró el icono chico vacío después
   de la espera. Causa: `spellReady("BF")` daba true sin tener Blood Fury, la regla devolvía BF y el compilador la
   descartaba entera. Arreglado en `spellReady` (un hechizo que no tenés no está listo); falta confirmarlo en el juego.
5. Verificar en el juego el detector de jefe de Burst AUTO (el grabador de situaciones ahora guarda el nivel del
   objetivo para revisarlo).
6. Armaduras de Mago y Brujo: hoy ninguna build pide Molten / Fel Armor. Si se agregan, sumarlas a los buffs
   equivalentes (Mage Armor, Demon Armor).
7. Versión 2.0.0: borrar las rotaciones viejas (presets `*_v1` y evaluadores `Evaluate*` de los módulos), que hoy
   quedan como respaldo con la casilla "Usar la rotación vieja".
8. Ver en el cliente el editor más ancho con las pestañas Ajustes y Esperar buffs (elegir cooldown), la barra de situacionales con las opciones de build, el tercer
   destino "Pre-pull" de Edit y la mini-barra con el botón Burst más ancho, y ajustar lo que haga falta.
9. Probar en el juego el pre-pull con DBM: se escucha el evento `DBM_TimerStart` del DBM 11.x que usa Rebuffed
   (sacado de su código, `DBM-Core.lua`), más los mensajes de addon `DBMv4-PT` y `D4` de otros jugadores.
10. Glyph of Quick Pain (Sacerdote Sombras): falta saber qué parte de la rotación cambia con el glifo para hacerlo
   toggle.
11. Ajustar los pre-pull de las clases que el autor no juega con el feedback de quienes las juegan.
12. Partes avanzadas de las guías que todavía no están: bearweaving del Druida Feral, renovar Savage Roar antes de
   tiempo, Lock and Load "434" del Cazador Survival, Shadowflame del Brujo, Corruption en movimiento (Destruction),
   openers por clase.
