# Cambios de Rebuffed que afectan rotaciones

Fuentes:
- Cambios iniciales: https://whitemane.gg/en/news/getting-started-on-wotlk-rebuffed
- Changelog Frostmourne: https://whitemane.gg/en/changelog?type=frostmourne (revisado hasta 2026-12-15)

`lua5.1 tools/changelog.lua` lista los cambios de clases del changelog posteriores a esa fecha (y el workflow
`changelog` de GitHub lo corre cada 2 días y abre un issue con la etiqueta `changelog` si hay algo). Después de pasar
acá lo que cambia la rotación, actualizá la fecha "revisado hasta": el issue se cierra solo en la próxima corrida.

Solo lo que cambia qué apretar o cuándo. Balance puro de números no está.

Todas las clases (2026-11-04): menos crítico contra criaturas de nivel más alto, como en WotLK Classic (los jefes de raid cuentan como 3 niveles más).

## General

- **Raciales a elección:** la racial no depende de la raza ni de la facción (la raza es solo estética) y se puede
  cambiar cada dos semanas. El addon no la deduce de la raza: el alias `RACIAL` usa la racial ofensiva que esté en
  el libro de hechizos (Blood Fury, Berserking o Arcane Torrent).

## Death Knight
- Summon Gargoyle: cada Gargoyle Strike recalcula la velocidad con la haste actual del DK (2026-08-01). Por eso conviene estar en Unholy Presence durante toda la Gárgola (30 s) y volver a Blood Presence cuando desaparece (Wowhead WotLK dice lo mismo). Ojo: Wowhead dice que la Gárgola toma el AP al invocarla (por eso Blood Fury va antes); el changelog de Rebuffed solo cambia la haste. **Aplicado.**
- Blood Boil: +50% de daño a objetivos con Frost Fever o Blood Plague de cualquier DK (2026-10-29).
- Raise Dead: no gasta el CD si falla (2026-09-24).
- Glyph of Army of the Dead (nuevo, Minor, 2026-11-23): los ghouls no tauntean. **Aplicado** como toggle: Frost lo tira en el pre-pull; Unholy en combate (después de Empower Rune Weapon) también fuera de jefes.

## Paladín
- Fanaticism: los golpes melee tienen 20% de chance de resetear Divine Storm. DS va primero. **Aplicado.**
- Crusader Strike y Divine Storm aplican Holy Vengeance / Blood Corruption.
- Glyph of Reckoning (nuevo, Major): Hand of Reckoning no taunta y hace daño. No se sugiere: va en macro. **Aplicado.**

## Guerrero
- Improved Mortal Strike: hasta +35% de daño a Mortal Strike (antes 10%). MS antes que Overpower. **Aplicado.**
- Sweeping Strikes: 10 cargas (antes 5). No lo disparan Whirlwind ni Bladestorm.
- Glyph of Shattering Throw (nuevo, Minor): instantáneo, cualquier stance, no en jugadores. **Aplicado** como toggle (Shattering Throw con Burst si tenés el glifo).
- Titan's Grip: sin penalización de daño en T7.
- Flurry procea también con daño en área.

## Pícaro
- Venenos permanentes.
- Fan of Knives: rola efectos del arma principal dos veces y los del off-hand una vez.

## Brujo
- Decimation procea en el golpe que baja al objetivo de 35%.
- Backdraft: Incinerate ya no gasta una carga de más.
- Seed of Corruption: la explosión también pega al objetivo con la semilla.
- Curse of Agony: solo la parte base sube con el tiempo; la de spell power es plana.
- Mascotas: hit melee = tu spell hit (máx 8%), hit de hechizos hasta 17%.

## Chamán
- Static Shock solo con ataques de arma (no hechizos ni Fire Nova).
- Flametongue Weapon: el +25% de daño de arma (el bonus de Lava Lash con Flametongue en la otra mano) aplica solo a
  Lava Lash; Stormstrike y Windfury Attack ya no lo reciben (2026-11-04).
- Lightning Shield: escala de spell power original (0.147 / 0.227 / 0.267).
- Fire Elemental: Fire Nova cada 8-10 s; vida y daño escalan con el chamán.

## Mago
- Time Warp (nuevo, raid): +30% de haste 40 s, comparte lockout con Bloodlust (10 min).
- Missile Barrage: procea con Arcane Blast a chance completa; con Arcane Barrage, Fireball, Frostbolt y Frostfire Bolt a la mitad. Rola una vez por Arcane Missiles.
- Arcane Missiles se beneficia de 4pT10 (72% a 4 stacks de Arcane Blast).
- Ice Lance: cuenta los debuffs de crítico una vez por escuela.
- Mirror Image: el Fire Blast de las copias usa el coeficiente de WotLK Classic, 0.15 en vez de 0.6 (2026-11-04). Fuego: Mirror Image a cooldown pero nunca con otros cooldowns activos (usa GCD). **Aplicado.**

## Cazador
- Trap Launcher: Explosive Trap (nuevo): trampa explosiva a distancia. Una trampa activa a la vez. No en arenas ni BGs. **Aplicado** (MM y SV en ST, todos en AoE). El ID del hechizo no está confirmado: se busca por nombre.
- Animal Handler: además regenera 1% de mana.
- Habilidades de focus de la mascota: GCD de 1.5 s.
- Felicidad de la mascota afecta su daño: +25% feliz, -25% infeliz.
- Kill Command sin mascota falla ("no pet") en vez de gastar el cooldown (2026-12-15). **Aplicado:** se pide solo
  con la mascota viva.
- Aspect of the Viper: solo los golpes con daño devuelven maná (Hunter's Mark y stings ya no); Volley sí, y las
  áreas lo dan una vez por cooldown del proc (2026-12-11 y 2026-12-15). No cambia la rotación.

## Sacerdote (Sombras)
- Glyph of Quick Pain (nuevo): Shadow Word: Pain hace tick más rápido con haste y dura menos. Sin aplicar: falta definir qué cambia en la rotación para hacerlo toggle.
- Improved Devouring Plague: el daño instantáneo baja ~11% (ya no cuenta dos veces el bonus).
- Shadowfiend pega ~8-10% más.

## Druida
- Glyph of Omen of Clarity (nuevo, Major; desde 2026-11-18 procea en cada golpe de Faerie Fire (Feral), no solo al aplicarlo): Faerie Fire (Feral) da Clearcasting al 100%. **Aplicado** solo si el glifo está puesto y su casilla está tildada en Opciones: Feral usa Faerie Fire (Feral) en vez de esperar energía.
- Starfire y Wrath (rango máximo): +12% de daño base y de coeficiente.
- Starfall: el impacto también daña al objetivo principal (sirve contra un boss).
- Ferocious Bite con Clearcasting sigue gastando hasta 30 de energía extra.
- Force of Nature: treants pegan cada 1.5 s.
