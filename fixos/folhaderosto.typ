// ============================================================================
// fixos/folhaderosto.typ
// Folha de rosto padrão abnTeX2 (\imprimirfolhaderosto*)
// ============================================================================
#import "config.typ": *

#let folha-de-rosto(
  autor: "",
  titulo: "",
  preambulo: "",
  instituicao: none,
  orientador: "",
  orientador-rotulo: "Orientador:",
  coorientador: none,
  coorientador-rotulo: "Coorientador:",
  local: "",
  data: "",
  verso-ficha: true,
) = {
  // Bookmark PDF invisível para Folha de Rosto
  [#metadata((bookmark: "Folha de rosto"))#label("abnt-bookmark")]

  set par(
    first-line-indent: 0pt,
    justify: false,
    leading: leading-onehalf-12,
    spacing: 14.2pt,
  )

  v(2.5pt)
  align(center)[
    #text(font: fonte-sans-12, size: tam-large)[#autor]
  ]

  v(1.95fr)

  align(center)[
    #text(font: fonte-sans-10, size: tam-Large, weight: "bold")[#titulo]
  ]

  v(1.15fr)

  if preambulo != "" and preambulo != none {
    // \hspace{.45\textwidth}\begin{minipage}{.5\textwidth} dentro de \begin{center}
    // centraliza 0.95\textwidth -> margem esquerda efetiva = 0.475\textwidth
    pad(left: 47.5%, right: 2.5%)[
      #set par(
        justify: true,
        first-line-indent: 0pt,
        leading: leading-single-12,
        spacing: leading-single-12,
      )
      #set text(font: fonte-roman-12, size: tam-normalsize)
      #preambulo
    ]
    v(0.8fr)
  }

  if instituicao != none and instituicao != "" {
    align(center)[
      #set text(font: fonte-roman-12, size: tam-normalsize)
      #if type(instituicao) == array {
        for (i, linha) in instituicao.enumerate() {
          if i > 0 { parbreak() }
          linha
        }
      } else {
        instituicao
      }
    ]
    v(0.95fr)
  }

  align(center)[
    #set text(font: fonte-roman-12, size: tam-large, hyphenate: false)
    #orientador-rotulo #orientador
    #if coorientador != none and coorientador != "" {
      parbreak()
      [#coorientador-rotulo #coorientador]
    }
  ]

  v(0.9fr)

  align(center)[
    #set text(font: fonte-roman-12, size: tam-large)
    #local
    #parbreak()
    #data
  ]

  v(1cm + 14pt)

  // \imprimirfolhaderosto* termina com \newpage (para a ficha catalográfica ir no verso)
  if verso-ficha {
    pagebreak()
  } else {
    cleardoublepage()
  }
}
