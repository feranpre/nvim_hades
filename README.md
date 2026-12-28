# nvim_hades

Configuración de Neovim orientada a R, Quarto y Markdown. `<localleader>` es `,`.
Pulsando `,` aparece el menú de which-key con todo lo disponible en cada sitio.

## R (`.R`)

| Atajo | Acción |
|---|---|
| `,rs` / `,rq` / `,rc` | arrancar / cerrar / limpiar la consola de R |
| `<S-Enter>` | ejecutar la línea |
| `<C-Enter>` | ejecutar el bloque y bajar |
| `,rl` / `,rp` | línea (o selección) / párrafo |
| `,sf` | mandar el archivo entero |
| `,sc` | mandar el pipeline desde el principio hasta el paso del cursor (para depurarlo paso a paso) |
| `,ss` | mandar la sección del cursor (de su título al siguiente) |
| `,su` | mandar todo el script hasta la línea del cursor |
| `,so` | evaluar la línea e insertar el resultado debajo como comentario |
| `gO` / `]]` / `[[` | índice del documento / sección siguiente / anterior. Títulos: `#' ## Título` y secciones de RStudio `# Título ----` |
| `,vt` / `,vs` | `str()` / `summary()` del objeto bajo el cursor en ventana flotante (repetir para entrar, `q` cierra) |
| `,vd` | ver un data.frame |
| `,p` / `,h` / `,o` | imprimir objeto / ayuda / explorador de objetos |
| `Alt+-` / `Alt+m` | insertar ` <- ` / ` \|> ` |
| `,ep` / `,eh` / `,em` | exportar a PDF / HTML / Markdown (los `#'` son el texto, como `knitr::spin`) |
| `,b…` | desarrollo de paquetes (build, check, test, document…) |
| `,rC` / `:RRebuildCompl [paquete]` | rehacer el autocompletado de un paquete reinstalado sin cambiar de versión (feR por defecto) |

La ventana de la consola de R es solo para R: si se abre otro archivo desde
ella (`:e`, `<S-h>` / `<S-l>`, Telescope, oil...), se abre en la ventana de
edición y la consola se queda. `<leader>bd` cierra el buffer sin cerrar su
ventana (pone otro buffer o uno vacío), así que la consola no se pierde; en la
propia consola no hace nada.

R.nvim solo rehace la lista de autocompletado de un paquete cuando cambia su
versión: si reinstalas feR con funciones nuevas y la misma versión, no
aparecen al escribir `feR::`. `,rC` la rehace en un R aparte y hace que el
autocompletado la vuelva a leer sin reiniciar nada.

Las rutas relativas dentro de una cadena se completan sin poner `./` delante:
`feR::load("DATOS_BASE/` propone los archivos de esa carpeta (y `"DAT`, las
carpetas que empiezan así). En los `.R` se buscan desde el directorio de
trabajo (el de R); en `.qmd`, `.Rmd` y `.md`, desde la carpeta del documento,
también en enlaces `](img/`. Fuente `rutas` de blink.cmp
(`lua/config/utils/blink_rutas.lua`).

Al pulsar Intro en una línea `#'` se continúa el comentario. Al guardar, el
código se formatea con [air](https://posit-dev.github.io/air/) (si está
instalado) y se revisa con lintr (si el paquete está instalado).

## Exportar (`,ep` / `,eh` / `,em`)

Mientras exporta aparece una ventana abajo a la derecha con la barra de
progreso, el bloque en curso (y el paso dentro del bloque cuando feR recorre
muchas variables), el tiempo transcurrido y una estimación de lo que queda.
También se ve en la barra de estado. `,ex` (o `:ExportCancel`) la cancela.

`,ew` exporta cada vez que guardas (pregunta el formato; otra vez `,ew` lo
quita). La primera vez abre el resultado: los visores de PDF que recargan
solos (zathura, evince, okular, sioyek) muestran siempre la última versión; en
HTML basta con recargar el navegador. Si guardas mientras exporta, se vuelve a
exportar al terminar.

Los `.R`, `.qmd` y `.Rmd` se exportan con Quarto, así que la cabecera es la
de Quarto (`format: html: ...`; el snippet `_informe` la trae
hecha). El índice y la numeración también se leen de una cabecera antigua de
rmarkdown (`output: html_document: toc / toc_depth / number_sections`).

En HTML el índice va en una columna fija a la izquierda (también en los
`.md`), y las tablas anchas pueden ocupar el espacio libre de la derecha. El
botón de arriba a la izquierda, o la tecla `i`, lo oculta; el navegador
recuerda la elección. En pantallas estrechas empieza oculto. Se muestran
todos los niveles hasta `toc-depth` (`toc-expand` y `toc-location` dan igual).

`,em` (o `:Export md`) deja un `.md` de GitHub junto al `.R`, `.qmd` o `.Rmd`,
con los resultados ya calculados y las figuras en `<nombre>_files/`. `,eM` lo
abre además en una ventana al lado. Los `.R` se exportan con
`feR::render_spin(output_format = "md")` si está instalado feR 0.6.0.9067 o
posterior; si no, o si la cabecera es solo de Quarto (`format:` o `execute:`
sin `output:`, como la de `,Pn`), con Quarto. Si ya hay un `.md` con ese nombre escrito
a mano, no lo sobrescribe y avisa.

Para que el progreso se lea bien, pon nombre a los bloques: `#+ descriptivos`.

## Quarto / R Markdown / Markdown

Dentro de un chunk aparece el menú `,r` del lenguaje (R va a la misma consola
que los `.R`); fuera, el de quarto (`,q`) o markdown (`,m`, `,t`).

| Atajo | Acción |
|---|---|
| `<S-Enter>` | ejecutar el chunk |
| `,sf` | ejecutar todos los chunks de R |
| `Alt+r` | insertar un chunk de R |
| `,ep` / `,eh` / `,em` (`,eP` / `,eH` / `,eM` abren) | exportar a PDF / HTML / Markdown con `scripts/templates/hades` (a Markdown, no desde un `.md`) |
| `,qr` / `,qp` | quarto render / preview |
| `,qn` / `,qh` / `,qP` | presentación nueva / a HTML / a PDF |
| `,qi` / `:SlidesImport archivo` | importar un PowerPoint o LibreOffice (`.pptx`, `.ppt`, `.odp`); también `i` en la portada |

### Escribir texto (markdown, quarto, R markdown)

- Las líneas largas se ven partidas por palabras (el archivo no cambia) y
  `j` / `k` se mueven por líneas de pantalla.
- `gO` abre el índice del documento; `]]` / `[[` saltan entre secciones.
- Con una selección: `,mb` negrita, `,mi` cursiva, `,mc` código, `,mk` enlace.
- Ortografía en castellano e inglés: `<leader>s` (o `:Ortografia`) la activa;
  la primera vez descarga el diccionario. `z=` da sugerencias, `]s` / `[s`
  saltan entre errores y `zg` añade la palabra al diccionario. Si el
  diccionario está instalado, se activa sola en estos archivos.

### Presentaciones de clase (Quarto + reveal.js)

`,qn` crea una presentación nueva (o `s` en la portada). Se escribe en
markdown normal, sin posiciones; la plantilla trae un ejemplo de cada cosa:

```markdown
# Bloque                             <- divisor de sección (fondo de color, título grande)
## Título de la diapositiva          <- banda de color arriba
- puntos, **negrita**, [rojo]{.rojo}, [verde]{.verde}, [azul]{.azul}
![](img/foto.png){.r-stretch}        <- ocupa el alto que queda
::: {.caja} / {.aviso} / {.gris}     <- cuadros de color
::: {.grande}                        <- frase grande
:::: {.columns}                      <- columnas (::: {.column width="50%"})
. . .                                <- lo siguiente aparece al avanzar
[respuesta]{.fragment}               <- lo mismo dentro de una línea
::: notes                            <- notas del ponente
## {.portada}                        <- portada / cierre
## {background-image="img/x.png" background-size="contain"}  <- imagen a pantalla completa
```

Si el contenido no cabe, la letra de esa diapositiva se reduce sola. Los
colores están al principio de `clase.scss`.

Fórmulas en LaTeX: `$...$` en línea y `$$...$$` aparte. Se convierten a
MathML (`html-math-method: mathml`), que dibuja el propio navegador: no hace
falta internet ni al generar ni al presentar. Para que se vean como en LaTeX
conviene tener una fuente matemática instalada (Fedora: `stix-math-fonts`;
Debian/Ubuntu: `fonts-stix`).

En el navegador: `S` vista del ponente (notas, reloj y siguiente), `F`
pantalla completa, `O` vista general. Para proyectar: pantallas en modo
«extender», la ventana de la presentación al proyector (y `F`), la del
ponente en el portátil.

`,qi` (o `i` en la portada, o `:SlidesImport archivo`) convierte un
PowerPoint o LibreOffice (`.pptx`, `.ppt`, `.odp`; los `.pptx` necesitan
LibreOffice) a este formato con `scripts/odp2qmd.py`: títulos, texto, listas,
cuadros de color, columnas, imágenes y notas. No convierte animaciones ni
tablas. Con `python3 scripts/odp2qmd.py archivo --fiel` se copia la
composición exacta (cuadros con posición fija), más parecida al original pero
más incómoda de editar.

Para imprimir con notas: abrir el `.html` con `?print-pdf&showNotes=separate-page`
al final de la dirección e imprimir a PDF desde el navegador.

## Snippets

Todos los snippets empiezan por `_`, y el menú de completado solo los
ofrece cuando la palabra que se escribe empieza por `_`. Así no aparecen
mientras se escribe código o texto normal. Los de friendly-snippets y los de
los servidores de lenguaje también se piden con `_` delante (`_for`, `_if`...).

En el texto de markdown, Quarto y Rmd, `_` también abre la cursiva
(`_texto_`): ahí el menú solo sale si lo escrito es el principio del nombre
de un snippet (`_fi` → `_fig`). Dentro de los bloques de código, como siempre.

Las sugerencias (texto, snippets, LSP) se aceptan con `Ctrl-y`; `Enter`
nunca acepta, siempre hace salto de línea (y continúa las listas en markdown).
`Ctrl-n` / `Ctrl-p` o `Tab` / `S-Tab` mueven la selección y `Ctrl-e` cierra el menú.

### Snippets de R (escribir el prefijo y elegir en el menú de completado)

Todos empiezan por `_`. Por defecto usan **feR** (`datos`, en
`DATOS_R/datos.RData`); la variante `__base` hace lo mismo con R base o
paquetes estándar (`DATOS`, en `DATOS_R/DATOS.RData`). Los de análisis,
regresión, supervivencia, gráficos y datos funcionan en `.R`, `.qmd` y `.Rmd`.
Están en `snippets/r/*.json`.

| Prefijo (feR) | `__base` | Inserta |
|---|:-:|---|
| `_carga_datos` | ✓ | script de importación: cabecera, `source("00_config.R")`, leer `DATOS_BASE/…` y guardar en `DATOS_R` |
| `_cargar` | ✓ | cargar los datos ya preparados |
| `_factor`, `_cortar`, `_recodificar`, `_filtrar`, `_fechas`, `_exportar` | | preparar variables (R base) |
| `_describe`, `_describe_grupo`, `_describe_todo` | ✓ | descripción de una, varias o por grupos |
| `_compare`, `_compare_pareado`, `_compare_vars` | ✓ | comparar con un grupo / pareado / varias variables |
| `_cor`, `_normalidad`, `_homocedasticidad` | ✓ | correlación, normalidad, igualdad de varianzas |
| `_fiabilidad`, `_acuerdo` | ✓ | alfa/omega de una escala, kappa/Bland-Altman |
| `_tabla_cruzada` | | tabla de contingencia con % |
| `_reg`, `_reg_lineal`, `_reg_log_bin`, `_reg_ordinal`, `_reg_cox` | ✓ (no `_reg`) | regresiones |
| `_supervivencia` | ✓ | Kaplan-Meier y log-rank |
| `_gg_boxplot`, `_gg_barras`, `_gg_histograma`, `_gg_dispersion`, `_gg_save` | ✓ | gráficos (ggplot2 con el tema de feR / R base) |
| `_gg_radar`, `_graficos` | | radar (fmsb) / gráficos de un resultado de feR |
| `_config` | ✓ | `00_config.R`: rutas, grupo, variables, `defaults()` de feR, opciones de knitr y tema de gráficos (solo `.R`) |
| `_require`, `_funcion`, `_por_variable`, `_paquetes` | | utilidades (solo `.R`) |

Informes: en `.R` (al estilo `knitr::spin`, se exportan con `,ep` / `,eh`)
`_informe` / `_informe__base`, `_seccion`, `_texto`, `_fig`, `_tabla`, `_nota`,
`_formula`, `_asis`, `_chunk` (asis, sin código ni `##`); en `.qmd` / `.Rmd`,
`_informe` / `_informe__base`, `_chunk`, `_rchunk`, `_rfig`, `_rtbl`.

El texto de teoría que antes era el snippet `_teoria` está en
`scripts/templates/r/teoria.R` (feR lo genera con `theory = TRUE`).

## Proyectos

Cada proyecto es una carpeta. La portada de Neovim muestra los **proyectos
recientes** (teclas `1`…`8`), `p` abre la lista completa y `P` crea uno nuevo.

| Atajo | Acción |
|---|---|
| `<leader>p` / `,Pp` / `:Projects` | lista de proyectos: `Enter` abre, `Ctrl-n` nuevo, `Ctrl-x` quitar de la lista, `Ctrl-a` añadir la carpeta actual |
| `,PN` / `:ProjectNew` | nuevo proyecto: carpeta (por defecto en `~/Proyectos`, se cambia en `lua/config/hades.lua`) y tipo: análisis de R (`.Rproj`, `.lintr`, `air.toml`, carpetas `DATOS_*`, git), R básico, app de Bangle.js 2 o carpeta vacía |
| `,Pa` / `:ProjectAdd` | añadir la carpeta actual a la lista |

Al abrir un proyecto, Neovim cambia su directorio de trabajo a esa carpeta y
abre el último archivo que editaste en ella (o la carpeta, con oil). Si es un
proyecto de R (tiene `.Rproj`, `DESCRIPTION`, `renv.lock` o scripts de R),
también cambia el de R: `setwd()` si R ya está abierto; si no, R arrancará en
esa carpeta. Abrir `nvim` dentro de una carpeta con `.Rproj` la apunta en la
lista.

### Utilidades de proyecto de R (`,P`, en cualquier buffer)

La raíz del proyecto es la carpeta con un `.Rproj` más cercana a la carpeta de
trabajo de Neovim (o esa misma carpeta).

| Atajo | Acción |
|---|---|
| `,Pc` | crear proyecto en la carpeta de trabajo: `.Rproj`, `.lintr`, `air.toml` |
| `,Pd` | carpetas `DATOS_BASE`, `DATOS_R`, `DATOS_EXPORTADOS`, `GRAFICOS`, `versiones` |
| `,Pg` | `git init` + `.gitignore` para R |
| `,Pn` | informe `.R` nuevo con la cabecera del snippet `_informe` |
| `,Pf` | buscar archivos del proyecto |
| `,Pl` | lintr de todo el proyecto en la lista quickfix |
| `,Pw` | `setwd()` de R a la raíz del proyecto |
| `,Pr` / `,Ps` / `,PR` / `,Pu` | renv: init / snapshot / restore / status |

Nunca se sobrescribe un archivo que ya exista.

## Bangle.js 2

Crear una app: `<leader>p`, `Ctrl-n` (o `,PN`), carpeta y tipo **App de
Bangle.js 2**; después pregunta si es aplicación, reloj o widget. Crea el código
de ejemplo, el icono y `metadata.json`, con el formato de
[BangleApps](https://github.com/espruino/BangleApps).

La primera vez, `:BangleInstall` instala la herramienta oficial `espruino` (hace
falta `npm`) y los tipos de la API; ejecutarlo otra vez los actualiza. En el
reloj, `Settings` → `Bluetooth` debe tener `BLE` y `Programmable` activados.

En los `.js` de una app:

| Atajo | Acción |
|---|---|
| `,rr` | ejecutar en el reloj sin instalar; mientras siga conectado, **cada vez que guardas se vuelve a enviar** |
| `,ri` | instalar en el reloj, con su icono en el menú |
| `,rs` / `,rq` | abrir / cerrar la consola de JavaScript del reloj |
| `,rl` / `<S-Enter>` | ejecutar la línea (`,rl` también la selección) en la consola abierta |
| `,re` | abrir el emulador en el navegador, con el código de la app |

En la consola se escribe directamente. `Esc` pasa a modo normal (`i` para volver
a escribir) y `Ctrl-h/j/k/l` cambia de ventana.

Autocompletado, ayuda (`K`) e ir a definición de la API (`Bangle`, `g`,
`require("Layout")`...) con `ts_ls`. Con `// @ts-check` en la primera línea
también avisa de errores de tipos (los tipos oficiales no son perfectos y dan
alguno falso). `:BangleSetup` lo prepara en una app que ya existía. Snippets:
`_bangle_menu`, `_bangle_layout`, `_bangle_ajustes`, `_bangle_gps`...

Si no conecta:

- El reloj solo admite una conexión: desconéctalo del móvil (Gadgetbridge) o
  del IDE web.
- `bluetoothctl power on`.
- Si en la consola salen repetidas las letras y las respuestas, hay otro programa
  escuchando al reloj (casi siempre una pestaña con el IDE web); los comandos se
  ejecutan una sola vez. Ciérralo y pulsa `,rq` y `,rs`.
- Con varios relojes, pon el nombre completo o la dirección en `bangle.device`,
  en `lua/config/hades.lua`.

Un widget no se puede ejecutar suelto: se instala con `,ri`.

## Ren'Py

En los `.rpy` de un proyecto (carpeta con `game/`):

| Atajo | Acción |
|---|---|
| `,rr` | ejecutar el juego |
| `,rw` | ejecutarlo empezando justo antes de la línea del cursor (tiene que estar dentro de un `label`) |
| `,rc` | revisar el proyecto con `lint`; los avisos van a la lista quickfix |
| `,rq` | cerrar el juego |

Si el juego falla, los errores de sintaxis y de ejecución también van a la
lista quickfix.

Hace falta el [SDK de Ren'Py](https://www.renpy.org/latest.html) descomprimido
en `~` o `/opt` (`renpy-…-sdk`); si está en otro sitio, se indica en `RENPY_SDK`
o en `renpy.sdk`, en `lua/config/hades.lua`.

`:RenpyInstall` instala con `uv`
[renpy-language-server](https://github.com/rockettap/renpy-language-server):
autocompletado, ayuda, ir a definición, renombrar y avisos. Con él, los `.rpy`
se formatean al guardar.

## Dependencias de R

```r
install.packages(c("lintr", "renv", "styler", "devtools", "rmarkdown"))
```

Además: [air](https://posit-dev.github.io/air/), `quarto`, `pandoc` y TeX Live
(ver `scripts/templates/hades/README.md`), y `tree-sitter-cli` con Neovim 0.12.
