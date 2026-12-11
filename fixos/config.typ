// ============================================================================
// fixos/config.typ
// Constantes tipográficas, fontes, medidas e estados do modelo FGA/UnB (abnTeX2)
// ============================================================================

// Conversão de pontos TeX (1/72.27 in) para pontos PostScript/Typst (1/72 in)
#let texpt(n) = n * 72pt / 72.27

// Cor dos links, citações e referências (fixos/setup.tex: RGB 41,5,195)
#let cor-link = rgb(41, 5, 195)

// Pilhas de fontes óticas Latin Modern idênticas ao \usepackage{lmodern} do LaTeX
// (com fallback gracioso caso o ambiente não possua otf-latin-modern)
#let fonte-roman-12 = (
  "Latin Modern Roman 12",
  "LMRoman10",
  "New Computer Modern",
)
#let fonte-roman-10 = (
  "LMRoman10",
  "Latin Modern Roman 12",
  "New Computer Modern",
)
#let fonte-roman-8 = (
  "Latin Modern Roman 8",
  "LMRoman10",
  "New Computer Modern",
)
#let fonte-roman-7 = (
  "Latin Modern Roman 7",
  "LMRoman10",
  "New Computer Modern",
)
#let fonte-sans-17 = ("Latin Modern Sans 17", "LMSans10", "Liberation Sans")
#let fonte-sans-12 = ("Latin Modern Sans 12", "LMSans10", "Liberation Sans")
#let fonte-sans-10 = ("LMSans10", "Latin Modern Sans 12", "Liberation Sans")
#let fonte-mono-12 = ("Latin Modern Mono 12", "LMMono10", "Liberation Mono")
#let fonte-mono-bold = ("LMMonoLt10", "LMMono10", "Liberation Mono")
#let fonte-math = ("Latin Modern Math", "New Computer Modern Math")

// Tamanhos padrão do memoir/abnTeX2 com opção 12pt
#let tam-normalsize = texpt(12)     // 11.955pt
#let tam-small = texpt(10.95)       // 10.909pt
#let tam-footnotesize = texpt(10)   //  9.963pt (\ABNTEXfontereduzida)
#let tam-scriptsize = texpt(8)      //  7.970pt
#let tam-tiny = texpt(7)            //  6.974pt (footnotemark)
#let tam-large = texpt(14.4)        // 14.346pt
#let tam-Large = texpt(17.28)       // 17.215pt
#let tam-LARGE = texpt(20.74)       // 20.663pt
#let tam-Huge = texpt(24.88)        // 24.787pt

// Margens ABNT (abntex2.cls: 3cm spine/top, 2cm edge/bottom; memoir textheight=708pt)
#let margem-interna = 3cm
#let margem-externa = 2cm
#let margem-superior = 3cm
#let margem-inferior = texpt(51.69)

// Espaçamentos de texto (fixos/setup.tex + abntex2 \OnehalfSpacing / \SingleSpacing)
// Em Typst, leading é o espaço entre linhas; calibrado para baseline-to-baseline idêntico:
// - OnehalfSpacing 12pt: baseline skip = 17.93pt (memoir 1.241 * 14.5pt)
// - SingleSpacing 12pt:  baseline skip = 14.45pt (14.5pt TeX)
// - SingleSpacing 10pt:  baseline skip = 11.96pt (12pt TeX)
#let recuo-paragrafo = 1.3cm
#let parskip-abnt = 0.2cm
#let leading-onehalf-12 = texpt(9.78)   // baseline-to-baseline = 17.93pt (memoir OnehalfSpacing 12pt)
#let leading-single-12 = texpt(6.32)    // baseline-to-baseline = 14.45pt (memoir SingleSpacing 12pt)
#let leading-single-10 = texpt(5.15)    // baseline-to-baseline = 11.96pt (memoir SingleSpacing 10pt)

// Largura de reserva dos números no Sumário (abntex2 NBR 6027:2012 -> ~59.6pt)
#let toc-num-width = texpt(59.8)

// Estados internos do documento
// fase: "pretextual" | "textual" | "postextual"
#let estado-fase = state("abnt-fase", "pretextual")

// modo-capitulo: "normal" | "apendice" | "anexo"
#let estado-modo-capitulo = state("abnt-modo-capitulo", "normal")

// Contadores separados para partes, capítulos, apêndices e anexos
#let contador-parte = counter("abnt-parte")
#let contador-capitulo = counter("abnt-capitulo")
#let contador-apendice = counter("abnt-apendice")
#let contador-anexo = counter("abnt-anexo")

// Metadados internos marcados em páginas de início de capítulo ou página de parte
// Cada marcador: (tipo: "chap-first" | "part-page" | "empty", ...)
#let marcador-pagina(tipo) = [#metadata((tipo: tipo))#label("abnt-page-marker")]

// Metadados de entradas para o Sumário
// Cada entrada: (kind: "part" | "part-apendices" | "part-anexos" | "chapter" | "chapter-unnum" | "apendice" | "anexo" | "section" | "subsection" | "subsubsection" | "subsubsubsection", num: str, title: content, title-str: str)
#let registrar-toc(kind, num: "", title: [], title-str: "") = {
  [#metadata((
      kind: kind,
      num: num,
      title: title,
      title-str: title-str,
    ))#label("abnt-toc-entry")]
}

// Metadados para cabeçalhos correntes (leftmark = capítulo, rightmark = seção)
#let registrar-leftmark(texto) = [#metadata((
    kind: "leftmark",
    text: texto,
  ))#label("abnt-head-mark")]
#let registrar-rightmark(texto) = [#metadata((
    kind: "rightmark",
    text: texto,
  ))#label("abnt-head-mark")]

// Estado que sinaliza páginas em branco inseridas por \cleardoublepage
#let estado-em-branco = state("abnt-em-branco", false)

// Helper: quebra para página ímpar suprimindo cabeçalho em páginas verso em branco
// (equivalente ao \cleardoublepage com \aliaspagestyle{cleared}{empty} do abnTeX2)
#let cleardoublepage() = {
  estado-em-branco.update(true)
  pagebreak(to: "odd", weak: true)
  estado-em-branco.update(false)
}
