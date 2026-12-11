// ============================================================================
// fixos/elementos-pretextuais.typ
// Elementos pré-textuais do abnTeX2:
// errata, dedicatoria, agradecimentos, epigrafe, resumo, abstract, siglas, simbolos
// ============================================================================
#import "config.typ": *

// Cabeçalho padrão de capítulo pré-textual (centralizado, LMSans17 24.79pt, sem negrito)
#let titulo-pretextual(titulo, espaco-apos: 39pt) = {
  [#metadata((bookmark: titulo))#label("abnt-bookmark")]
  v(0pt, weak: true)
  align(center)[
    #set par(first-line-indent: 0pt, leading: 0.5em)
    #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[#titulo]
  ]
  v(espaco-apos)
}

// Errata (abntex2: \begin{errata} ... \end{errata})
#let errata(titulo: "Errata", body) = {
  cleardoublepage()
  titulo-pretextual(titulo)
  body
  cleardoublepage()
}

// Dedicatória (abntex2: \begin{dedicatoria} ... \end{dedicatoria})
#let dedicatoria(titulo: none, body) = {
  cleardoublepage()
  if titulo != none {
    titulo-pretextual(titulo)
    body
  } else {
    [#metadata((bookmark: "Dedicatória"))#label("abnt-bookmark")]
    set par(first-line-indent: 0pt, justify: false)
    v(1.02fr)
    align(center)[#body]
    v(0.98fr)
  }
  cleardoublepage()
}

// Agradecimentos (abntex2: \begin{agradecimentos} ... \end{agradecimentos})
#let agradecimentos(titulo: "Agradecimentos", body) = {
  cleardoublepage()
  titulo-pretextual(titulo)
  body
  cleardoublepage()
}

// Epígrafe (abntex2: \begin{epigrafe} ... \end{epigrafe})
#let epigrafe(titulo: none, body) = {
  cleardoublepage()
  if titulo != none {
    titulo-pretextual(titulo)
    body
  } else {
    [#metadata((bookmark: "Epígrafe"))#label("abnt-bookmark")]
    set par(first-line-indent: 0pt, justify: false)
    v(1fr)
    align(right)[#body]
    v(15pt)
  }
  cleardoublepage()
}

// Resumo / Abstract (abntex2: \begin{resumo}[Título] ... \end{resumo})
#let resumo(
  titulo: "Resumo",
  palavras-chave-rotulo: "Palavras-chave",
  palavras-chave: none,
  idioma: "pt",
  body,
) = {
  cleardoublepage()
  // No abnTeX2 (\begin{abstract}), o espaço após o título é menor (~15.5pt) e absparindent=0pt
  titulo-pretextual(titulo, espaco-apos: 15.5pt)
  {
    set text(lang: idioma)
    set par(
      first-line-indent: 0pt,
      justify: true,
      leading: leading-onehalf-12,
      spacing: parskip-abnt,
    )
    body
    if palavras-chave != none and palavras-chave != "" {
      v(24pt)
      par(first-line-indent: 0pt, justify: true)[
        #strong[#palavras-chave-rotulo]: #if type(palavras-chave) == array {
          palavras-chave.join(". ") + "."
        } else {
          palavras-chave
        }
      ]
    }
  }
  cleardoublepage()
}

#let abstract(
  titulo: "Abstract",
  palavras-chave-rotulo: "Key-words",
  palavras-chave: none,
  body,
) = resumo(
  titulo: titulo,
  palavras-chave-rotulo: palavras-chave-rotulo,
  palavras-chave: palavras-chave,
  idioma: "en",
  body,
)

// Lista de abreviaturas e siglas (abntex2: \begin{siglas} -> ambiente symbols)
// Medições do PDF LaTeX: x_sigla = margem + 23.4pt, x_desc = margem + 93.6pt, passo vertical = 27.5pt
#let lista-definicoes(titulo, itens) = {
  cleardoublepage()
  titulo-pretextual(titulo)
  set par(first-line-indent: 0pt, justify: false, leading: leading-onehalf-12)
  pad(left: texpt(23.5))[
    #grid(
      columns: (texpt(70.4), 1fr),
      column-gutter: 0pt,
      row-gutter: 19.4pt,
      align: (left + top, left + top),
      ..itens.map(item => (item.at(0), item.at(1))).flatten()
    )
  ]
  cleardoublepage()
}

#let siglas(titulo: "Lista de abreviaturas e siglas", itens) = {
  lista-definicoes(titulo, itens)
}

#let simbolos(titulo: "Lista de símbolos", itens) = {
  lista-definicoes(titulo, itens)
}
