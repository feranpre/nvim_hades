; Python dentro de Ren'Py: `$ ...`, bloques python / init python, valores de
; define / default, condiciones y argumentos entre paréntesis
((python_content) @injection.content
  (#set! injection.language "python"))

((python_expression) @injection.content
  (#set! injection.language "python"))

((bracketed) @injection.content
  (#set! injection.language "python"))
