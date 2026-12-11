#import "../fixos/template.typ": *

#errata[
  Elemento opcional da #citeonline(<NBR14724:2011>, supplement: [4.2.1.2]). *Caso não deseje uma errata, deixar todo este arquivo em branco*. Exemplo:

  #v(14pt)

  FERRIGNO, C. R. A. *Tratamento de neoplasias ósseas apendiculares com reimplantação de enxerto ósseo autólogo autoclavado associado ao plasma rico em plaquetas*: estudo crítico na cirurgia de preservação de membro em cães. 2011. 128 f. Tese (Livre-Docência) - Faculdade de Medicina Veterinária e Zootecnia, Universidade de São Paulo, São Paulo, 2011.

  #v(12pt)

  #align(center)[
    #set text(font: fonte-roman-10, size: tam-footnotesize)
    #set par(first-line-indent: 0pt, leading: leading-single-10)
    #table(
      columns: (1.4cm + 12pt, 1cm + 12pt, 3cm + 12pt, 3cm + 12pt),
      stroke: 0.48pt + black,
      inset: (x: 6pt, y: 2.5pt),
      align: left,
      [*Folha*], [*Linha*], [*Onde se lê*], [*Leia-se*],
      [1], [10], [auto-conclavo], [autoconclavo],
    )
  ]
]
