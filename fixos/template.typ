// ============================================================================
// fixos/template.typ
// Núcleo do modelo Typst
// ============================================================================
#import "config.typ": *
#import "capa.typ": capa
#import "folhaderosto.typ": folha-de-rosto
#import "fichacatalografica.typ": ficha-catalografica
#import "folhadeaprovacao.typ": assinatura, folha-de-aprovacao
#import "elementos-pretextuais.typ": (
  abstract, agradecimentos, dedicatoria, epigrafe, errata, resumo, siglas,
  simbolos, titulo-pretextual,
)
#import "listas.typ": lista-ilustracoes, lista-tabelas, sumario
#import "bibliografia.typ": (
  citeonline, cites, estado-bib, formatar-citacao, parse-bibtex, referencias,
)

// ============================================================================
// Helpers tipográficos (LaTeX logo, nicefrac, citacao, noindent, booktabs)
// ============================================================================

// Logotipo \LaTeX fiel ao Computer/Latin Modern
#let latex-logo = box[L#h(-0.32em)#box(move(dy: -0.22em, text(font: fonte-roman-8, size: tam-scriptsize)[A]))#h(-0.15em)T#h(-0.14em)#box(move(dy: 0.22em)[E])#h(-0.12em)X]

// Fração diagonal \nicefrac{a}{b} (pacote units) — cada move envolvido em box para permanecer inline
#let nicefrac(num, den) = box[#box(move(dy: -0.28em, text(
    font: fonte-roman-8,
    size: tam-scriptsize,
  )[#num]))#h(-0.08em)#emph[/]#h(-0.08em)#box(move(dy: 0.14em, text(
    font: fonte-roman-8,
    size: tam-scriptsize,
  )[#den]))]

// Citação direta com mais de 3 linhas (abntex2: \begin{citacao} ... \end{citacao})
// Medição exata de TCC_FGA.pdf p.45: x = margem + 142.6pt (~4cm + \leftmargin do \list),
// fonte 10pt LMRoman10, espaço simples (11.96pt), justificado, sem recuo de 1ª linha.
#let citacao(idioma: none, body) = {
  v(10pt)
  pad(left: texpt(143.1))[
    #set text(
      font: fonte-roman-10,
      size: tam-footnotesize,
      style: if idioma != none { "italic" } else { "normal" },
      lang: if idioma != none { idioma } else { "pt" },
    )
    #set par(
      first-line-indent: 0pt,
      justify: true,
      leading: leading-single-10,
      spacing: 4pt,
    )
    #body
  ]
  v(10pt)
}

// Parágrafo sem recuo (equivalente ao \noindent do LaTeX)
#let noindent(body) = par(first-line-indent: 0pt)[#body]

// Link externo no estilo \url{...} do abnTeX2 (<url> em azul, sem sublinhado)
#let url-link(endereco) = link(endereco, text(fill: cor-link)[<#endereco>])

// Tabela estilo booktabs (fixos/elementosdotexto.tex: \toprule, \midrule, \bottomrule)
#let tabela-booktabs(
  columns: auto,
  align: center,
  header: (),
  ..rows,
) = {
  set text(font: fonte-roman-12, size: tam-normalsize)
  set par(first-line-indent: 0pt, leading: leading-single-12)
  table(
    columns: columns,
    align: align,
    stroke: none,
    inset: (x: 6pt, y: 3.5pt),
    table.hline(stroke: 0.96pt + black),
    table.header(..header),
    table.hline(stroke: 0.60pt + black),
    ..rows,
    table.hline(stroke: 0.96pt + black),
  )
}

// ============================================================================
// Transições de seção estrutural (\pretextual, \textual, \postextual)
// ============================================================================
#let pretextual() = {
  estado-fase.update("pretextual")
  estado-modo-capitulo.update("normal")
}

#let textual() = {
  estado-fase.update("textual")
  estado-modo-capitulo.update("normal")
}

#let postextual() = {
  estado-fase.update("postextual")
  estado-modo-capitulo.update("normal")
}

// ============================================================================
// Divisão em Partes (\part, \partapendices, \partanexos)
// ============================================================================
#let parte(titulo) = {
  cleardoublepage()
  contador-parte.step()
  marcador-pagina("part-page")
  context {
    let pnum = numbering("I", contador-parte.get().first())
    registrar-toc("part", num: pnum, title: titulo)
    [#metadata((
        bookmark: "Parte "
          + pnum
          + " "
          + if type(titulo) == str { titulo } else { "" },
      ))#label("abnt-bookmark")]
    set par(first-line-indent: 0pt, justify: false)
    v(225pt)
    align(center)[
      #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[Parte #pnum]
    ]
    v(30pt)
    align(center)[
      #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[#titulo]
    ]
    v(1fr)
  }
  cleardoublepage()
}

#let partapendices(titulo: "Apêndices") = {
  cleardoublepage()
  marcador-pagina("part-page")
  registrar-toc("part-apendices", title: [#titulo])
  [#metadata((bookmark: titulo))#label("abnt-bookmark")]
  set par(first-line-indent: 0pt, justify: false)
  v(248pt)
  align(center)[
    #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[#titulo]
  ]
  v(1fr)
  cleardoublepage()
}

#let partanexos(titulo: "Anexos") = {
  cleardoublepage()
  marcador-pagina("part-page")
  registrar-toc("part-anexos", title: [#titulo])
  [#metadata((bookmark: titulo))#label("abnt-bookmark")]
  set par(first-line-indent: 0pt, justify: false)
  v(248pt)
  align(center)[
    #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[#titulo]
  ]
  v(1fr)
  cleardoublepage()
}

// Ambientes de Apêndices e Anexos (\begin{apendicesenv} / \begin{anexosenv})
#let apendices-env(body) = {
  estado-modo-capitulo.update("apendice")
  contador-apendice.update(0)
  body
  estado-modo-capitulo.update("normal")
}

#let anexos-env(body) = {
  estado-modo-capitulo.update("anexo")
  contador-anexo.update(0)
  body
  estado-modo-capitulo.update("normal")
}

// Capítulo não numerado que aparece no Sumário (ex: \chapter*[Introdução]{Introdução})
#let capitulo-nao-numerado(titulo, no-sumario: true) = {
  heading(level: 1, numbering: none, outlined: no-sumario)[#titulo]
}

// ============================================================================
// Cabeçalho dinâmico (abntheadings / abntchapfirst / empty)
// ============================================================================
#let _cabecalho-abnt() = context {
  let fase = estado-fase.get()
  if fase == "pretextual" {
    return none
  }

  let phys-page = here().page()
  let markers-here = query(<abnt-page-marker>).filter(m => (
    m.location().page() == phys-page
  ))
  for m in markers-here {
    if m.value.tipo == "empty" or m.value.tipo == "part-page" {
      return none
    }
  }

  let is-chap-first = markers-here.any(m => m.value.tipo == "chap-first")
  if not is-chap-first and estado-em-branco.get() {
    return none
  }

  let pnum = counter(page).get().first()
  let is-even = calc.even(pnum)

  set text(font: fonte-roman-10, size: tam-footnotesize, fill: black)
  set par(first-line-indent: 0pt, leading: 0.4em)

  if is-chap-first {
    // abntchapfirst: apenas o número da página na borda externa, sem linha
    if is-even {
      align(left)[#pnum]
    } else {
      align(right)[#pnum]
    }
  } else {
    // abntheadings: número + título em itálico + linha de 0.45pt
    let all-marks = query(<abnt-head-mark>)
    let left-marks = all-marks.filter(m => (
      m.value.kind == "leftmark" and m.location().page() <= phys-page
    ))
    let right-marks-here = all-marks.filter(m => (
      m.value.kind == "rightmark" and m.location().page() == phys-page
    ))
    let right-marks-before = all-marks.filter(m => (
      m.value.kind == "rightmark" and m.location().page() < phys-page
    ))

    let lmark = if left-marks.len() > 0 { left-marks.last().value.text } else {
      []
    }
    let rmark = if right-marks-here.len() > 0 {
      right-marks-here.first().value.text
    } else if right-marks-before.len() > 0 {
      right-marks-before.last().value.text
    } else {
      lmark
    }

    let linha-texto = if is-even {
      [#pnum#h(1fr)#emph[#lmark]]
    } else {
      [#emph[#rmark]#h(1fr)#pnum]
    }

    stack(
      dir: ttb,
      spacing: 2.5pt,
      linha-texto,
      line(length: 100%, stroke: 0.48pt + black),
    )
  }
}

// ============================================================================
// Regra principal do template (#show: tcc-fga.with(...))
// ============================================================================
#let tcc-fga(
  titulo: "",
  autor: "",
  preambulo: "",
  bib-content: none,
  bib-path: none,
  body,
) = {
  // Metadados PDF (fixos/setup.tex \hypersetup)
  set document(
    title: titulo,
    author: autor,
    keywords: ("abnt", "typst", "abntex2", "trabalho acadêmico"),
  )

  // Configuração da página A4, frente-e-verso (twoside), margens 3cm/2cm
  // numbering: "1" gera os PDF /PageLabels (ex: página 27 na folha 29 de 61, igual ao LaTeX),
  // enquanto footer: none impede que o número seja impresso no rodapé.
  set page(
    paper: "a4",
    margin: (
      inside: margem-interna,
      outside: margem-externa,
      top: margem-superior,
      bottom: margem-inferior,
    ),
    numbering: "1",
    header-ascent: texpt(23.5),
    header: _cabecalho-abnt(),
    footer: none,
  )

  // Tipografia base: Latin Modern Roman 12pt, português do Brasil, hifenização ativa
  set text(
    font: fonte-roman-12,
    size: tam-normalsize,
    lang: "pt",
    region: "BR",
    hyphenate: true,
    fill: black,
  )

  // Parágrafos: justificados, recuo de 1.3cm em TODOS os parágrafos (indentfirst),
  // espaçamento 1.5 (OnehalfSpacing) e parskip 0.2cm (fixos/setup.tex)
  set par(
    justify: true,
    first-line-indent: (amount: recuo-paragrafo, all: true),
    leading: leading-onehalf-12,
    spacing: leading-onehalf-12 + parskip-abnt,
  )

  // Fonte matemática Latin Modern Math
  show math.equation: set text(font: fonte-math, size: tam-normalsize)

  // Equações numeradas por capítulo: (3.1), (3.2)
  set math.equation(
    numbering: n => context {
      let ch = counter(heading).get().first()
      [(#ch.#n)]
    },
    supplement: [Equação],
  )
  show math.equation.where(block: true): it => {
    v(12pt, weak: true)
    it
    v(12pt, weak: true)
  }

  // Fonte monoespaçada (\texttt): LMMono12 regular e LMMonoLt10 negrito
  show raw: set text(font: fonte-mono-12, size: tam-normalsize)
  show strong: it => {
    show raw: set text(
      font: fonte-mono-bold,
      weight: "bold",
      size: tam-normalsize,
    )
    it
  }

  // Links sem sublinhado, cor azul FGA (#2905c3) para links externos
  show link: it => {
    if type(it.dest) == str {
      text(fill: cor-link)[#it]
    } else {
      it
    }
  }

  // Notas de rodapé (abntex2.cls: linha 40%, marcador 7pt, texto 10pt LMRoman10 com 1.2em de recuo)
  set footnote.entry(
    separator: line(length: 40%, stroke: 0.48pt + black),
    clearance: 10pt,
    gap: 4pt,
    indent: 0pt,
  )
  // Estiliza o marcador da nota de rodapé no texto em azul (#2905c3) e LMRoman8
  show footnote: set text(fill: cor-link, font: fonte-roman-8)

  show footnote.entry: it => {
    let loc = it.note.location()
    let num = counter(footnote).at(loc).first()
    set text(font: fonte-roman-10, size: tam-footnotesize, fill: black)
    set par(first-line-indent: 0pt, justify: true, leading: leading-single-10)
    grid(
      columns: (texpt(14.0), 1fr),
      column-gutter: 0pt,
      align: (left + top, left + top),
      move(dy: -2.2pt, text(font: fonte-roman-7, size: tam-tiny)[#num]),
      it.note.body,
    )
  }

  // Listas (itemize, enumerate, description) fiéis ao LaTeX/memoir
  set list(
    marker: [•],
    indent: texpt(14.2),
    body-indent: texpt(8.5),
    spacing: 15pt,
  )
  set enum(
    indent: texpt(14.2),
    body-indent: texpt(8.5),
    spacing: 15pt,
  )
  set terms(
    separator: [ ],
    hanging-indent: texpt(29.2),
    spacing: 16pt,
  )

  // Figuras e Tabelas: numeração contínua, legenda de tabela ACIMA e de figura ABAIXO,
  // separador " – " (abntex2 \ABNTEXcaptiondelim), fonte 12pt LMRoman12
  set figure(gap: 11pt)
  show figure: it => {
    v(14pt, weak: true)
    it
    v(14pt, weak: true)
  }
  show figure.where(kind: image): set figure(supplement: [Figura])
  show figure.where(kind: table): set figure(supplement: [Tabela])
  show figure.where(kind: table): set figure.caption(position: top)
  set figure.caption(separator: [ – ])

  show figure.caption: it => {
    set text(font: fonte-roman-12, size: tam-normalsize)
    set par(first-line-indent: 0pt, leading: leading-single-12, justify: false)
    context {
      let prefix = [#it.supplement #it.counter.display(
          it.numbering,
        )#it.separator]
      let full = [#prefix#it.body]
      let w = measure(full).width
      let avail = page.width - margem-interna - margem-externa
      if w <= avail {
        align(center)[#full]
      } else {
        // \hangcaption do memoir para legendas com mais de uma linha
        let pw = measure(prefix).width
        grid(
          columns: (pw, 1fr),
          column-gutter: 0pt,
          align: (left + top, left + top),
          prefix, par(justify: true, first-line-indent: 0pt)[#it.body],
        )
      }
    }
  }

  // Referências cruzadas (\ref): número em azul (#2905c3)
  // Se o usuário escrever `Eq. @eqn01[]` (supplement vazio), imprime apenas `3.1` em azul!
  // Se escrever `@fig01` sem [], imprime `Figura ` + `1` em azul!
  show ref: it => {
    let el = it.element
    if el == none {
      return it
    }
    let loc = el.location()
    let num-str = if el.func() == math.equation {
      let ch = counter(heading).at(loc).first()
      let eq-n = counter(math.equation).at(loc).first()
      [#ch.#eq-n]
    } else if el.func() == figure {
      let n = counter(figure.where(kind: el.kind)).at(loc).first()
      [#n]
    } else if el.func() == heading {
      let nums = counter(heading).at(loc)
      numbering(el.numbering, ..nums)
    } else {
      return it
    }

    let supp = it.supplement
    if supp == [] or supp == none {
      link(loc, text(fill: cor-link)[#num-str])
    } else if supp == auto {
      let auto-supp = if el.func() == figure { el.supplement } else if (
        el.func() == math.equation
      ) { [Equação] } else { [Seção] }
      [#auto-supp #link(loc, text(fill: cor-link)[#num-str])]
    } else {
      [#supp #link(loc, text(fill: cor-link)[#num-str])]
    }
  }

  // Citações bibliográficas: intercepta @chave e #cite(<chave>, form: ...)
  show cite: it => {
    formatar-citacao(str(it.key), form: it.form, supplement: it.supplement)
  }

  // Oculta a bibliografia nativa do Typst (usada apenas para resolução de @chave)
  show bibliography: none

  // Carrega o banco BibTeX no estado global se fornecido
  if bib-content != none {
    estado-bib.update(parse-bibtex(bib-content))
  }

  // ==========================================================================
  // Estilização dos títulos de capítulos e seções (abntex2.cls \chapterstyle{abnt})
  // ==========================================================================
  set heading(numbering: "1.1.1.1.1")

  show heading: it => {
    if it.level == 1 {
      cleardoublepage()
      marcador-pagina("chap-first")

      context {
        let modo = estado-modo-capitulo.get()

        if modo == "apendice" {
          contador-apendice.step()
          counter(math.equation).update(0)
          context {
            let letra = numbering("A", contador-apendice.get().first())
            registrar-leftmark([Apêndice #letra.#h(8pt)#it.body])
            registrar-rightmark([Apêndice #letra.#h(8pt)#it.body])
            registrar-toc("apendice", num: "APÊNDICE " + letra, title: it.body)
            block(
              breakable: false,
              sticky: true,
              above: 0pt,
              below: 54pt,
              width: 100%,
            )[
              #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
              #align(center)[
                #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[
                  APÊNDICE #h(6pt)#letra #h(10pt)– #it.body
                ]
              ]
            ]
          }
        } else if modo == "anexo" {
          contador-anexo.step()
          counter(math.equation).update(0)
          context {
            let letra = numbering("A", contador-anexo.get().first())
            registrar-leftmark([Anexo #letra.#h(8pt)#it.body])
            registrar-rightmark([Anexo #letra.#h(8pt)#it.body])
            registrar-toc("anexo", num: "ANEXO " + letra, title: it.body)
            block(
              breakable: false,
              sticky: true,
              above: 0pt,
              below: 54pt,
              width: 100%,
            )[
              #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
              #align(center)[
                #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[
                  ANEXO #h(6pt)#letra #h(10pt)– #it.body
                ]
              ]
            ]
          }
        } else if it.numbering == none {
          // Capítulo não numerado (ex: Introdução): centralizado
          registrar-leftmark(it.body)
          registrar-rightmark(it.body)
          if it.outlined {
            registrar-toc("chapter-unnum", title: it.body)
          }
          block(
            breakable: false,
            sticky: true,
            above: 0pt,
            below: 54pt,
            width: 100%,
          )[
            #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
            #align(center)[
              #text(
                font: fonte-sans-17,
                size: tam-Huge,
                weight: "regular",
              )[#it.body]
            ]
          ]
        } else {
          // Capítulo numerado padrão (ex: 1 Aspectos Gerais): alinhado à esquerda
          let ch-num = counter(heading).get().first()
          counter(math.equation).update(0)
          registrar-leftmark([Capítulo #ch-num.#h(8pt)#it.body])
          registrar-rightmark([Capítulo #ch-num.#h(8pt)#it.body])
          registrar-toc("chapter", num: str(ch-num), title: it.body)
          block(
            breakable: false,
            sticky: true,
            above: 0pt,
            below: 54pt,
            width: 100%,
          )[
            #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
            #set text(font: fonte-sans-17, size: tam-Huge, weight: "regular")
            #grid(
              columns: (auto, 1fr),
              column-gutter: 14pt,
              align: (left + top, left + top),
              [#ch-num], [#it.body],
            )
          ]
        }
      }
    } else if it.level == 2 {
      // \section: LMSans17 17.22pt (\Large), regular
      context {
        let nums = counter(heading).get()
        let num-str = numbering("1.1", ..nums)
        registrar-rightmark([#num-str.#h(8pt)#it.body])
        if it.outlined {
          registrar-toc("section", num: num-str, title: it.body)
        }
        v(28pt, weak: true)
        block(
          breakable: false,
          sticky: true,
          above: 0pt,
          below: 21pt,
          width: 100%,
        )[
          #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
          #set text(font: fonte-sans-17, size: tam-Large, weight: "regular")
          #grid(
            columns: (auto, 1fr),
            column-gutter: 16pt,
            align: (left + top, left + top),
            [#num-str], [#it.body],
          )
        ]
      }
    } else if it.level == 3 {
      // \subsection: LMSans12 14.35pt (\large), regular
      context {
        let nums = counter(heading).get()
        let num-str = numbering("1.1.1", ..nums)
        if it.outlined {
          registrar-toc("subsection", num: num-str, title: it.body)
        }
        v(26pt, weak: true)
        block(
          breakable: false,
          sticky: true,
          above: 0pt,
          below: 14pt,
          width: 100%,
        )[
          #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
          #set text(font: fonte-sans-12, size: tam-large, weight: "regular")
          #grid(
            columns: (auto, 1fr),
            column-gutter: 14pt,
            align: (left + top, left + top),
            [#num-str], [#it.body],
          )
        ]
      }
    } else if it.level == 4 {
      // \subsubsection: LMSans12 11.96pt (\normalsize), regular
      context {
        let nums = counter(heading).get()
        let num-str = numbering("1.1.1.1", ..nums)
        if it.outlined {
          registrar-toc("subsubsection", num: num-str, title: it.body)
        }
        v(16pt, weak: true)
        block(
          breakable: false,
          sticky: true,
          above: 0pt,
          below: 8pt,
          width: 100%,
        )[
          #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
          #set text(
            font: fonte-sans-12,
            size: tam-normalsize,
            weight: "regular",
          )
          #grid(
            columns: (auto, 1fr),
            column-gutter: 12pt,
            align: (left + top, left + top),
            [#num-str], [#it.body],
          )
        ]
      }
    } else {
      // \subsubsubsection: LMSans12 11.96pt (\normalsize), regular
      context {
        let nums = counter(heading).get()
        let num-str = numbering("1.1.1.1.1", ..nums)
        if it.outlined {
          registrar-toc("subsubsubsection", num: num-str, title: it.body)
        }
        v(14pt, weak: true)
        block(
          breakable: false,
          sticky: true,
          above: 0pt,
          below: 6pt,
          width: 100%,
        )[
          #set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
          #set text(
            font: fonte-sans-12,
            size: tam-normalsize,
            weight: "regular",
          )
          #grid(
            columns: (auto, 1fr),
            column-gutter: 12pt,
            align: (left + top, left + top),
            [#num-str], [#it.body],
          )
        ]
      }
    }
  }

  // Corpo do documento
  body

  // Marcador da última página (equivalente ao \pageref{LastPage})
  [#metadata("last-page")#label("abnt-last-page")]

  // Bibliografia nativa oculta para resolução de @chaves pelo compilador Typst
  if bib-content != none {
    bibliography(bytes(bib-content))
  } else if bib-path != none {
    bibliography(bib-path)
  }
}
