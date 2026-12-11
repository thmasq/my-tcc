// ============================================================================
// fixos/capa.typ
// Capa personalizada da Faculdade UnB Gama (FGA) — fixos/customizacoes.sty
// ============================================================================
#import "config.typ": *

#let capa(
  instituicao: none,
  curso: "",
  titulo: "",
  autor: "",
  orientador: "",
  local: "",
  data: "",
  imagem-capa: "../figuras/capa.svg",
) = {
  // Página da capa com imagem de fundo em página inteira (A4)
  page(
    margin: (
      left: margem-interna,
      right: margem-externa,
      top: margem-superior,
      bottom: margem-inferior,
    ),
    numbering: none,
    header: none,
    footer: none,
    background: if imagem-capa != none {
      align(center + horizon)[
        #image(imagem-capa, width: 100%, height: 100%, fit: "contain")
      ]
    },
  )[
    #set par(
      first-line-indent: 0pt,
      leading: leading-onehalf-12,
      spacing: 13.7pt,
    )
    #set text(font: fonte-roman-12, size: tam-large)

    // \vspace*{2.9in} + offset inicial do ambiente \center do abnTeX2
    #v(2.9in + 28.5pt)

    #align(center)[
      #strong[
        #if type(instituicao) == array {
          for (i, linha) in instituicao.enumerate() {
            if i > 0 { parbreak() }
            linha
          }
        } else {
          instituicao
        }
        #parbreak()
        #curso
      ]
    ]

    #v(1.5in - 3.5pt)

    #align(center)[
      #text(font: fonte-sans-10, size: tam-LARGE, weight: "bold")[#titulo]
    ]

    #v(1fr)

    #align(right)[
      #strong[Autor: #autor]
      #parbreak()
      #strong[Orientador: #orientador]
    ]

    #v(0.2in + 12pt)

    #align(center)[
      #strong[#local]
      #parbreak()
      #strong[#data]
    ]

    #v(1in + 2.5pt)
  ]

  // Verso em branco da capa (twoside/openright \cleardoublepage)
  // Reinicia counter(page) para 0 ao final da capa para que a Folha de Rosto (folha 3)
  // inicie com PDF PageLabel "1" e a Introdução (folha 29) exiba "27 (29 de 61)".
  page(numbering: none, header: none, footer: none)[
    #v(1fr)
    #counter(page).update(0)
  ]
}
