// ============================================================================
// fixos/bibliografia.typ
// Parser BibTeX puro em Typst + formatador abntex2cite [alf] + backref clicável
// ============================================================================
#import "config.typ": *

// Estado global com o banco de dados BibTeX parseado
#let estado-bib = state("abnt-bib-db", (:))

// ============================================================================
// Decodificação de acentos e comandos LaTeX em strings BibTeX
// ============================================================================
#let _decodificar-latex(s) = {
  let out = s
  // Acentos comuns em BibTeX português/inglês/francês/espanhol
  let mapa = (
    ("{\\c c}", "ç"),
    ("{\\c C}", "Ç"),
    ("\\c{c}", "ç"),
    ("\\c{C}", "Ç"),
    ("\\c c", "ç"),
    ("{\\'a}", "á"),
    ("{\\'e}", "é"),
    ("{\\'i}", "í"),
    ("{\\'o}", "ó"),
    ("{\\'u}", "ú"),
    ("{\\'A}", "Á"),
    ("{\\'E}", "É"),
    ("{\\'I}", "Í"),
    ("{\\'O}", "Ó"),
    ("{\\'U}", "Ú"),
    ("\\'{a}", "á"),
    ("\\'{e}", "é"),
    ("\\'{i}", "í"),
    ("\\'{o}", "ó"),
    ("\\'{u}", "ú"),
    ("\\'{A}", "Á"),
    ("\\'{E}", "É"),
    ("\\'{I}", "Í"),
    ("\\'{O}", "Ó"),
    ("\\'{U}", "Ú"),
    ("\\'a", "á"),
    ("\\'e", "é"),
    ("\\'i", "í"),
    ("\\'o", "ó"),
    ("\\'u", "ú"),
    ("\\'A", "Á"),
    ("\\'E", "É"),
    ("\\'I", "Í"),
    ("\\'O", "Ó"),
    ("\\'U", "Ú"),
    ("{\\~a}", "ã"),
    ("{\\~o}", "õ"),
    ("{\\~n}", "ñ"),
    ("{\\~A}", "Ã"),
    ("{\\~O}", "Õ"),
    ("{\\~N}", "Ñ"),
    ("\\~{a}", "ã"),
    ("\\~{o}", "õ"),
    ("\\~{n}", "ñ"),
    ("\\~a", "ã"),
    ("\\~o", "õ"),
    ("\\~n", "ñ"),
    ("\\~A", "Ã"),
    ("\\~O", "Õ"),
    ("\\~N", "Ñ"),
    ("{\\^a}", "â"),
    ("{\\^e}", "ê"),
    ("{\\^i}", "î"),
    ("{\\^o}", "ô"),
    ("{\\^u}", "û"),
    ("{\\^A}", "Â"),
    ("{\\^E}", "Ê"),
    ("{\\^O}", "Ô"),
    ("\\^{a}", "â"),
    ("\\^{e}", "ê"),
    ("\\^{o}", "ô"),
    ("\\^a", "â"),
    ("\\^e", "ê"),
    ("\\^i", "î"),
    ("\\^o", "ô"),
    ("\\^u", "û"),
    ("\\^A", "Â"),
    ("\\^E", "Ê"),
    ("\\^O", "Ô"),
    ("{\\`a}", "à"),
    ("{\\`e}", "è"),
    ("\\`{a}", "à"),
    ("\\`a", "à"),
    ("\\`A", "À"),
    ("{\\\"u}", "ü"),
    ("{\\\"o}", "ö"),
    ("{\\\"a}", "ä"),
    ("\\\"{u}", "ü"),
    ("\\\"u", "ü"),
    ("\\\"o", "ö"),
    ("\\\"a", "ä"),
    ("---", "—"),
    ("--", "–"),
  )
  for (pat, rep) in mapa {
    out = out.replace(pat, rep)
  }
  // Normaliza espaços/quebras de linha múltiplos
  out = out.replace(regex("\s+"), " ").trim()
  out
}

// Converte string para sentence-case preservando trechos entre {chaves}
#let _sentence-case(raw) = {
  let decoded = _decodificar-latex(raw)
  let chars = decoded.clusters()
  let res = ""
  let depth = 0
  let first = true
  let after-colon = false

  for ch in chars {
    if ch == "{" {
      depth += 1
      continue
    } else if ch == "}" {
      if depth > 0 { depth -= 1 }
      continue
    }

    if depth > 0 or first {
      res += ch
      if ch != " " { first = false }
    } else {
      res += lower(ch)
    }
  }
  res
}

// Remove chaves de proteção preservando capitalização original
#let _strip-braces(raw) = {
  _decodificar-latex(raw).replace("{", "").replace("}", "")
}

// ============================================================================
// Parser BibTeX
// ============================================================================
#let parse-bibtex(text) = {
  let entries = (:)
  let chars = text.clusters()
  let n = chars.len()
  let i = 0

  while i < n {
    // Procura '@'
    while i < n and chars.at(i) != "@" {
      i += 1
    }
    if i >= n { break }
    i += 1 // pula '@'

    // Lê tipo da entrada
    let etype = ""
    while (
      i < n
        and chars.at(i) != "{"
        and chars.at(i) != "("
        and chars.at(i) != " "
        and chars.at(i) != "\n"
        and chars.at(i) != "\t"
    ) {
      etype += chars.at(i)
      i += 1
    }
    etype = lower(etype.trim())

    // Pula até '{' ou '('
    while i < n and chars.at(i) != "{" and chars.at(i) != "(" {
      i += 1
    }
    if i >= n { break }
    let close-delim = if chars.at(i) == "{" { "}" } else { ")" }
    i += 1

    // Ignora @comment, @preamble, @string
    if etype in ("comment", "preamble", "string") {
      let depth = 1
      while i < n and depth > 0 {
        if chars.at(i) == "{" { depth += 1 } else if chars.at(i) == "}" {
          depth -= 1
        }
        i += 1
      }
      continue
    }

    // Lê chave da entrada até ','
    let key = ""
    while i < n and chars.at(i) != "," and chars.at(i) != close-delim {
      key += chars.at(i)
      i += 1
    }
    key = key.trim()
    if i < n and chars.at(i) == "," { i += 1 }

    let fields = (:)

    // Lê campos chave = valor
    while i < n {
      // Pula espaços e vírgulas
      while i < n and chars.at(i) in (" ", "\t", "\n", "\r", ",") {
        i += 1
      }
      if i >= n or chars.at(i) == close-delim {
        if i < n { i += 1 }
        break
      }

      // Nome do campo
      let fname = ""
      while i < n and chars.at(i) != "=" and chars.at(i) != close-delim {
        fname += chars.at(i)
        i += 1
      }
      fname = lower(fname.trim())
      if i >= n or chars.at(i) == close-delim {
        if i < n { i += 1 }
        break
      }
      i += 1 // pula '='

      // Pula espaços antes do valor
      while i < n and chars.at(i) in (" ", "\t", "\n", "\r") {
        i += 1
      }
      if i >= n { break }

      let fval = ""
      if chars.at(i) == "{" {
        i += 1
        let depth = 1
        while i < n and depth > 0 {
          let c = chars.at(i)
          if c == "{" {
            depth += 1
            fval += c
          } else if c == "}" {
            depth -= 1
            if depth > 0 { fval += c }
          } else {
            fval += c
          }
          i += 1
        }
      } else if chars.at(i) == "\"" {
        i += 1
        let depth = 0
        while i < n {
          let c = chars.at(i)
          if c == "{" {
            depth += 1
            fval += c
          } else if c == "}" {
            if depth > 0 { depth -= 1 }
            fval += c
          } else if c == "\"" and depth == 0 {
            i += 1
            break
          } else { fval += c }
          i += 1
        }
      } else {
        // Valor sem delimitador (número ou mês como mar)
        while i < n and not (chars.at(i) in (",", close-delim, "\n", "\r")) {
          fval += chars.at(i)
          i += 1
        }
        fval = fval.trim()
      }

      if fname != "" {
        fields.insert(fname, fval.trim())
      }
    }

    if key != "" {
      entries.insert(key, (type: etype, key: key, fields: fields))
    }
  }

  entries
}

// ============================================================================
// Parsing e formatação de autores no padrão ABNT (abntex2cite [alf])
// ============================================================================
#let _parse-single-author(raw) = {
  let clean = _strip-braces(raw).trim()
  if clean == "" {
    return (surname: "", initials: "", full-given: "", is-org: false)
  }

  // Se for entidade em maiúsculas ou palavra única sem vírgula (ex: INMETRO)
  if not clean.contains(",") and not clean.contains(" ") {
    return (surname: clean, initials: "", full-given: "", is-org: true)
  }

  let surname = ""
  let given = ""

  if clean.contains(",") {
    let parts = clean.split(",")
    surname = parts.at(0).trim()
    given = parts.slice(1).join(" ").trim()
  } else {
    let words = clean.split(" ").filter(w => w != "")
    // Sobrenomes compostos comuns (Junior, Filho, Neto, Sobrinho)
    let sufixos = ("Junior", "Júnior", "Filho", "Neto", "Sobrinho", "Jr.", "Jr")
    if words.len() >= 3 and words.last() in sufixos {
      surname = words.at(words.len() - 2) + " " + words.last()
      given = words.slice(0, words.len() - 2).join(" ")
    } else {
      surname = words.last()
      given = words.slice(0, words.len() - 1).join(" ")
    }
  }

  // Gera iniciais abreviadas ("P. A. O.", "I.")
  let given-words = given.split(" ").filter(w => w != "")
  let particulas = ("de", "da", "do", "das", "dos", "e", "van", "von")
  let inits = ()
  for w in given-words {
    if lower(w) in particulas { continue }
    let first-c = w.clusters().first()
    inits.push(upper(first-c) + ".")
  }

  (
    surname: surname,
    initials: inits.join(" "),
    full-given: given,
    is-org: false,
  )
}

#let _parse-authors(entry) = {
  let f = entry.fields
  if "author" in f and f.author.trim() != "" {
    let raw-list = f.author.replace(regex("\s+"), " ").split(regex("\s+and\s+"))
    return (
      list: raw-list.map(_parse-single-author),
      is-org: false,
      org-short: none,
      org-full: none,
    )
  }
  if "organization" in f and f.organization.trim() != "" {
    let org-full = _strip-braces(f.organization)
    let org-short = if "org-short" in f {
      _strip-braces(f.at("org-short"))
    } else { org-full }
    return (
      list: (),
      is-org: true,
      org-short: org-short,
      org-full: org-full,
    )
  }
  if "editor" in f and f.editor.trim() != "" {
    let raw-list = f.editor.replace(regex("\s+"), " ").split(regex("\s+and\s+"))
    return (
      list: raw-list.map(_parse-single-author),
      is-org: false,
      org-short: none,
      org-full: none,
    )
  }
  (list: (), is-org: false, org-short: none, org-full: none)
}

// Chave de ordenação alfabética da bibliografia (padrão abntex2cite)
#let _sort-key(entry) = {
  let auth = _parse-authors(entry)
  let f = entry.fields
  let primary = if auth.is-org {
    upper(auth.org-full)
  } else if auth.list.len() > 0 {
    auth.list.map(a => upper(a.surname) + " " + upper(a.initials)).join(" ")
  } else {
    upper(_strip-braces(f.at("title", default: "")))
  }
  let yr = f.at("year", default: "0000")
  let title = upper(_strip-braces(f.at("title", default: "")))
  // Normaliza acentos para ordenação alfabética brasileira
  let norm = primary + " " + yr + " " + title
  for (a, b) in (
    ("Á", "A"),
    ("À", "A"),
    ("Â", "A"),
    ("Ã", "A"),
    ("É", "E"),
    ("Ê", "E"),
    ("Í", "I"),
    ("Ó", "O"),
    ("Ô", "O"),
    ("Õ", "O"),
    ("Ú", "U"),
    ("Ü", "U"),
    ("Ç", "C"),
  ) {
    norm = norm.replace(a, b)
  }
  norm
}

// Formatação de autores na lista de referências
#let _format-ref-authors(entry) = {
  let auth = _parse-authors(entry)
  if auth.is-org {
    return upper(auth.org-full) + "."
  }
  let list = auth.list
  if list.len() == 0 { return "" }

  let parts = list.map(a => {
    if a.is-org or a.initials == "" {
      upper(a.surname)
    } else {
      upper(a.surname) + ", " + a.initials
    }
  })

  let joined = parts.join("; ")
  if joined.ends-with(".") { joined } else { joined + "." }
}

// Formatação do autor para citação no texto (parentética vs online/prosa)
#let _format-cite-author(entry, prose: false) = {
  let auth = _parse-authors(entry)
  if auth.is-org {
    return if prose { auth.org-short } else { upper(auth.org-short) }
  }
  let list = auth.list
  if list.len() == 0 {
    let t = _strip-braces(entry.fields.at("title", default: entry.key))
    return if prose { t } else { upper(t) }
  }

  let fmt-name(a) = {
    if a.is-org { a.surname } else if prose { a.surname } else {
      upper(a.surname)
    }
  }

  if list.len() == 1 {
    fmt-name(list.at(0))
  } else if list.len() == 2 {
    if prose {
      fmt-name(list.at(0)) + " e " + fmt-name(list.at(1))
    } else {
      fmt-name(list.at(0)) + "; " + fmt-name(list.at(1))
    }
  } else if list.len() == 3 {
    if prose {
      (
        fmt-name(list.at(0))
          + ", "
          + fmt-name(list.at(1))
          + " e "
          + fmt-name(list.at(2))
      )
    } else {
      (
        fmt-name(list.at(0))
          + "; "
          + fmt-name(list.at(1))
          + "; "
          + fmt-name(list.at(2))
      )
    }
  } else {
    // >3 autores: primeiro autor + et al.
    fmt-name(list.at(0)) + " et al."
  }
}

// Formatação de intervalo de páginas (41-44 -> 41–44)
#let _format-pages-range(p) = {
  p.replace("--", "–").replace("-", "–")
}

// ============================================================================
// Citação no texto (intercepta @chave, #cite(...) e #citeonline(...))
// ============================================================================
#let _render-cite-link(key-str, content-body) = {
  let lbl = label("abnt-bib-" + key-str)
  context {
    let targets = query(lbl)
    if targets.len() > 0 {
      link(targets.first().location(), text(fill: cor-link)[#content-body])
    } else {
      text(fill: cor-link)[#content-body]
    }
  }
}

// Registra a ocorrência da citação para o backref automático (sem espaço antes do label!)
#let _registrar-citacao(key-str) = {
  [#metadata((bib-key: key-str))#label("abnt-cite-occurrence")]
}

#let formatar-citacao(key-str, form: "normal", supplement: none) = {
  _registrar-citacao(key-str)
  context {
    let db = estado-bib.get()
    if not (key-str in db) {
      return text(fill: red)[[#key-str?]]
    }
    let entry = db.at(key-str)
    let yr = entry.fields.at("year", default: "s.d.")
    let is-prose = (form == "prose")
    let author-str = _format-cite-author(entry, prose: is-prose)

    if is-prose {
      // \citeonline[supp]{key} -> Autor (Ano) ou Autor (Ano, supp)
      let author-el = _render-cite-link(key-str, author-str)
      let yr-el = _render-cite-link(key-str, yr)
      if supplement != none and supplement != [] {
        [#author-el (#yr-el, #supplement)]
      } else {
        [#author-el (#yr-el)]
      }
    } else if form == "year" {
      _render-cite-link(key-str, yr)
    } else if form == "author" {
      _render-cite-link(key-str, _format-cite-author(entry, prose: true))
    } else {
      // \cite[supp]{key} -> (AUTOR, Ano) ou (AUTOR, Ano, supp)
      let author-el = _render-cite-link(key-str, author-str)
      let yr-el = _render-cite-link(key-str, yr)
      if supplement != none and supplement != [] {
        [(#author-el, #yr-el, #supplement)]
      } else {
        [(#author-el, #yr-el)]
      }
    }
  }
}

// Helper ergonômico equivalente ao \citeonline[pagina]{chave} do abnTeX2
#let citeonline(chave, supplement: none) = {
  let k = if type(chave) == label { str(chave) } else { str(chave) }
  formatar-citacao(k, form: "prose", supplement: supplement)
}

// Helper para citações múltiplas no mesmo parêntese: (AUTOR1, 2000; AUTOR2, 2001)
#let cites(..chaves) = {
  let lista = chaves.pos()
  [(#for (idx, ch) in lista.enumerate() {
      let k = if type(ch) == label { str(ch) } else { str(ch) }
      _registrar-citacao(k)
      context {
        let db = estado-bib.get()
        if k in db {
          let entry = db.at(k)
          let yr = entry.fields.at("year", default: "s.d.")
          let author-str = _format-cite-author(entry, prose: false)
          [#_render-cite-link(k, author-str), #_render-cite-link(k, yr)]
        } else { text(fill: red)[#k?] }
      }
      if idx < lista.len() - 1 { [; ] }
    })]
}

// ============================================================================
// Formatação de uma entrada individual na lista de Referências (abntex2cite)
// ============================================================================
#let _format-bib-entry(entry, backref-content) = {
  let f = entry.fields
  let t = entry.type
  let author-block = _format-ref-authors(entry)

  let raw-title = f.at("title", default: "")
  let raw-subtitle = f.at("subtitle", default: "")
  let yr = f.at("year", default: "s.d.")
  let addr = if "address" in f { _strip-braces(f.address) } else { none }
  let pub = if "publisher" in f { _strip-braces(f.publisher) } else { none }
  let ed = if "edition" in f { _strip-braces(f.edition) } else { none }
  let vol = if "volume" in f { _strip-braces(f.volume) } else { none }
  let num = if "number" in f { _strip-braces(f.number) } else { none }
  let pages = if "pages" in f { _strip-braces(f.pages) } else { none }
  let isbn = if "isbn" in f { _strip-braces(f.isbn) } else { none }
  let url = if "url" in f { f.url.trim() } else { none }
  let url-date = if "urlaccessdate" in f {
    _strip-braces(f.urlaccessdate)
  } else { none }

  // Monta conteúdo conforme o tipo BibTeX (reproduzindo abntex2-alf.bst)
  let body = if t == "book" {
    let titulo-fmt = emph(_strip-braces(raw-title))
    let sub-fmt = if raw-subtitle != "" {
      [: #_sentence-case(raw-subtitle)]
    } else { [] }
    let ed-fmt = if ed != none {
      let ed-clean = if ed.ends-with(".") { ed } else { ed + "." }
      [ #ed-clean ed.]
    } else { [] }
    let loc-pub = if addr != none and pub != none {
      [ #addr: #pub, #yr.]
    } else if pub != none {
      [ [S.l.]: #pub, #yr.]
    } else if addr != none {
      [ #addr, #yr.]
    } else {
      [ [S.l.: s.n.], #yr.]
    }
    let pg-fmt = if pages != none { [ #pages p.] } else { [] }
    let isbn-fmt = if isbn != none { [ ISBN #isbn.] } else { [] }
    [#author-block #titulo-fmt#sub-fmt.#ed-fmt#loc-pub#pg-fmt#isbn-fmt]
  } else if t == "manual" {
    let titulo-fmt = emph(_strip-braces(raw-title))
    let sub-fmt = if raw-subtitle != "" {
      [: #_sentence-case(raw-subtitle)]
    } else { [] }
    let loc-yr = if addr != none { [ #addr, #yr.] } else { [ #yr.] }
    let pg-fmt = if pages != none { [ #pages p.] } else { [] }
    [#author-block #titulo-fmt#sub-fmt.#loc-yr#pg-fmt]
  } else if t == "inproceedings" or t == "incollection" {
    let titulo-fmt = _sentence-case(raw-title)
    let bookt = _strip-braces(f.at("booktitle", default: ""))
    let loc-pub = if addr != none and pub != none {
      [#addr: #pub, #yr.]
    } else if addr != none {
      [#addr: [s.n.], #yr.]
    } else if pub != none {
      [[S.l.]: #pub, #yr.]
    } else {
      [[S.l.: s.n.], #yr.]
    }
    let dets = ()
    if vol != none { dets.push("v. " + vol) }
    if num != none { dets.push("n. " + num) }
    if pages != none { dets.push("p. " + _format-pages-range(pages)) }
    let dets-str = if dets.len() > 0 { [ #dets.join(", ").] } else { [] }
    [#author-block #titulo-fmt. In: #emph(bookt). #loc-pub#dets-str]
  } else if t == "article" {
    let titulo-fmt = _sentence-case(raw-title)
    let jour = if "journal" in f { _strip-braces(f.journal) } else { none }
    if jour != none {
      let dets = ()
      if addr != none { dets.push(addr) }
      if vol != none { dets.push("v. " + vol) }
      if num != none { dets.push("n. " + num) }
      if pages != none { dets.push("p. " + _format-pages-range(pages)) }
      dets.push(yr)
      [#author-block #titulo-fmt. #emph(jour), #dets.join(", ").]
    } else {
      // Caso especial do template FGA (arruda2007, clark1986, coimbra1978: @article sem journal)
      let dets = ()
      if addr != none { dets.push(addr) }
      if pages != none { dets.push("p. " + _format-pages-range(pages)) }
      dets.push(yr)
      [#author-block #titulo-fmt. #dets.join(", ").]
    }
  } else if t == "mastersthesis" or t == "phdthesis" {
    let titulo-fmt = emph(_strip-braces(raw-title))
    let school = _strip-braces(f.at("school", default: ""))
    let tipo-tese = if t == "phdthesis" { "Tese (Doutorado)" } else {
      "Dissertação (Mestrado)"
    }
    let loc-str = if addr != none { [, #addr] } else { [] }
    [#author-block #titulo-fmt. #yr. #tipo-tese — #school#loc-str, #yr.]
  } else {
    // @misc, @techreport, etc.
    let titulo-fmt = emph(_strip-braces(raw-title))
    let loc-yr = if addr != none { [ #addr, #yr.] } else { [ #yr.] }
    [#author-block #titulo-fmt.#loc-yr]
  }

  let url-block = if url != none {
    let acc = if url-date != none { [ Acesso em: #url-date.] } else { [] }
    [ Disponível em: #link(url, text(fill: cor-link)[<#url>]).#acc]
  } else { [] }

  [#body#url-block#backref-content]
}

// ============================================================================
// Formatação do texto de backref (fixos/comandos.tex)
// ============================================================================
#let _format-backref(locs) = {
  let count = locs.len()
  if count == 0 {
    return [ Nenhuma citação no texto.]
  }

  // Coleta páginas únicas preservando ordem de aparição (com link para primeira ocorrência)
  let seen = ()
  let page-entries = ()
  for loc in locs {
    let pnum = counter(page).at(loc).first()
    if not (pnum in seen) {
      seen.push(pnum)
      page-entries.push((num: pnum, loc: loc))
    }
  }

  let format-page-list(entries) = {
    let n = entries.len()
    if n == 1 {
      let e = entries.at(0)
      link(e.loc, text(fill: cor-link)[#e.num])
    } else if n == 2 {
      let e0 = entries.at(0)
      let e1 = entries.at(1)
      [#link(e0.loc, text(fill: cor-link)[#e0.num]) e #link(e1.loc, text(fill: cor-link)[#e1.num])]
    } else {
      for (idx, e) in entries.enumerate() {
        if idx == n - 1 {
          [ e #link(e.loc, text(fill: cor-link)[#e.num])]
        } else if idx > 0 {
          [, #link(e.loc, text(fill: cor-link)[#e.num])]
        } else {
          link(e.loc, text(fill: cor-link)[#e.num])
        }
      }
    }
  }

  if count == 1 {
    [ Citado na página #format-page-list(page-entries).]
  } else {
    [ Citado #count vezes nas páginas #format-page-list(page-entries).]
  }
}

// ============================================================================
// Impressão da seção Referências (pós-textual)
// ============================================================================
#let referencias(
  bib-content,
  titulo: "Referências",
  mostrar-backref: true,
  incluir-nao-citados: false,
) = {
  let db = parse-bibtex(bib-content)

  cleardoublepage()
  marcador-pagina("chap-first")
  registrar-leftmark(titulo)
  registrar-rightmark(titulo)
  [#metadata((
      kind: "chapter-unnum",
      num: "",
      title: [#titulo],
      title-str: titulo,
      uppercase: true,
      postextual: true,
    ))#label("abnt-toc-entry")]
  [#metadata((bookmark: titulo))#label("abnt-bookmark")]

  // Título "Referências" centralizado (LMSans17 24.79pt, sem negrito)
  align(center)[
    #set par(first-line-indent: 0pt, leading: 0.5em)
    #text(font: fonte-sans-17, size: tam-Huge, weight: "regular")[#titulo]
  ]
  v(51pt)

  context {
    let occs = query(<abnt-cite-occurrence>)
    let cite-map = (:)
    for occ in occs {
      let k = occ.value.bib-key
      if k in cite-map {
        cite-map.at(k).push(occ.location())
      } else {
        cite-map.insert(k, (occ.location(),))
      }
    }

    // Seleciona apenas as entradas citadas (ou todas se incluir-nao-citados)
    let keys-to-show = if incluir-nao-citados {
      db.keys()
    } else {
      db.keys().filter(k => k in cite-map)
    }

    let entries = keys-to-show.map(k => db.at(k))
    let sorted = entries.sorted(key: _sort-key)

    // Referências no abnTeX2: LMRoman12 12pt, espaço simples, alinhadas à esquerda, sem recuo e sem hifenização (\raggedright)
    set text(font: fonte-roman-12, size: tam-normalsize, hyphenate: false)
    set par(
      first-line-indent: 0pt,
      justify: false,
      leading: leading-single-12,
      spacing: 12pt,
    )

    for entry in sorted {
      let locs = cite-map.at(entry.key, default: ())
      let br = if mostrar-backref { _format-backref(locs) } else { [] }
      block(breakable: true, above: 0pt, below: 16pt)[
        #metadata((bib-entry: entry.key))#label(
          "abnt-bib-" + entry.key,
        )#_format-bib-entry(entry, br)
      ]
    }
  }
}
