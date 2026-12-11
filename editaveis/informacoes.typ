// ============================================================================
// editaveis/informacoes.typ
// Dados pessoais, do trabalho, da orientação, ficha catalográfica e aprovação
// (equivalente a editaveis/informacoes.tex + fixos/informacoes.tex)
// ============================================================================

// Dados pessoais
#let autor = "Nome do Autor"
#let curso = "Nome do Curso"

// Dados do trabalho
#let titulo = "Título: Subtítulo do Trabalho"
#let data = "2013"
#let palavras-chave = ("Palavra-chave01", "Palavra-chave02")

// Dados da orientação
#let orientador = "Titulação Acadêmica e Nome do Orientador"
#let coorientador = "quando houver, Titulação Acadêmica e Nome do Orientador"

// Dados para a ficha catalográfica
#let cdu = "02:141:005.6"

// Dados da aprovação do trabalho
#let data-aprovacao = "01 de junho de 2013 – Data da aprovação do trabalho"
#let membro-convidado-um = "Titulação e Nome do Professor Convidado 01"
#let membro-convidado-dois = "Titulação e Nome do Professor Convidado 02"

// Dados fixos da instituição (fixos/informacoes.tex)
#let local = "Brasília, DF"
#let instituicao = (
  "Universidade de Brasília – UnB",
  "Faculdade UnB Gama – FGA",
)
#let tipo-trabalho = "Trabalho de Conclusão de Curso"
#let preambulo = [Monografia submetida ao curso de graduação em #curso da Universidade de Brasília, como requisito parcial para obtenção do Título de Bacharel em #curso.]
