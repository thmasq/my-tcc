// ============================================================================
// fixos/fichacatalografica.typ
// Ficha catalográfica no verso da folha de rosto (fixos/fichaCatalografica.tex)
// ============================================================================
#import "config.typ": *

#let ficha-catalografica(
  autor: "",
  titulo: "",
  local: "",
  data: "",
  orientador: "",
  orientador-rotulo: "Orientador:",
  tipo-trabalho: "Trabalho de Conclusão de Curso",
  instituicao: none,
  instituicao-sede: "Universidade de Brasília",
  unidade: "Faculdade UnB Gama",
  palavras-chave: (),
  cdu: "",
) = {
  set par(
    first-line-indent: 0pt,
    justify: false,
    leading: leading-single-10,
    spacing: leading-single-10,
  )
  set text(font: fonte-roman-10, size: tam-footnotesize)

  v(1fr)

  line(length: 100%, stroke: 0.48pt + black)

  v(16pt)

  align(center)[
    #box(width: 12.5cm)[
      #set align(left)

      // Nome do autor
      #autor \
      #h(0.5cm)#titulo/ #autor. – #local, #(data)- \
      #h(0.5cm)#context {
        let total = counter(page).final().first()
        let last-loc = query(<abnt-last-page>)
        if last-loc.len() > 0 {
          link(last-loc.last().location(), text(fill: cor-link)[#total])
        } else {
          text(fill: cor-link)[#total]
        }
      } p. : il. (algumas color.) ; 30 cm.

      #v(10pt)

      // Orientador
      #h(0.5cm)#orientador-rotulo #orientador

      #v(10pt)

      // Tipo de trabalho -- Instituição, Data.
      #pad(left: 0.5cm)[
        #tipo-trabalho – #if type(instituicao) == array {
          for (i, linha) in instituicao.enumerate() {
            if i > 0 { linebreak() }
            linha
          }
        } else {
          instituicao
        } , #data.
      ]

      #v(4pt)

      // Palavras-chave e entradas secundárias
      #par(first-line-indent: (amount: 0.5cm, all: true), justify: true)[
        #for (idx, kw) in palavras-chave.enumerate() {
          [#(idx + 1). #kw. ]
        }I. #orientador. II. #instituicao-sede. III. #unidade. IV. #titulo
      ]

      #v(12pt)

      // CDU
      #h(8.75cm)CDU #cdu
    ]
  ]

  v(20pt)

  line(length: 100%, stroke: 0.48pt + black)

  cleardoublepage()
}
