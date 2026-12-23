# Guía de uso

## Instalar

Copia en `Interface/AddOns` del juego las carpetas `RotaCore`, `RotaEditor`, `RotaProbe` y la `RotaClass_*` de tu
clase (puedes copiar todas: solo se usa la de tu clase). Entra al juego o escribe `/reload`.

## Qué ves en pantalla

- **Icono grande:** la próxima habilidad que conviene usar (las que pasan por el GCD).
- **Icono chico:** cooldowns largos y habilidades fuera del GCD (Gárgola, Tiger's Fury, Blood Tap, guantes,
  racial...). El burst sale acá aunque use el GCD: lo tiras cuando te conviene y el icono grande sigue con la
  rotación normal. Con la Gárgola del DK Unholy, el icono chico pide primero Unholy Presence, después la racial y
  después la Gárgola, y al terminar Blood Presence.
- **Espiral y segundos sobre el icono:** esa habilidad todavía no está lista, pero viene (runas, energía, cooldown).
- **Mini-barra debajo:**
  - **Build:** la rotación que estás usando. Clic para cambiarla (es la misma que en Opciones); con el mouse encima
    muestra qué rotación eligió AUTO.
  - **AoE:** AUTO cuenta los enemigos solo; ON lo fuerza; OFF lo apaga.
  - **Burst** (cooldowns largos): ON los usa siempre; AUTO solo contra jefes (naranja = hay jefe, celeste = esperando
    jefe); OFF los guarda. Cuenta como jefe: en banda, solo lo que el juego marca como jefe (el trash de banda es
    élite de nivel alto y no cuenta); en mazmorra, el jefe, el nivel calavera o un élite 2 niveles por encima del
    tuyo; afuera, el jefe o el nivel calavera. Los muñecos de entrenamiento también cuentan. En el editor de rotación, pestaña Ajustes: "En Burst AUTO: si uso un cooldown a mano contra
    un enemigo común, sugerir los demás" (apagado por defecto: si usas uno a mano, el resto sigue guardado). Vale
    hasta salir de combate.
  - **Botón de la derecha:** abre las opciones.

Para mover los iconos: en Opciones > Pantalla, desmarca "Bloquear los iconos" y arrástralos.

## Botón Pre-Pull

Aparece fuera de combate. Todas las builds tienen pre-pull: poción (Speed para cuerpo a cuerpo, Wild Magic o Speed
para casters; solo si la tienes en las bolsas y fuera de cooldown) más lo propio de cada una, por ejemplo Army of the
Dead (DK Frost con el glifo), Pyroblast (Mago Fuego), Vampiric Touch (Sombras), Divine Plea (Paladín), Shadow Bolt
(Brujo) o Feral Spirit (Mejora).

1. Púlsalo unos segundos antes del pull. El tooltip dice cuántos y qué se lanza.
2. El icono grande muestra la rotación de pre-pull, con la etiqueta **PRE** arriba. Pasa una sola vez.
3. Termina solo al entrar en combate, cuando no queda nada por lanzar o si el pull no llega a tiempo. Funciona
   aunque Burst esté apagado. Si no hay nada para lanzar (por ejemplo, no tienes poción), avisa por el chat.
4. El botón desaparece en combate y vuelve cuando sales de combate. Si ya lanzaste todo y el pull no llegó, vuelve
   solo a los pocos segundos.

**DBM (opcional, apagado por defecto):** con "Armar el pre-pull solo con el temporizador de pull de DBM" marcado
(Opciones > Pantalla), cuando tú u otro miembro del grupo inicia un pull de DBM (`/dbm pull 10`), el addon activa el
pre-pull solo, a los segundos de anticipación de tu build. Funciona jugando solo, en grupo y en banda. Si cancelan
el pull (`/dbm pull 0`), se desactiva. Sin marcar, solo funciona el botón.

Se mueve arrastrándolo, por separado del resto. "Volver al centro" (Opciones > Pantalla) también lo centra, y ahí
mismo, con "Mostrar el botón Pre-Pull", se puede ocultar.

## Glifos que cambian la rotación

En el editor de rotación, pestaña Ajustes, aparecen los glifos que cambian un poco la rotación de tu build: Army of the Dead (DK),
Shattering Throw (Guerrero), Omen of Clarity (Druida Feral) y Life Tap (Brujo). El addon los detecta solo, con el
cliente en inglés o en español (también un glifo nuevo que quedó sin traducir). Si lo desmarcas, queda apagado para
todas las builds de ese personaje hasta que cambies de talentos; entonces vuelve a activarse y avisa por el chat.
Cada talento dual guarda lo suyo. Un glifo que no tienes puesto aparece en gris.

## Opciones

Se abren con clic en el botón del minimapa, con el botón de la mini-barra o desde Interfaz > AddOns > Rota Suite.
Es el mismo panel en los tres casos. Tienen lo del addon en sí; todo lo que cambia lo que te sugiere está en el
editor de rotación.

| Pestaña | Qué tiene |
|---|---|
| Rotación | build, modo AoE, cooldowns largos (ON / AUTO / OFF), mostrar el motivo de cada sugerencia, botón para abrir el editor de rotación |
| Pantalla | bloquear iconos, botón del minimapa, botón Pre-Pull, dónde va el icono de cooldowns, tamaño, volver al centro |
| Avanzado | herramientas de diagnóstico, cómo se cuentan los enemigos, grabación para los tests |

Si la build elegida necesita un hechizo de talento que no tienes (por ejemplo UH Morb+SS sin Scourge Strike), el
addon avisa una vez por el chat al entrar en combate.

## Editor de rotaciones

Se abre con clic derecho en el botón del minimapa o con `/rota edit`.

- **Reglas:** la lista de la build. ON/OFF apaga una regla sin borrarla; ^ y v cambian el orden; Edit la abre.
  El botón "Lista" pasa por la lista principal, la de fuera del GCD y la de pre-pull (lo que muestra el botón
  Pre-Pull).
- **Código:** todas las reglas como texto. "Guardar cambios" las aplica; "Recargar" descarta lo no guardado.
- **Ajustes:** lo general: el uso a mano en Burst AUTO, pedir o no pociones / guantes / racial, glifos de la build y la
  rotación vieja (v1). Lo propio de una clase o build está arriba de Reglas y de Código.
- **Esperar buffs:** qué cooldown espera qué buff, y cuánto (ver abajo).
- **IDs de hechizos:** si en el servidor un hechizo tiene otro ID (icono gris o con otro nombre), escribe el ID
  correcto en su fila.
- **Ayuda:** cómo se escribe una regla y qué funciones hay (lista completa en `docs/FUNCIONES.md`).

Lo que cambies en Reglas o Código queda como rotación **Custom** de ese personaje. "Restaurar" vuelve a la rotación
original. Ajustes y Esperar buffs no vuelven Custom la rotación.

**Habilidades situacionales:** arriba de Reglas y de Código hay una barra con una casilla por cada habilidad de
burst o situacional de la build (Gárgola, Army of the Dead, pociones, guantes, racial, Feral Spirit...). Desmarca la
que no quieras que te sugiera, por ejemplo Army of the Dead si la guardas para defenderte o para hacer pull.
Se guarda para ese personaje y esa build, y no cambia la rotación: no la vuelve Custom y "Restaurar" no la toca. En
Reglas, la regla apagada dice "(apagada en la barra)". Con el mouse sobre una casilla ves en qué lista está su regla;
con clic derecho, Reglas te lleva a esa lista. Una regla que agregues con "Situacional" marcado (en Edit),
o marcada `[situacional]` en Código, trae su casilla.

**Opciones de esta build:** debajo de las situacionales, casillas propias de la build que estás usando (por ejemplo,
Lightning weaving en Chamán Mejora). Solo ves las de tu build. Se guardan para ese personaje y esa build y no vuelven
Custom la rotación. Si escribes una regla con `option("Mi casilla")`, aparece aquí su casilla; con
`option("Mi casilla", false)` arranca desmarcada.

**Racial:** en Rebuffed la racial se elige sin importar la raza, así que el addon usa la racial ofensiva que tengas en
el libro de hechizos (Blood Fury, Berserking o Arcane Torrent). Si no tienes ninguna, no la pide y en el editor dice
"Racial (no tienes)".

**Pociones, guantes y racial:** en la pestaña Ajustes, "Pedir pociones", "Pedir guantes de ingeniería" y "Pedir
racial" valen para todas las builds. Desmarcados, el addon no los sugiere nunca (tampoco dentro de otras reglas, como
la racial antes de la Gárgola).

**Buffs equivalentes (Chamán, Paladín y Cazador):** la opción de build "Buffs de maná/defensa" (desmarcada por
defecto). Marcada, si tienes puesto Water Shield o tu Earth Shield (Chamán), Seal of Wisdom o Seal of Light
(Paladín), o Aspect of the Viper (Cazador), no te pide el de daño. Desmarcada te lo pide siempre, para que no pierdas
daño sin darte cuenta.

**Lightning weaving (Chamán Mejora):** opción de la build (marcada por defecto). Es castear Lightning Bolt (Chain
Lightning en AoE) con 3 o 4 cargas de Maelstrom Weapon, entre golpe y golpe. **Las cargas mandan:**
- **0 a 2:** habilidades normales (Stormstrike, Flame Shock, Earth Shock...).
- **3 o 4:** Lightning Bolt siempre, antes que Stormstrike y los shocks, aunque atrase un golpe (casilla "Siempre con 3
  cargas", marcada por defecto). Si la desmarcas, valen los tres puntos que siguen:
- **3 o 4 y el casteo termina antes de tu próximo golpe, o lo atrasa menos de 0.3 s:** Lightning Bolt, antes que
  Stormstrike.
- **3 o 4 y no entra:** una habilidad normal.
- **3 o 4, no entra y no hay nada más para apretar:** Lightning Bolt igual. En este servidor el golpe no se pierde, sale
  apenas termina el casteo: rinde más que quedarte quieto.
- **5:** Lightning Bolt instantáneo.

La cuenta incluye el GCD y tu latencia (opción "Sumar latencia"). Mientras te mueves no pide weave. Gasta más maná: si te quedas corto en peleas
largas, desmárcalo.

**Tótem de fuego lejos (Chamán Mejora):** el juego no dice a qué distancia está un tótem, así que el addon mira si
pega. Si estás golpeando a tu objetivo y Magma Totem no lo toca en 4.5 segundos, te pide ponerlo de nuevo. Si Fire Nova
no pega, deja de pedirla hasta que el tótem sirva. El Fire Elemental nunca se reemplaza, y con menos de 40% de maná no
te pide Fire Nova solo para averiguar si llega (variable `novaProbeMana`); si la tiras tú y pega, lo detecta y vuelve a
pedirla. Con menos de 10% de maná no pide Fire Nova contra un solo objetivo, sea cual sea el tótem (`novaMinMana`).

`/rota castlog` muestra qué tiraste en combate, qué pedía el addon, con cuántas cargas, y cuántos golpes blancos
llegaron tarde (cortados por un casteo, aproximado). `/rota castlog reset` lo vacía; al cambiar de build empieza de
cero solo.

**Panel de DoTs (Brujo y Sacerdote Sombras):** opción de la build (marcada por defecto). En combate, cuando falta poco para
renovar un DoT con casteo (Unstable Affliction, Immolate o Vampiric Touch), aparece arriba de los iconos una barra
que se llena hasta el momento de empezar a castearlo. Si empiezas el casteo en la **zona verde** de la derecha, el
DoT nuevo llega justo después del último tick; antes, lo corta y pierdes ese tick. A la derecha dice **"castea en
1.2 s"** o **"castea ya"**.

**Doble Flametongue (Chamán Mejora):** opción de la build (desmarcada por defecto). Marcada, fuera de combate pide Flametongue
Weapon también en la mano principal, en vez de Windfury.

### Esperar buffs

En la pestaña Esperar buffs del editor (apagado por defecto). Eliges un **cooldown de tu build** y qué buff tuyo esperar
antes de usarlo; cada cooldown tiene su propia casilla, su lista de buffs y su espera máxima. Por ejemplo: la Gárgola
espera Unholy Strength, y Fire Elemental Totem espera el proc de Dying Curse. Se nota más en los cooldowns que copian tu
poder al usarlos, como la Gárgola.

- Si el buff ya está, usa el cooldown ya. Si no puede llegar a tiempo (el trinket todavía no puede volver a
  activarse) o pasa la espera máxima (5 s recomendado), lo usa igual. Si no reconoce el buff, no espera.
- Mientras espera, el icono chico muestra **el buff que espera** (o un reloj, si todavía no conoce su icono) en
  gris, con borde ámbar, la espiral y los segundos que faltan: no es para apretar. Cuando aparece el buff o pasa el
  máximo, vuelve a color con borde verde y pide el cooldown. Espera una sola vez cada vez que el cooldown queda listo:
  si no lo usas, no vuelve a esperar hasta que lo uses o empiece otra pelea. Un cooldown que espera no frena a los demás. El icono grande sigue con la rotación normal. Con "Mostrar por qué sugiere cada habilidad", debajo del icono
  grande aparece en celeste el motivo del icono chico: "esperando un buff elegido".
- "Esperar a que estén todos a la vez" espera a tener juntos todos los buffs de la lista, por ejemplo los dos trinkets.
- También se puede escribir en una regla, en Código: `alignWait("GARG", "Unholy Strength; 71401", 5)` (o `..., 5, true)` para todos a la vez) da los segundos que
  faltan (0 = usarlo ya), con esos buffs y ese máximo. Esa regla maneja su propia espera.
- Los buffs se eligen de tres formas: escribiendo el nombre o uno o más IDs (separados por coma, cuando sabes que
  es uno de varios), desde "Agregar de la tabla" (trinkets de fuerza y poder de ataque de WotLK) o desde "Agregar de
  mis buffs actuales". Los IDs se pueden buscar en https://db.whitemane.gg/en/frostmourne/browse/spell.
- Debajo de la lista, cada buff muestra sus iconos, como en WeakAuras: si pusiste un ID, el icono y el nombre de ese
  hechizo; si pusiste un nombre, todos los hechizos que se llaman así (los va encontrando en unos segundos, mientras
  la pestaña está abierta). Con el mouse sobre un icono ves el hechizo y su ID. Si un nombre no existe, lo avisa.
- El tiempo mínimo entre activaciones de cada buff se aprende solo, mirando cuándo aparece.
- Cada build guarda lo suyo (la casilla, la espera máxima y la lista): puedes tenerlo prendido en UH Morb+SS y
  apagado en Frost. La pestaña dice qué build estás configurando.

La ganancia es chica (de 0 a 1% del daño de la Gárgola en una simulación de 2000 peleas) y esperar mucho la
pierde, porque atrasa la Gárgola siguiente: por eso la espera es corta.

## Comandos

Todos empiezan con `/rota` (o `/rotacore`). No se usa `/rc` porque lo usa RCLootCouncil.

| Comando | Qué hace |
|---|---|
| `/rota` | lista de comandos |
| `/rota edit` | abre el editor |
| `/rota options` | abre las opciones |
| `/rota burst [on\|auto\|off]` | cooldowns largos: siempre, solo contra jefes o nunca (sin nada, cambia al siguiente) |
| `/rota burstlog` | qué mostró el icono chico y por qué (últimos 30 cambios); sirve para reportar un burst mal sugerido |
| `/rota castlog` | qué tiraste en combate y qué pedía el addon (últimos 40), con resumen; `/rota castlog reset` lo vacía |
| `/rota aoe` | cambia el modo AoE (AUTO / OFF / ON) |
| `/rota build <build>` | elige la build (DK: auto, frost, morb, ums, unholy) |
| `/rota lock` | bloquea o desbloquea los iconos |
| `/rota reset` | vuelve a centrar los iconos |
| `/rota aprender` | muestra el motivo de cada sugerencia |
| `/rota status` | rotación activa y estado |
| `/rota prepull` | activa o cancela el pre-pull (sirve en una macro) |
| `/rotaprobe scan` | escanea hechizos, talentos y APIs del servidor |

## Doble talento

La build se guarda por personaje. Con AUTO, al cambiar de talentos el addon detecta la build nueva. Al entrar al
juego, hasta que cargan los talentos (unos segundos), sigue con la última build que usaste.
