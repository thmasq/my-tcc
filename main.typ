// ============================================================================
// main.typ — Modelo de TCC da Faculdade UnB Gama (FGA) em Typst
// Espelho fiel de template-latex-tcc/latex/tcc.tex (abnTeX2 + customizacoes.sty)
// ============================================================================
#import "fixos/template.typ": *
#import "editaveis/informacoes.typ" as info

#let bib-raw = read("bibliografia.bib")

#show: tcc-fga.with(
  titulo: info.titulo,
  autor: info.autor,
  preambulo: info.preambulo,
  bib-content: bib-raw,
)

// ============================================================================
// ELEMENTOS PRÉ-TEXTUAIS
// ============================================================================
#pretextual()

#capa(
  instituicao: info.instituicao,
  curso: info.curso,
  titulo: info.titulo,
  autor: info.autor,
  orientador: info.orientador,
  local: info.local,
  data: info.data,
)

#folha-de-rosto(
  autor: info.autor,
  titulo: info.titulo,
  preambulo: info.preambulo,
  instituicao: info.instituicao,
  orientador: info.orientador,
  coorientador: info.coorientador,
  local: info.local,
  data: info.data,
)

#ficha-catalografica(
  autor: info.autor,
  titulo: info.titulo,
  local: info.local,
  data: info.data,
  orientador: info.orientador,
  tipo-trabalho: info.tipo-trabalho,
  instituicao: info.instituicao,
  palavras-chave: info.palavras-chave,
  cdu: info.cdu,
)

#include "editaveis/errata.typ"

#folha-de-aprovacao(
  autor: info.autor,
  titulo: info.titulo,
  preambulo: info.preambulo,
  local: info.local,
  data-aprovacao: info.data-aprovacao,
  data: info.data,
  orientador: info.orientador,
  membros: (
    (nome: info.membro-convidado-um, papel: "Convidado 1"),
    (nome: info.membro-convidado-dois, papel: "Convidado 2"),
  ),
)

#include "editaveis/dedicatoria.typ"
#include "editaveis/agradecimentos.typ"
#include "editaveis/epigrafe.typ"
#include "editaveis/resumo.typ"
#include "editaveis/abstract.typ"

#lista-ilustracoes()
#lista-tabelas()
#include "editaveis/abreviaturas.typ"
#include "editaveis/simbolos.typ"

#sumario()

// ============================================================================
// ELEMENTOS TEXTUAIS
// ============================================================================
#textual()

#include "editaveis/introducao.typ"
#include "editaveis/aspectosgerais.typ"
#include "editaveis/consideracoes.typ"
#include "editaveis/textoepostexto.typ"
#include "editaveis/elementosdotexto.typ"
#include "editaveis/elementosdopostexto.typ"

// ============================================================================
// ELEMENTOS PÓS-TEXTUAIS
// ============================================================================
#postextual()

#referencias(bib-raw)
#include "editaveis/apendices.typ"
#include "editaveis/anexos.typ"
