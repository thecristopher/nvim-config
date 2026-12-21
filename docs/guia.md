# Yggdrasil · Guía rápida

**La tecla líder es Espacio.** Para abrir el HUD, pulsa Espacio, luego `j` y luego `h` en modo Normal. Las mayúsculas importan. Pulsa Espacio dos veces para abrir la paleta de comandos desde el editor. Para ejecutar un comando que empieza por `:`, escríbelo y pulsa Enter.

[Instinct](#instinct) · [HUD](#hud-y-compañeras) · [Movimiento](#movimiento-y-rendimiento) · [Voz](#voz-y-sonido) · [Música](#música) · [Git](#git-y-pull-requests) · [IA y tickets](#claude-codex-y-tickets) · [Trabajo paralelo](#trabajo-en-paralelo) · [Pruebas y progreso](#pruebas-y-progreso)

## Instinct

Pulsa **F4** para ver los atajos del momento sin salir de la selección. En modo Normal también sirven `Espacio uh` y `:Instinct`. El símbolo ␣ representa Espacio. La ayuda aparece en una zona vacía junto al cursor y se retira al continuar. Si falta espacio, solo la consulta manual muestra un mensaje.

| Al hacer esto | Qué puedes probar |
| --- | --- |
| Seleccionar con el mouse o Shift y flechas | `BS` para borrar, Ctrl-C para copiar, Ctrl-X para cortar y Ctrl-V para pegar. |
| Seleccionar con `v` | `y` copia, `d` corta y `Espacio aos` envía la selección a Codex si está disponible. |
| Copiar | `p` pega después del cursor y `P` antes. |
| Cambiar código y salir de Insertar | `Espacio w` guarda, `u` deshace y `Espacio gd` muestra el diff de Git. |
| Pausar en una función | Treesitter y el servidor de lenguaje determinan si hay definición, referencias, documentación o renombrado. |
| Abrir Claude o Codex | `F4` recuerda cómo abrir un borrador con `F6` y consultar el historial. |
| Recibir el resultado de una skill vinculada | `Espacio pn` muestra el siguiente paso de Campaign y `Espacio pq` abre los archivos de la quest. |
| Completar un commit o publicar un PR desde Yggdrasil | `Espacio pp` prepara el PR cuando corresponde. Tras publicarlo, `Espacio pn` continúa el flujo. |

Instinct solo sugiere. Cuando la skill termina un análisis, Campaign puede pedirte que registres los hallazgos. Después prioriza implementar, delegar o cerrar la investigación según tu responsabilidad. Si estás en una terminal, la sugerencia espera hasta un minuto para volver al código y comprueba el proyecto, rama y revisión de la quest.

| Comando | Frecuencia |
| --- | --- |
| `:Instinct apprentice` | Más recordatorios mientras aprendes. |
| `:Instinct experienced` | Predeterminado. Prioriza los atajos menos usados. |
| `:Instinct master` | Solo eventos importantes de Campaign y Git. |
| `:Instinct off` | Solo consultas manuales. |
| `:Instinct reset` | Olvida los contadores y conserva el perfil. |

Los perfiles de Yggdrasil `focus`, `battery` y `pairing` silencian los avisos automáticos. `:Yggdrasil instinct` alterna ese interruptor. La consulta manual sigue disponible. Instinct guarda el perfil y contadores locales de comandos conocidos en `yggdrasil_instinct.json` dentro del directorio de estado. No almacena texto ni secuencias de teclas. Las sugerencias ocasionales de la compañera utilizan frases locales y no llaman a Fish Audio.

## Selección y edición

Arrastra con el mouse o mantén Shift y usa las flechas. **Backspace** y **Delete** borran la selección sin reemplazar el portapapeles. Puedes seguir escribiendo o escribir directamente sobre el texto seleccionado. Funciona en archivos, borradores de commit y PR, Forge y los borradores de agentes.

- Con una selección puedes copiar con Ctrl-C y cortar con Ctrl-X. En modo Selección, Ctrl-V pega encima. Si Ghostty entrega las teclas a Neovim también funcionan Cmd-A, Cmd-C, Cmd-X, Cmd-V y Cmd-Z.
- Si inicias con `v`, conservas los movimientos de Vim, `y` para copiar y `d` para cortar. Backspace o Delete borran y te devuelven al modo Normal.
- En Claude o Codex enfoca la terminal y pulsa **F6**. Se abre un borrador vacío. **Ctrl-S** lo pega en la entrada del mismo agente, sin pulsar Enter. Para descartarlo pulsa Escape y luego `q`. También puedes usar `:PromptEdit` en modo Normal. Si la terminal se cerró, copia el borrador antes de salir.
- Para modificar un prompt que ya está en la entrada, usa la acción de editor externo del agente si está disponible. En las terminales nuevas se configura un Neovim ligero mediante `EDITOR` y `VISUAL`. Ctrl-S guarda y regresa al programa que lo abrió. El agente decide qué hace al recuperar el texto. El historial de la terminal sigue disponible para seleccionar y copiar.
- Para conservar tus ajustes anteriores puedes definir `vim.g.yggdrasil_desktop_editing = false` o `vim.g.yggdrasil_prompt_editor = false` antes de cargar los mapas. La segunda opción conserva el editor externo que ya tenías.

## Archivos y vistas de trabajo

| Teclas | Acción |
| --- | --- |
| `Espacio fe` / `Espacio fE` | Árbol en la raíz del proyecto o en la carpeta del archivo. El árbol se adapta a los paneles y marca la ruta activa. |
| `l` / `h` en el árbol | Desplegar o previsualizar sin soltar el árbol, y cerrar una carpeta. Enter abre el archivo. `P` alterna la vista flotante y `L` le da el foco. |
| `Espacio bv` / `Alt-v` | Buscar para previsualizar o previsualizar un resultado de Snacks que tenga archivo. |
| `Espacio bk` / `Espacio bp` | Conservar la vista previa o fijar el archivo. Editar o guardar también lo conserva. Cada pestaña de Neovim tiene una vista reutilizable marcada con ◇. |
| `H` / `L` | Recorrer archivos en el orden de la barra, igual que `[b` y `]b`. Dentro del árbol se mantienen sus teclas locales. |
| `Espacio pq` | Abrir archivos de la quest activa en esta rama. Incluye hasta 300 entradas de Git, referencias opcionales de la última skill, el checkpoint y archivos abiertos del repo. Las etiquetas indican el origen. |
| `Espacio pl` | Elegir Explore, Implement, Review o Restore. También puedes ejecutar `:YggLayout review`. |

**Explore** abre el árbol. **Implement** lo oculta y deja tus divisiones de código y el agente que ya tengas abierto. **Review** abre Diffview en otra pestaña. **Restore** cierra esa revisión o recupera los anchos y el foco guardados en la pestaña actual. Sal primero de la pantalla completa del agente.

Para retomar el ticket otro día, usa `Espacio pn` → Workspace y guarda con `a`. Recupera el checkpoint con `r`. Las referencias de las skills son temporales y dependen de que el resultado incluya rutas verificadas. Los cambios de Git y archivos abiertos pueden incluir trabajo ajeno al ticket.

El árbol se actualiza al guardar, salir del modo Terminal o volver a Neovim. Usa `R` para actualizarlo a mano. Para vigilar las carpetas de forma continua puedes definir `vim.g.yggdrasil_tree_watch = true` antes de abrir el árbol.

## HUD y compañeras

Al ejecutar `nvim` sin archivos en Ghostty, Atlas abre una vista global en Elizabeth. Puedes pulsar `1` a `9` para entrar a un proyecto, `p` para buscar uno, `o` para elegir otra carpeta o Enter sobre una quest para viajar a su repositorio. La primera pestaña recomienda la quest activa más reciente que esté libre de bloqueos. La segunda muestra también las bloqueadas.

Desde el proyecto, `:Hud` o `Espacio jh` abre la vista local con la rama y el diff. Vuelve al inicio con `:YggHUD global`. Al completar una quest en Atlas, `Espacio pn` te lleva una vez al inicio si el proyecto quedó sin quest activa. Usa `Espacio pa` para empezar otro ticket en el mismo proyecto.

| Franquicia | Qué vas a encontrar |
| --- | --- |
| Elizabeth | Atlas con un solo avatar, escenario, vínculo y última reacción. Sin fotos en el panel. |
| Elden Ring | Mesa Redonda, inventario de objetos, atributos, Sitios de Gracia y luz dorada. |
| Resident Evil | Maletín, estado de salud, efecto CRT y menú EQUIP, CHECK y COMBN. |

`:YggHUD classic` devuelve el camerino con fotos en Elizabeth. `:Portrait` permite elegir una y `:Portrait daily` vuelve a la rotación. `:YggHUD atlas` recupera la vista ligera. El cambio de diseño se recuerda por franquicia durante la sesión. Las fotos originales se conservan.

| Compañera | Inicio | Pendientes | Recuerdos | Viaje |
| --- | --- | --- | --- | --- |
| Shadowheart | The Camp | Quests | Journal | Eclipse |
| Magik | Limbo | Missions | Archives | Portal |
| Triss | Site of Grace | Contracts | Remembrances | Niebla dorada |

El inicio consulta las quests activas de hasta 12 proyectos recientes. Las pausadas se recuperan desde `Espacio pa` en su proyecto. Al cambiar de compañera, Atlas puede mencionar la última PR entregada en esos proyectos durante los últimos siete días. La frase se genera localmente a partir de eventos confirmados y aparece por escrito. Una reacción reciente tiene prioridad.

| En el HUD | Para qué sirve |
| --- | --- |
| `Tab` / `Shift-Tab` | Avanzar o retroceder entre categorías. |
| `h j k l` o flechas | Moverte entre objetos, proyectos y archivos. Baja desde el último objeto para llegar a los cambios de Git. |
| `Enter` / `K` / `C` | Usar, inspeccionar o combinar. En Resident Evil, Enter abre el menú. |
| `f` / `g` / `r` | Buscar archivos, buscar texto o abrir recientes. |
| `p` / `e` / `s` | Proyectos, explorador o restaurar sesión. |
| `t` / `?` | Elegir región o abrir la paleta de comandos. |
| `q` | Solicitar salir de Neovim. Guarda antes el trabajo. |

### Shadowheart, Triss y Magik

Usa `:Franchise` para cambiar de mundo y `:Region` para elegir **Moonrise Towers**, **Limgrave** o **Limbo**. Si Elizabeth no aparece, consulta la [activación local](modules/franchise.md). La configuración personal también permite fijar la franquicia o alternar regiones por semana.

- Prueba `:Companion Shadowheart smug`, `:Companion Triss laughing` y `:Companion Magik smug`. Cada una tiene 12 expresiones locales. Los retratos no consumen créditos.
- En Atlas, los cuatro diamantes indican la etapa semanal. `:Approval` muestra tus puntos, afinidad permanente, decisiones y recuerdos. Ciérralo con `q`. Cambiar de pestaña cambia la expresión. Una reacción reciente puede reaparecer en el HUD durante cinco minutos.
- Shadowheart, Triss y Magik guardan su semana por separado. Al volver recuperas tus decisiones y puntos. El lunes arranca otro desafío con el bono que ganó cada una.
- Cada subida de aprobación suma afinidad permanente. Las derrotas y los lunes no la reducen. A los 30, 90 y 200 puntos desbloqueas recuerdos que puedes leer en `:Approval` y escuchar durante las pausas con la voz activa. Tras 24 horas de ausencia, el saludo puede cambiar según tu afinidad y con quién estuviste.
- `:YggMemories` reúne hasta 40 momentos. Las compañeras recuerdan rachas de pruebas, regresiones identificables y canciones. Las historias de la orquídea, el conejo y la puerta de papel avanzan en mañanas distintas.
- La compañera puede aparecer 2,2 segundos en una esquina libre de al menos 96 × 24 celdas de editor. Al mover el cursor o empezar a escribir se retira. El primer archivo de la sesión puede recibir un saludo silencioso, con gesto de sueño antes de las cinco.
- Guardar o copiar cinco líneas o más deja 45 segundos entre gestos, o 90 si se repite la expresión. Resolver el último error del archivo, pasar pruebas, hacer un commit, publicar un PR o registrar una delegación puede activar una reacción tras 15 segundos. El diálogo tiene prioridad. Si falta espacio, la reacción caduca a los diez segundos.
- En los diálogos de Shadowheart, Triss y Magik, incluidos los de `<leader>pc` y `<leader>pp`, el retrato va a la izquierda dentro del marco. Por debajo de 80 columnas o 24 filas, o si la frase ocupa más de seis líneas, queda solo el texto.
- Con Elizabeth activa, `:Region limbo` abre el arco de Magik. A los 30 puntos aparece la segunda llave. Para que te la confíe, llega a 90 y resuelve un conflicto, entrega una corrección o derrota a un jefe esa semana. A los 200 se abre la última escena. La escalera de Limbo termina con Belasco.
- Triss usa el top blanco y las vendas por defecto. `:TrissOutfit` indica qué lleva. Con 90 puntos de afinidad permanente puedes usar `:TrissOutfit armor`. Vuelve al top con `:TrissOutfit classic`. La elección se guarda para el HUD, los diálogos y las reacciones.
- `:Yggdrasil avatars` alterna los retratos. Para quitar solo las apariciones al programar usa `:lua vim.g.yggdrasil_glances = false`. `:Yggdrasil director` controla las reacciones contextuales.

Atlas necesita 76 × 22 celdas útiles. En espacios menores usa la distribución compacta sin fotografía. Para ver imágenes necesitas un terminal compatible o Chafa. Si faltan imágenes o sonidos, abre `:checkhealth yggdrasil`.

## Señales del editor

Al cambiar de región con `Espacio jr`, la selección toma un tono violeta con Shadowheart, verde con Triss y azul con Magik. La guía del bloque actual y el cursor usan la misma paleta que el resto de la región. La intensidad cambia con la luz elegida en `Espacio jl`.

| Acción | Qué verás |
| --- | --- |
| `Espacio e` | El árbol revela el archivo y lo ilumina brevemente. La ruta gana intensidad al acercarse al archivo. ◆ marca referencias de la skill para la quest activa cuando no hay un aviso de revisión o mensaje en esa fila. |
| Saltar ocho líneas o más | Un pulso corto en la salida y otro al llegar. Los saltos rápidos comparten una pausa de 180 ms. |
| `u` en modo Normal | El cambio deshecho se ilumina. Si abarca más de una pantalla, solo se marca la línea del cursor. |
| `/` o `?` | La coincidencia actual recibe el acento de la región. Las demás quedan en segundo plano. |
| Pausar sobre un diagnóstico | Si hay varios avisos o un mensaje recortado, se abre el detalle cuando hay espacio libre. Para desactivarlo usa `:lua vim.g.yggdrasil_diagnostic_details = false`. |
| Resolver el último error | Un pulso verde confirma que el archivo sigue sin errores tras una breve espera. |
| Leer el historial de Claude o Codex | `↓ new` avisa si llega salida mientras lees arriba. Pulsa `G` en modo Normal para volver al final. |

Si una skill devuelve un estado reconocido, la barra lo muestra en la terminal que lo recibió. `Confirm` indica que el agente espera confirmación. `Done` indica que reportó la tarea terminada. Los estados finales duran seis segundos. La confirmación de un commit, PR o delegación sigue su flujo habitual.

## Movimiento y rendimiento

La apertura de Atlas ilumina el logo desde el centro durante unos 320 ms al ritmo normal. Las descripciones aparecen de inmediato. Al pasar de pestaña, el acento cambia durante 150 ms. El avatar mantiene su posición mientras cambia el texto.

| Control | Resultado |
| --- | --- |
| `Espacio um` | Activar o desactivar las animaciones. |
| `:Yggdrasil` o `Espacio jo` | Ver todos los interruptores. Prueba `:Yggdrasil fog` para las transiciones de viaje, `:Yggdrasil cinema` para los efectos de escena o `:Yggdrasil drift` para el clima. |
| `Espacio jf` / `Espacio jr` / `Espacio jR` | Elegir mundo, elegir región o pasar a la siguiente. |
| `Espacio jl` / `Espacio jt` | Cambiar la luz del día o volver a ver la portada. |
| `:Yggdrasil profile balanced` | Moderar los efectos para uso diario. |
| `:Yggdrasil profile cinematic` | Activar el perfil visual completo. |
| `:Yggdrasil profile battery` / `:Yggdrasil profile auto` | Reducir actividad o seguir la alimentación eléctrica en sistemas compatibles. |
| `:Yggdrasil profile pairing` / `:Yggdrasil profile off` | Simplificar para compartir pantalla o recuperar los ajustes previos. |
| `:YggPerformance` o `Espacio jP` | Revisar tiempos, memoria y caché. Pulsa `r` para actualizar o `d` para medir un redibujado. |

## Voz y sonido

`:Voice status` muestra el modo de Fish Audio, presupuesto y cobertura. `:Voice local` reproduce el audio disponible en caché. **`:Voice live` puede consumir créditos** al generar nuevas frases. `:Voice last` muestra la última intervención y `:Voice ban` permite retirar una frase.

Abre `:YggMixer`. Usa `h` y `l` para ajustar, `0` para silenciar y `r` para reiniciar la mezcla activa. Prueba `:YggMixer scope character` y luego `:YggMixer voice 75`. También puedes usar `:YggMixer scope franchise` o `:YggMixer scope global`. Los canales sin personalizar heredan los valores globales. La aplicación de música conserva su propio volumen.

## Música

Abre el reproductor con `Espacio o` mientras suena una canción en una [fuente compatible](modules/music.md).

| Teclas | Acción |
| --- | --- |
| `Tab` / `v` | Alternar tamaño de portada y cambiar entre barras, onda o visualizador apagado. |
| `b` / `p` / `n` | Anterior, pausa o reproducción, siguiente. |
| `l` / `t` | Mostrar letras o cambiar la traducción. |
| `f` / `F` / `h` | Marcar favorita, ver favoritas o consultar historial local. |
| `w` / `q` | Abrir el resumen o cerrar el reproductor. |

`:MusicHistory` abre el historial y `:MusicHistory!` las favoritas. `:YggWrapped` relaciona música y actividad. Prueba `:YggWrapped 2026-12` para un mes o `:YggWrapped! 2026` para un proyecto. Enter copia un título y `y` copia la lista.

## Git y pull requests

`:YggProvider` permite elegir Claude, Codex o preguntar en cada operación. Ejemplos útiles son `:YggProvider commit codex` y `:YggProvider pr ask`. Por defecto se usa Claude. El proveedor elegido recibe el contexto del cambio.

| Atajo | Acción |
| --- | --- |
| `Espacio ps` / `Espacio ph` | Estado y últimos 50 commits. |
| `Espacio pc` | Preparar un commit. Elige solo los fragmentos preparados para conservar una selección parcial. |
| `Espacio pp` | Elegir origen y destino, ver el diff y preparar una PR. |
| `Espacio pr` | Analizar una PR. También funciona `:Review 123` o la URL completa. |
| `Espacio pd` / `Espacio pf` / `Espacio pt` | Preparar revisión local, respuesta a comentarios o plan de pruebas. |
| `:CI` | Consultar la ejecución de la rama activa. |

**Dentro del borrador, `:w` guarda en local y Ctrl-S ejecuta el commit o publica la PR.** En modo Normal, Ctrl-D muestra el diff, Ctrl-R pide otra versión y Ctrl-H recupera una de las diez versiones en memoria. Cierra la vista del diff con `q`.

## Claude, Codex y tickets

- `Espacio acc` abre Claude y `Espacio aoo` abre Codex. En Codex, `Espacio aob`, `Espacio aos` y `Espacio aol` envían el archivo, la selección o la función. `Espacio aoe` prepara una consulta sobre diagnósticos.
- `Espacio aoF` o `:CodexFullscreen` abre Codex a pantalla completa. Repite en modo normal para volver al panel sin cerrar la conversación. En Claude usa `Espacio acF` o `:ClaudeFullscreen`.
- Con Ctrl y clic sobre una ruta local en Codex o Claude vuelves a la vista dividida y el archivo recibe el foco. Puedes ir directo a una sección como `docs/guia.md#instinct` o a una posición como `init.lua:12:3`.
- Para desplazarte en Codex usa la rueda o pulsa `Ctrl-\\` y luego `Ctrl-N`. Navega con los movimientos de Vim y vuelve a escribir con `i`. Reinicia las terminales que ya estaban abiertas antes del cambio de scroll.
- `Espacio js` abre el selector de [20 skills](modules/skills.md). En modo Visual, `Espacio jA` incluye la selección.

### Un ticket de principio a fin

1. Abre el proyecto y pulsa `Espacio pa` o ejecuta `:Quest ABC-123 implementation`. `Espacio pn` retoma el siguiente paso.
2. Elige **Analyze ticket**, revisa el prompt y envíalo desde Claude o Codex. Guarda los criterios que confirmaste con **Record analysis**. El resumen se comparte con el proveedor. Usa **Add note** para notas privadas.
3. Elige **Implement**, registra el resultado con **Record implementation** y verifica el plan. Ejecuta `:Trial` y revisa el diff.
4. Con `Espacio pc` y `Espacio pp` prepara los borradores con el contexto de la quest. Revisa cada uno antes de confirmar con Ctrl-S.
5. Si solo analizas para Hakim, arranca con `:Quest ABC-123 triage`. Después del análisis usa **Delegate**, asigna en Jira y registra el nombre con **Record confirmed assignment**. Esto cierra tu parte localmente. Desde el historial usa `r` para revisar su PR con el resumen, `f` para seguimiento o `l` para vincular otro proyecto.
6. En Atlas, las tres pestañas conservan el orden de inicio, pendientes y recuerdos. Su nombre cambia con el universo. `:YggStorage` muestra espacio, limpieza y respaldos. Consulta los [detalles de Campaign](modules/campaign.md).

Para guardar ventanas y posiciones usa `:YggWorkspace ABC-123`. Registra el proyecto con `a` y vuelve con `Espacio jW`. Los puntos de control omiten texto sin guardar y procesos.

## Trabajo en paralelo

`:SpiritSummons` o `Espacio jg` permite trabajar con Claude y Codex en directorios Git separados. `n` crea uno desde HEAD. Los cambios locales pendientes quedan en el original. Prepara con `p`, abre con Enter y pega con Ctrl-G seguido de `p` en la terminal. Revisa antes de enviar.

En `:SpiritOps` o `Espacio jO`, filtra con `f`, abre el diff con `d` o marca una tarea con Espacio y compárala con otra usando `c`. Para [integrar cambios](modules/roadmap.md#integrating-changes-from-a-spirit), abre Spirit Summons en el destino, pulsa `i`, elige archivo, marca fragmentos con Tab y confirma con Ctrl-S. La integración deja los cambios sin preparar para commit.

## Pruebas y progreso

| Comando | Uso |
| --- | --- |
| `:Trial` o `Espacio TT` | Ejecutar las pruebas del proyecto en segundo plano. |
| `:BossRush` o `Espacio cB` | Revisar errores y advertencias de archivos cargados del repositorio. Enter salta, `a` ofrece acciones e `i` prepara una pregunta. |
| `Espacio cI` | Revisar los diagnósticos del archivo actual. |
| `:TimeTravel` o `Espacio cT` | Seguir la función o selección por el historial de Git. Enter abre el parche. |
| `:Map` | Explorar carpetas con errores o tareas pendientes. |
| `:SkillTree` o `Espacio jS` | Practicar movimientos de Vim. Pulsa `p` para iniciar o pausar. |
| `:Expedition 25` | Empezar 25 minutos de concentración. Termina antes con `:Expedition stop`. |
| `:Bestiary`, `:Feats`, `:Chronicle` | Consultar enemigos, logros y actividad semanal. |
| `:Wrapped week` / `:Wrapped` | Ver el resumen semanal o anual. |

Para profundizar, consulta las [teclas](../README.md#keys) y los [comandos](../README.md#commands), la [guía de flujos](modules/roadmap.md), [Git](modules/git.md), [voz](modules/voice.md) y [configuración](modules/settings.md).
