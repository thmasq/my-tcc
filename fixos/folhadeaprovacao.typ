// ============================================================================
// fixos/folhadeaprovacao.typ
// Folha de aprovação (fixos/folhaDeAprovacao.tex + abntex2 \assinatura)
// ============================================================================
#import "config.typ": *

// Comando \assinatura do abnTeX2: linha de 8cm x 1pt com 0.7cm acima
#let assinatura(nome, papel) = {
  align(center)[
    #box(width: 8cm)[
      #set align(center)
      #set par(
        first-line-indent: 0pt,
        justify: false,
        leading: leading-single-12,
        spacing: 2pt,
      )
      #set text(font: fonte-roman-12, size: tam-normalsize, hyphenate: false)
      #v(1.34cm)
      #line(length: 8cm, stroke: 1pt + black)
      #v(3.5pt)
      #strong[#nome] \
      #papel
    ]
  ]
}

#let folha-de-aprovacao(
  autor: "",
  titulo: "",
  preambulo: "",
  local: "",
  data-aprovacao: "",
  data: "",
  orientador: "",
  membros: (),
) = {
  cleardoublepage()
  [#metadata((bookmark: "Folha de aprovação"))#label("abnt-bookmark")]

  set par(leading: leading-single-12, spacing: parskip-abnt)
  set text(font: fonte-roman-12, size: tam-normalsize)

  v(2.5pt)
  align(center)[
    #text(font: fonte-sans-12, size: tam-large)[#autor]
  ]

  v(1.6fr)

  align(center)[
    #text(font: fonte-sans-10, size: tam-Large, weight: "bold")[#titulo]
  ]

  v(0.8fr)

  pad(left: 47.5%, right: 2.5%)[
    #set par(justify: true, first-line-indent: 0pt, leading: leading-single-12)
    #preambulo
  ]

  v(1.05fr)

  par(first-line-indent: (amount: recuo-paragrafo, all: true), justify: true)[
    Trabalho aprovado. #local, #data-aprovacao:
  ]

  v(0.5cm)

  assinatura(orientador, "Orientador")
  for membro in membros {
    assinatura(membro.nome, membro.papel)
  }

  v(0.7cm)

  align(center)[
    #set par(
      first-line-indent: 0pt,
      justify: false,
      leading: leading-single-12,
      spacing: 11pt,
    )
    #set text(font: fonte-roman-12, size: tam-large)
    #local
    #parbreak()
    #data
  ]

  v(1cm + 10pt)

  cleardoublepage()
}
