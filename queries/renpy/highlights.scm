; Resaltado de Ren'Py. Adaptado de las consultas para Zed de
; https://github.com/rockettap/renpy-devtools (licencia MIT, Copyright (c) 2026
; Oleksandr).
;
; Los nombres de nodos son los de la revisión de renpy-tree-sitter fijada en
; lua/plugins/treesitter.lua: si se cambia y alguno ya no existe, falla la
; consulta entera. Si varios patrones capturan el mismo nodo, gana el último.

; Etiquetas y saltos
(label_statement name: (label_name) @function)
(menu_statement name: (label_name) @function)
(jump_statement target: (label_name) @function)
(call_statement target: (label_name) @function)
(call_statement from: (label_name) @function)

; Diálogo
(say_statement who: (dotted_name) @variable.member)
(say_attribute) @attribute

; define / default
(define_statement name: (variable_name) @variable)
(default_statement name: (variable_name) @variable)

; Imágenes
(image_name) @constant
(image_specifier) @constant
(layeredimage_statement name: (image_name) @constant)

; Transiciones y transformaciones
(with_statement transition: (simple_expression) @function)
(say_statement transition: (simple_expression) @function)
(show_statement transition: (simple_expression) @function)
(scene_statement transition: (simple_expression) @function)
(hide_statement transition: (simple_expression) @function)
(window_statement transition: (simple_expression) @function)
(show_property transforms: (simple_expression) @function)
(camera_statement transforms: (simple_expression) @function)
(show_layer_statement transforms: (simple_expression) @function)

; Pantallas, transformaciones, estilos y traducciones
(screen_statement name: (identifier) @function)
(show_screen_statement name: (identifier) @function)
(hide_screen_statement name: (identifier) @function)
(call_screen_statement name: (identifier) @function)
(transform_statement name: (dotted_name) @function)
(testcase_statement name: (identifier) @function)
(style_statement name: (identifier) @type)
(style_statement parent: (identifier) @type)
(translate_statement language: (identifier) @attribute)
(translate_statement id: (identifier) @label)
(user_statement name: (identifier) @keyword)

; Líneas de pantallas, ATL, estilos e imágenes por capas: el nombre es una
; propiedad salvo que sea una de estas palabras
(element name: (identifier) @property)

((element name: (identifier) @keyword)
  (#any-of? @keyword
    "add" "areapicker" "bar" "button" "dismiss" "drag" "draggroup" "fixed"
    "frame" "grid" "has" "hbox" "hotbar" "hotspot" "image" "imagebutton"
    "imagemap" "input" "key" "label" "mousearea" "nearrect" "null" "on" "side"
    "text" "textbutton" "timer" "transform" "vbar" "vbox" "viewport" "vpgrid"
    "window" "use" "transclude" "if" "elif" "else" "for" "in" "showif" "pass"
    "break" "continue" "animation" "block" "choice" "contains" "event"
    "function" "parallel" "repeat" "time" "warp" "pause" "linear" "ease"
    "easein" "easeout" "always" "group" "attribute"))

((element (identifier) @keyword)
  (#any-of? @keyword "if" "else" "in" "not" "and" "or" "at" "as"))

[
  "label" "menu" "jump" "call" "return" "pass" "if" "elif" "else" "while"
  "init" "python" "in" "define" "default" "image" "scene" "show" "hide" "with"
  "at" "as" "behind" "onlayer" "zorder" "expression" "layer" "camera" "window"
  "auto" "pause" "play" "queue" "stop" "voice" "sustain" "set" "from" "fadein"
  "fadeout" "volume" "loop" "noloop" "screen" "transform" "style" "is"
  "translate" "strings" "old" "new" "layeredimage" "testcase" "nvl" "clear"
  "early" "offset" "id"
  "$"
] @keyword

["True" "False"] @boolean

["=" "+=" "|=" "-" "@"] @operator

(operator) @operator

[":" "." ","] @punctuation.delimiter

(number) @number
(comment) @comment @spell
(string) @string

; Dentro del texto: [variable], {etiqueta} y escapes
(interpolation) @character.special
(text_tag) @tag
(escape_sequence) @string.escape
