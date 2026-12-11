#import "../fixos/template.typ": *

= Elementos do Texto

== Corpo do Texto

O estilo de redação deve atentar a boa prática da linguagem técnica. Para a terminologia metrological usar o Vocabulário Internacional de Termos Fundamentais e Gerais de Metrologia @inmetro2003.

Grandezas dimensionais devem ser apresentadas em unidades consistentes com o Sistema Internacional de Unidades (SI). Outras unidades podem ser usadas como unidades secundárias entre parenteses se necessário. Exceções são relacionadas a unidades não-SI usadas como identificadores comerciais como pro exemplo “disquete de 3#nicefrac[1][2] polegadas”.

Na apresentação de números ao longo do texto usar virgula para separar a parte decimal de um número. Resultados experimentais devem ser apresentados com sua respectiva incerteza de medição.

== Títulos de capítulos e seções

Recomendações de formatação de seções (texto informativo: o #latex-logo *já formata as seções automaticamente, se utilizado o comando `\section{Nome da Seção}`*):

/ : *1 SEÇÃO PRIMÁRIA - MAIÚSCULAS; NEGRITO; TAMANHO 12;*
/ : 1.1 SEÇÃO SECUNDÁRIA – MAIÚSCULAS; NORMAL; TAMANHO 12;
/ : *1.1.1 Seção terciária - Minúsculas, com exceção da primeira letra; negrito; tamanho 12;*
/ : 1.1.1.1 Seção quaternária - Minúsculas, com exceção da primeira letra; normal tamanho 12;
/ : _1.1.1.1.1 Seção quinária - Minúsculas, com exceção da primeira letra; itálico; tamanho 12._

== Notas de rodapé

Notas eventualmente necessárias devem ser numeradas de forma seqüencial ao longo do texto no formato 1, 2, 3... sendo posicionadas no rodapé de cada página na qual a nota é utilizada.#footnote[Como, por exemplo, esta nota. O #latex-logo tomará conta da numeração automaticamente.]

== Equações

Equações matemáticas devem ser numeradas seqüencialmente e alinhadas a esquerda com recuo de 0,6 cm. Usar numerais arábicos entre parênteses, alinhado a direita, no formato Times New Roman de 9 pts. para numerara as equações como mostrado na Eq. @eqn01[] (novamente, o #latex-logo formata as equações automaticamente).

Referências a equações no corpo do texto devem ser feitas como “Eq. @eqn01[]” quando no meio de uma frase ou como “Equação @eqn01[]” quando no inicio de uma sentença. Um espaçamento de 11 pontos deve ser deixado acima, abaixo e entre equações subseqüentes. Para uma apresentação compacta das equações deve-se usar os símbolos e expressões matemáticos mais adequados e parênteses para evitar ambigüidades em denominadores. Os símbolos usados nas equações citados no texto devem apresentar exatamente a mesma formatação usada nas equações.

$
  (d bold(upright(C))) / (d w) = (d u) / (d w) dot bold(upright(F))_u + (d v) / (d w) dot bold(upright(F))_v
$ <eqn01>

O significado de todos os símbolos mostrados nas equações deve ser apresentado na lista de símbolos no inicio do trabalho, embora, em certas circunstancias o autor possa para maior clareza descrever o significado de certos símbolos no corpo do texto, logo após a equação.

Se uma equação aparecer no meio do parágrafo, como esta
$ x^n + y^n = z^n, $
#noindent[onde $x, y, z, n in bold(upright(N))$, o texto subsequente faz parte do parágrafo e não deve ser identado.]

== Figuras e Gráficos

As figuras devem ser centradas entre margens e identificadas por uma legenda alinhada a esquerda com recuo especial de deslocamento de 1,8 cm, com mostrado na Fig. (@fig01[]). O tamanho das fontes empregadas nos rótulos e anotações usadas nas figuras deve ser compatível com o usado no corpo do texto. Rótulos e anotações devem estar em português, com todas as grandezas mostradas em unidades do SI (Sistema Internacional de unidades) (mais uma vez, o #latex-logo cuidará dos aspectos de formatação e fonte das figuras).

Todas as figuras, gráficos e fotografias devem ser numeradas e referidas no corpo do texto adotando uma numeração seqüencial de identificação. As figuras e gráficos devem ser claras e com qualidade adequada para eventual reprodução posterior tanto em cores quanto em preto-e-branco.

As abscissas e ordenadas de todos os gráficos devem ser rotuladas com seus respectivos títulos em português seguida da unidade no SI que caracteriza a grandes entre colchetes.

A referência explícita no texto à uma figura deve ser feita como “Fig. @fig01[]” quando no meio de uma frase ou como “Figura @fig01[]” quando no início da mesma. Referencias implícitas a uma dada figura devem ser feitas entre parênteses como (Fig. @fig01[]). Para referências a mais de uma figura as mesmas regras devem ser aplicadas usando-se o plural adequadamente. Exemplos:

- “Após os ensaios experimentais, foram obtidos os resultados mostrados na Fig. @fig01[], que ...”
- “A Figura @fig01[] apresenta os resultados obtidos, onde pode-se observar que ...”
- “As Figuras 1 a 3 apresentam os resultados obtidos, ...”
- “Verificou-se uma forte dependência entre as variáveis citadas (Fig. @fig01[]), comprovando ...”

Cada figura deve ser posicionada o mais próxima possível da primeira citação feita à mesma no texto, imediatamente após o parágrafo no qual é feita tal citação, se possível, na mesma página. Em #latex-logo o comando `\label` deve suceder o comando `\caption` para que as referências às figuras fiquem com a numeração correta.

#figure(
  image("../figuras/fig01.png", width: 360pt),
  caption: [Wavelets correlation coefficients],
) <fig01>

== Tabela

As tabelas devem estar centradas entre margens e identificadas por uma legenda alinhada a esquerda, com recuo especial de deslocamento de 1,8 cm, posicionada acima da tabela com mostrado na Tab. @tab01[], a título de exemplo. O tamanho das fontes empregadas nos rótulos e anotações usadas nas tabelas deve ser compatível com o usado no corpo do texto. Rótulos e anotações devem estar em português. Um espaçamento de 11 pts deve ser deixado entre a legenda e a tabela, bem como após a tabela. A numeração, a fonte e a formatação são automáticas quando se usa o #latex-logo.

As grandezas dimensionais mostradas em cada tabela devem apresentar unidades consistentes com o SI. As unidades de cada variável devem ser mostradas apenas na primeira linha e/ou coluna da tabela, entre colchetes

A referência explícita no texto à uma dada tabela deve ser feita como “Tab. @tab01[]” quando no meio de uma frase ou como “Tabela @tab01[]” quando no início da mesma. Referências implícitas a uma dada tabela devem ser feitas entre parênteses como (Tab. @tab01[]). Para referências a mais de uma tabela as mesmas regras devem ser aplicadas usando-se o plural adequadamente. Exemplos:

- “Após os ensaios experimentais, foram obtidos os resultados mostrados na Tab. @tab01[], que ...”
- “A Tabela @tab01[] apresenta os resultados obtidos, onde pode-se observar que ...”
- “As Tabelas 1 a 3 apresentam os resultados obtidos, ...”
- “Verificou-se uma forte dependência entre as variáveis citadas (Tab. @tab01[]), comprovando ...”

Cada tabela deve ser posicionada o mais próxima possível da primeira citação feita à mesma no texto, imediatamente após o parágrafo no qual é feita a citação, se possível, na mesma página.

#figure(
  tabela-booktabs(
    columns: 3,
    header: (
      [*Processing type*],
      [*Property 1* (%)],
      [*Property 2* [$mu m$]],
    ),
    [Process 1],
    [40.0],
    [22.7],
    [Process 2],
    [48.4],
    [13.9],
    [Process 3],
    [39.0],
    [22.5],
    [Process 4],
    [45.3],
    [28.5],
  ),
  caption: [Propriedades obtidades após processamento],
) <tab01>

== Citação de Referências

Referencias a outros trabalhos tais como artigos, teses, relatórios, etc. devem ser feitas no corpo do texto devem estar de acordo com a norma corrente ABNT NBR 6023:2002 (ABNT, 2000), esta última baseada nas normas ISO 690:1987:

- “#citeonline(<bordalo1989>), mostraram que...”
- “Resultados disponíveis em @coimbra1978, @clark1986 e @sparrow1980, mostram que...”

Para referências a trabalhos com até dois autores, deve-se citar o nome de ambos os autores, por exemplo: “#citeonline(<soviero1997>), mostraram que...”

Para citação direta, o texto deve estar em fonte 10 com recuo de 4cm da margem esquerda:

#citacao[
  Foram desenvolvidos métodos eficazes de especificação, _design_ e implementação de software. Novas notações e ferramentas reduziram o esforço necessário para produzir sistemas grandes e complexos @Sommerville2007.
]
