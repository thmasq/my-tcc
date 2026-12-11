// ============================================================================
// fixos/listas.typ
// Listas automáticas (Lista de ilustrações, Lista de tabelas) e Sumário (NBR 6027)
// ============================================================================
#import "config.typ": *
#import "elementos-pretextuais.typ": titulo-pretextual

// Linha pontilhada no padrão LaTeX (\cftdotsep = 4.5 mu -> passo ~9.65pt)
#let pontilhado(
  fonte: fonte-roman-12,
  peso: "regular",
  tamanho: tam-normalsize,
) = {
  box(
    width: 1fr,
    repeat(
      justify: false,
      box(width: texpt(9.7), align(center)[
        #text(font: fonte, weight: peso, size: tamanho, fill: black)[.]
      ]),
    ),
  )
}

// ============================================================================
// Lista de Ilustrações e Lista de Tabelas
// ============================================================================
#let _lista-figuras-tipo(titulo: "", kind: image, prefixo: "Figura") = {
  cleardoublepage()
  titulo-pretextual(titulo, espaco-apos: 42.8pt)

  context {
    let figs = query(figure.where(kind: kind))
    set par(
      first-line-indent: 0pt,
      justify: false,
      leading: leading-onehalf-12,
      spacing: 6pt,
    )
    set text(font: fonte-roman-12, size: tam-normalsize)

    for fig in figs {
      if fig.caption == none { continue }
      let loc = fig.location()
      let num = counter(figure.where(kind: kind)).at(loc).first()
      let pag = counter(page).at(loc).first()

      block(breakable: false, spacing: 6pt)[
        #link(loc)[
          #text(fill: cor-link)[#prefixo #num – #fig.caption.body]
        ]
        #h(4pt)
        #pontilhado()
        #h(6pt)
        #link(loc)[#text(fill: black)[#pag]]
      ]
    }
  }

  cleardoublepage()
}

#let lista-ilustracoes(titulo: "Lista de ilustrações") = {
  _lista-figuras-tipo(titulo: titulo, kind: image, prefixo: "Figura")
}

#let lista-tabelas(titulo: "Lista de tabelas") = {
  _lista-figuras-tipo(titulo: titulo, kind: table, prefixo: "Tabela")
}

// ============================================================================
// Sumário (abnTeX2 NBR 6027:2012)
// ============================================================================
#let _toc-row(
  loc: none,
  num: none,
  title: [],
  page-num: "",
  indent: 0pt,
  font: fonte-sans-10,
  weight: "bold",
  size: tam-normalsize,
  dot-font: fonte-roman-12,
  dot-weight: "regular",
  show-dots: true,
  space-above: 5.5pt,
  space-below: 0pt,
) = {
  v(space-above, weak: true)
  block(breakable: false, above: 0pt, below: space-below, width: 100%)[
    #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
    #set text(font: font, weight: weight, size: size)
    #if num != none and num != "" {
      // Número na coluna fixa esquerda (toc-num-width) + título com recuo alinhado
      grid(
        columns: (toc-num-width, 1fr),
        column-gutter: 0pt,
        align: (left + top, left + top),
        link(loc, text(fill: cor-link)[#num]),
        [
          #link(loc, text(fill: cor-link)[#title])#if show-dots {
            [#h(4pt)#pontilhado(
                fonte: dot-font,
                peso: dot-weight,
                tamanho: size,
              )#h(4pt)]
          } else { h(1fr) }#link(loc, text(fill: black)[#page-num])
        ],
      )
    } else {
      // Entrada sem número (Introdução, Referências, APÊNDICES, APÊNDICE A, ANEXOS, ANEXO A)
      pad(left: indent)[
        #link(loc, text(fill: cor-link)[#title])#if show-dots {
          [#h(4pt)#pontilhado(
              fonte: dot-font,
              peso: dot-weight,
              tamanho: size,
            )#h(4pt)]
        } else { h(1fr) }#link(loc, text(fill: black)[#page-num])
      ]
    }
  ]
}

#let sumario(titulo: "Sumário") = {
  cleardoublepage()
  titulo-pretextual(titulo, espaco-apos: 60.5pt)

  context {
    let entries = query(<abnt-toc-entry>)

    for (idx, item) in entries.enumerate() {
      let info = item.value
      let loc = item.location()
      let pag = str(counter(page).at(loc).first())
      let kind = info.kind

      if kind == "part" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: upper(info.title),
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-large,
          show-dots: false,
          space-above: if idx == 0 { 0pt } else { 37pt },
          space-below: 16pt,
        )
      } else if kind == "part-apendices" or kind == "part-anexos" {
        _toc-row(
          loc: loc,
          indent: toc-num-width,
          title: upper(info.title),
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-large,
          show-dots: false,
          space-above: if idx == 0 { 0pt } else { 36pt },
          space-below: 16pt,
        )
      } else if kind == "chapter" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: upper(info.title),
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-normalsize,
          dot-font: fonte-sans-10,
          dot-weight: "bold",
          show-dots: true,
          space-above: 20.5pt,
        )
      } else if kind == "chapter-unnum" {
        let extra = if info.at("postextual", default: false) { 29pt } else {
          20.5pt
        }
        let titulo-fmt = if info.at("uppercase", default: false) {
          upper(info.title)
        } else { info.title }
        _toc-row(
          loc: loc,
          indent: toc-num-width,
          title: titulo-fmt,
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-normalsize,
          dot-font: fonte-sans-10,
          dot-weight: "bold",
          show-dots: true,
          space-above: if idx == 0 { 0pt } else { extra },
        )
      } else if kind == "apendice" or kind == "anexo" {
        _toc-row(
          loc: loc,
          indent: toc-num-width,
          title: upper([#info.num – #info.title]),
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-normalsize,
          dot-font: fonte-sans-10,
          dot-weight: "bold",
          show-dots: true,
          space-above: 21pt,
        )
      } else if kind == "section" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: info.title,
          page-num: pag,
          font: fonte-sans-10,
          weight: "bold",
          size: tam-normalsize,
          dot-font: fonte-roman-12,
          dot-weight: "regular",
          show-dots: true,
          space-above: 10.7pt,
        )
      } else if kind == "subsection" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: info.title,
          page-num: pag,
          font: fonte-sans-12,
          weight: "regular",
          size: tam-normalsize,
          dot-font: fonte-roman-12,
          dot-weight: "regular",
          show-dots: true,
          space-above: 10.7pt,
        )
      } else if kind == "subsubsection" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: info.title,
          page-num: pag,
          font: fonte-sans-12,
          weight: "regular",
          size: tam-small,
          dot-font: fonte-roman-12,
          dot-weight: "regular",
          show-dots: true,
          space-above: 8pt,
        )
      } else if kind == "subsubsubsection" {
        _toc-row(
          loc: loc,
          num: info.num,
          title: info.title,
          page-num: pag,
          font: fonte-sans-12,
          weight: "regular",
          size: tam-footnotesize,
          dot-font: fonte-roman-12,
          dot-weight: "regular",
          show-dots: true,
          space-above: 7pt,
        )
      }
    }
  }

  cleardoublepage()
}
