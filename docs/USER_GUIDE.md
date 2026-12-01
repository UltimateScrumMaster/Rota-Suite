# Guía de uso

## Instalar

Copiá en `Interface/AddOns` del juego las carpetas `RotaCore`, `RotaEditor`, `RotaProbe` y la `RotaClass_*` de tu
clase (podés copiar todas: solo se usa la de tu clase). Entrá al juego o hacé `/reload`.

## Qué ves en pantalla

- **Icono grande:** la próxima habilidad que conviene usar (las que pasan por el GCD).
- **Icono chico:** cooldowns y habilidades fuera del GCD (Gárgola, Tiger's Fury, guantes, racial...).
- **Espiral y segundos sobre el icono:** esa habilidad todavía no, pero viene (runas, energía, cooldown).
- **Mini-barra debajo:**
  - **Build:** la rotación que estás usando. Click para cambiarla (es la misma que en Opciones); con el mouse encima
    muestra qué rotación eligió AUTO.
  - **AoE:** AUTO cuenta los enemigos solo; ON lo fuerza; OFF lo apaga.
  - **Burst** (cooldowns largos): ON los usa siempre; AUTO solo contra jefes (naranja = hay jefe, celeste = esperando
    jefe); OFF los guarda. Cuenta como jefe: un jefe de banda (calavera) o un élite 2 niveles arriba tuyo (jefes de
    mazmorra). En Opciones > Rotación: "En AUTO: si uso un cooldown a mano contra un enemigo común, sugerir los demás"
    (apagado por defecto: si tirás uno a mano, el resto sigue guardado). Vale hasta salir de combate.
  - **Botón de la derecha:** abre las opciones.

Para mover los iconos: en Opciones > Pantalla, desmarcá "Bloquear los iconos" y arrastralos.

## Botón Pre-Pull

Aparece fuera de combate. Todas las builds tienen pre-pull: poción (Speed para cuerpo a cuerpo, Wild Magic o Speed
para casters; solo si la tenés en las bolsas y fuera de cooldown) más lo propio de cada una, por ejemplo Army of the
Dead (DK Frost con el glifo), Pyroblast (Mago Fuego), Vampiric Touch (Sombras), Divine Plea (Paladín), Shadow Bolt
(Brujo) o Feral Spirit (Mejora).

1. Tocalo unos segundos antes del pull. El tooltip dice cuántos y qué se tira.
2. El icono grande muestra la rotación de pre-pull, con la etiqueta **PRE** arriba. Pasa una sola vez.
3. Termina solo al entrar en combate, cuando no queda nada por tirar, o si el pull no llega a tiempo. Funciona aunque
   Burst esté apagado. Si no hay nada para tirar (por ejemplo, no tenés poción), avisa por chat.
4. El botón desaparece en combate y vuelve cuando salís de combate. Si tiraste todo y el pull no llegó, vuelve solo
   a los pocos segundos.

**DBM (opcional, apagado por defecto):** con "Armar el pre-pull solo con el temporizador de pull de DBM" marcado
(Opciones > Pantalla), cuando vos u otro del grupo larga un pull de DBM (`/dbm pull 10`), el addon arma el pre-pull
solo, a los segundos de anticipación de tu build. Anda jugando solo, en grupo y en banda. Si cortan el pull
(`/dbm pull 0`), se desarma. Sin marcar, solo funciona el botón.

Se mueve arrastrándolo, por separado del resto. "Volver al centro" (Opciones > Pantalla) también lo centra, y ahí
mismo, con "Mostrar el botón Pre-Pull", se puede ocultar.

## Glifos que cambian la rotación

En Opciones > Rotación aparecen los glifos que cambian un poco la rotación de tu build: Army of the Dead (DK),
Shattering Throw (Guerrero), Omen of Clarity (Druida Feral) y Life Tap (Brujo). El addon los detecta solo, con el
cliente en inglés o en español (también un glifo nuevo que quedó sin traducir). Si lo desmarcás, queda apagado para
todas las builds de ese personaje hasta que cambies de talentos; ahí vuelve a activarse y avisa por chat. Cada
talento dual guarda lo suyo.
Un glifo que no tenés puesto aparece en gris.

## Opciones

Se abren con click en el botón del minimapa, con el botón de la mini-barra o desde Interfaz > AddOns > Rota Suite.
Es el mismo panel en los tres casos.

| Pestaña | Qué tiene |
|---|---|
| Rotación | build, modo AoE, cooldowns largos (ON / AUTO / OFF), qué hacer si usás uno a mano en AUTO, pedir pociones / guantes / racial, buffs equivalentes, mostrar el motivo de cada sugerencia, editar rotación, usar la rotación vieja, glifos de la build |
| Pantalla | bloquear iconos, botón del minimapa, botón Pre-Pull, dónde va el icono de cooldowns, tamaño, volver al centro |
| Avanzado | herramientas de diagnóstico, cómo se cuentan los enemigos, grabación para los tests |

Si la build elegida necesita un hechizo de talento que no tenés (por ejemplo UH Morb+SS sin Scourge Strike), el
addon avisa una vez por chat al entrar en combate.

**Racial:** en Rebuffed la racial se elige sin importar la raza, así que el addon usa la racial ofensiva que tengas en
el libro de hechizos (Blood Fury, Berserking o Arcane Torrent). Si no tenés ninguna, no la pide y en el editor dice
"Racial (no tienes)".

**Pociones, guantes y racial:** en Opciones > Rotación, "Pedir pociones", "Pedir guantes de ingeniería" y "Pedir
racial" valen para todas las builds. Desmarcados, el addon no los sugiere nunca (tampoco dentro de otras reglas, como la
racial antes de la Gárgola).

**Buffs equivalentes:** en Opciones > Rotación, "Aceptar buffs de maná o defensa en lugar del de daño" (apagado por
defecto). Marcada, si tenés puesto Water Shield o tu Earth Shield (Chamán), Seal of Wisdom o Seal of Light
(Paladín), o Aspect of the Viper (Cazador), no te pide el de daño. Desmarcada te lo pide siempre, para que no pierdas
daño sin darte cuenta.

## Editor de rotaciones

Se abre con click derecho en el botón del minimapa o con `/rc edit`.

- **Reglas:** la lista de la build. ON/OFF apaga una regla sin borrarla; ^ y v cambian el orden; Edit la abre.
  El botón "Lista" cambia entre la lista principal y la de fuera del GCD.
- **Código:** todas las reglas como texto. "Guardar cambios" las aplica; "Recargar" descarta lo no guardado.
- **IDs de hechizos:** si en el servidor un hechizo tiene otro ID (icono gris o con otro nombre), escribí el ID
  correcto en su fila.
- **Ayuda:** cómo se escribe una regla y qué funciones hay (lista completa en `docs/FUNCIONES.md`).

Lo que cambies queda como rotación **Custom** de ese personaje. "Restaurar" vuelve a la rotación original.

**Habilidades situacionales:** arriba de Reglas y de Código hay una barra con una casilla por cada habilidad de
burst o situacional de la build (Gárgola, Army of the Dead, pociones, guantes, racial, Feral Spirit...). Desmarcá la
que no quieras que te sugiera, por ejemplo Army of the Dead si la guardás para defenderte o para pullear.
Se guarda para ese personaje y esa build, y no cambia la rotación: no la vuelve Custom y "Restaurar" no la toca. En
Reglas, la regla apagada dice "(apagada en la barra)". Una regla que agregues con "Situacional" marcado (en Edit),
o marcada `[situacional]` en Código, trae su casilla.

## Comandos

| Comando | Qué hace |
|---|---|
| `/rc` | lista de comandos |
| `/rc edit` | abre el editor |
| `/rc options` | abre las opciones |
| `/rc burst [on\|auto\|off]` | cooldowns largos: siempre, solo contra jefes o nunca (sin nada, cambia al siguiente) |
| `/rc aoe` | cambia el modo AoE (AUTO / OFF / ON) |
| `/rc build <build>` | elige la build (DK: auto, frost, morb, ums, unholy) |
| `/rc lock` | bloquea o desbloquea los iconos |
| `/rc reset` | vuelve a centrar los iconos |
| `/rc aprender` | muestra el motivo de cada sugerencia |
| `/rc status` | rotación activa y estado |
| `/rc prepull` | arma o cancela el pre-pull (sirve en una macro) |
| `/rotaprobe scan` | escanea hechizos, talentos y APIs del servidor |

## Doble talento

La build se guarda por personaje. Con AUTO, al cambiar de talentos el addon detecta la build nueva. Al entrar al
juego, hasta que cargan los talentos (unos segundos), sigue con la última build que usaste.
