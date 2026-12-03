# Estado del proyecto

Rota Suite: addon de sugerencias de rotación para WoW 3.3.5a (Interface 30300), servidor Frostmourne Rebuffed
(Whitemane). Este archivo describe qué hace hoy el addon y qué falta. Se actualiza con cada cambio.

## Qué hace

- **HUD:** icono grande con la próxima habilidad en GCD, icono chico con cooldowns y habilidades fuera de GCD.
  Si la habilidad todavía no se puede usar (runas, energía, cooldown), el icono muestra una espiral y los segundos.
- **Mini-barra:** build activa, modo AoE (automático / siempre / nunca), Burst (ON / AUTO = solo contra jefes /
  OFF) y botón de opciones.
- **Opciones:** un solo panel, el mismo desde el botón del minimapa y desde Interfaz > AddOns > Rota Suite, con
  tres pestañas: Rotación, Pantalla y Avanzado.
- **Editor de rotaciones** (click derecho en el minimapa): pestañas Reglas (listas principal, fuera del GCD y
  pre-pull), Código, IDs de hechizos y Ayuda. Lo que se cambia queda como rotación custom del personaje; "Restaurar"
  vuelve a la original.
- **Racial según el libro de hechizos:** el alias `RACIAL` apunta a la racial ofensiva que tengas (en Rebuffed no
  depende de la raza): Blood Fury, Berserking o Arcane Torrent. Sin ninguna, no se pide.
- **Textos del juego en español neutro** (con "tú"), para jugadores de toda Latinoamérica y España.
- **Pociones, guantes y racial:** casillas en Opciones > Rotación para no pedirlos nunca (todas las builds).
- **Buffs equivalentes** (Opciones > Rotación, apagado por defecto): marcada, no pide el buff de daño si tenés
  puesto uno de maná o defensa: Water Shield o tu Earth Shield (Chamán), Seal of Wisdom / Light (Paladín), Aspect of
  the Viper (Cazador).
- **Burst AUTO:** cooldowns largos solo contra jefes (calavera, o élite 2 niveles arriba tuyo). Opción: si tirás uno a
  mano contra un enemigo común, sugerir los demás hasta salir de combate. `targetBoss()` en las reglas usa el mismo
  detector.
- **Habilidades situacionales:** arriba de Reglas y de Código del editor, una casilla por cada habilidad de burst o
  situacional de la build (Gárgola, Army of the Dead, pociones, guantes, racial...). Desmarcada, no se sugiere. Clic derecho en una casilla
  lleva a la lista donde está su regla. Se
  guarda por personaje y build, sin volver Custom la rotación.
- **Modo aprendizaje:** muestra debajo del icono por qué sugiere cada habilidad.
- **Aviso de talentos:** si la build elegida necesita un hechizo de talento que el personaje no tiene, avisa una
  vez por chat al entrar en combate.
- **Botón Pre-Pull** (movible por separado): todas las builds tienen lista de pre-pull (poción más lo propio de cada
  una). Muestra una vez esa rotación, con la etiqueta PRE, hasta el pull. Se oculta en combate y vuelve al salir.
  También con `/rc prepull` (para macros). Opcional y apagado por defecto: lo arma el temporizador de pull de DBM.
- **Glifos que cambian la rotación:** toggles en Opciones > Rotación, detectados solos; si se apaga uno, queda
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

- `lua5.1 tools/test_runner.lua`: 1107 tests.
- `lua5.1 tools/golden.lua check`: cada build se compara con su referencia (200 situaciones: un tercio de un
  objetivo, un tercio con 2 enemigos y un tercio AoE) y se mide que no cree basura en memoria a 20 evaluaciones por
  segundo.
- `luacheck .`: sin advertencias.

Simulador del DK Unholy: `lua5.1 tools/dksim.lua dk_unholy_morb_pve 120 st jefe auto` juega una pelea siguiendo las
sugerencias y mide uptime de plagas / Desolation / Ghoul Frenzy, segundos de DnD atrasado, cambios de opinión sin
apretar nada y cuándo sale la Gárgola (`aoe` / `normal` / `on|off`, `--log` para ver cada GCD).

Cambios del servidor: `lua5.1 tools/changelog.lua` lista los cambios de clases del changelog de Rebuffed posteriores a
la fecha "revisado hasta" de `docs/REBUFFED.md`. El workflow `changelog` de GitHub lo corre cada 2 días y abre un issue
(etiqueta `changelog`) si hay algo sin revisar; se cierra solo cuando la fecha se pone al día.

Cuando un cambio modifica a propósito lo que sugiere una build, se actualiza solo esa referencia con
`lua5.1 tools/golden.lua update <preset>`: conserva las situaciones y lista los casos que cambiaron.

## Pendiente

1. Feedback de las clases que el autor no juega.
2. Sincronizar cooldowns con buffs (idea del dueño): que el burst espere los procs y trinkets que convienen (por
   ejemplo la Gárgola con haste o AP de trinkets). Hoy se tira apenas está lista. Referencia: la base de datos de Whitemane
   (https://db.whitemane.gg/en/frostmourne/browse/spell) tiene una API JSON con los hechizos y sus valores del
   servidor, pero las fichas de objetos todavía no traen el efecto "Use:" / "Equip:" de los trinkets: el vínculo
   trinket → buff hay que sacarlo del cliente (GetItemSpell, buffs con UnitBuff) o de una tabla propia. Plan
   acordado para reconocer los buffs de trinkets, en tres capas: (a) buff con el mismo nombre que el trinket
   equipado (cubre todas las versiones de Rebuffed, por ejemplo las 4 de Meteorite Whetstone); (b) tabla propia para
   los de otro nombre (Darkmoon Card: Greatness da "Greatness"), armada con un script que lee la base de Whitemane;
   (c) ID del buff a mano en Opciones si no se reconoce. Los trinkets con "Use:" se miran por la ranura (13/14), como
   WeakAuras.
3. Verificar en el juego el detector de jefe de Burst AUTO (el grabador de situaciones ahora guarda el nivel del
   objetivo para revisarlo).
4. Armaduras de Mago y Brujo: hoy ninguna build pide Molten / Fel Armor. Si se agregan, sumarlas a los buffs
   equivalentes (Mage Armor, Demon Armor).
5. Versión 2.0.0: borrar las rotaciones viejas (presets `*_v1` y evaluadores `Evaluate*` de los módulos), que hoy
   quedan como respaldo con la casilla "Usar la rotación vieja".
6. Ver en el cliente el panel de opciones (casillas nuevas de Rotación), la barra de situacionales del editor y la
   mini-barra con el botón Burst más ancho, y ajustar lo que haga falta.
7. Probar en el juego el pre-pull con DBM: se escucha el evento `DBM_TimerStart` del DBM 11.x que usa Rebuffed
   (sacado de su código, `DBM-Core.lua`), más los mensajes de addon `DBMv4-PT` y `D4` de otros jugadores.
8. Glyph of Quick Pain (Sacerdote Sombras): falta saber qué parte de la rotación cambia con el glifo para hacerlo
   toggle.
9. Ajustar los pre-pull de las clases que el autor no juega con el feedback de quienes las juegan.
10. Partes avanzadas de las guías que todavía no están: bearweaving del Druida Feral, renovar Savage Roar antes de
   tiempo, Lock and Load "434" del Cazador Survival, Shadowflame del Brujo, Corruption en movimiento (Destruction),
   openers por clase.
