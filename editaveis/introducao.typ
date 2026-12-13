#import "../fixos/template.typ": *
#import "dados_experimentos.typ": c, der, fmt, fonte

= Introdução <cap:introducao>

== Contextualização

O ciclismo assistido por eletroestimulação funcional (_Functional Electrical Stimulation Cycling_, FES-Cycling) aplica pulsos elétricos sincronizados ao movimento do pedal para viabilizar o exercício ativo dos membros inferiores em pessoas com lesão medular espinhal (LME). A literatura registra ganhos cardiovasculares, metabólicos e musculoesqueléticos decorrentes dessa terapia @vanderscheer2021fes, apoiados por plataformas instrumentadas de engenharia de reabilitação @bo2017cycling. Na prática clínica, contudo, o tratamento convive com a fadiga muscular precoce induzida pela estimulação @ibitoye2016fatigue e com a monotonia de sessões repetitivas, motivando a combinação do ciclismo terapêutico com ambientes de Realidade Virtual (RV) e jogos sérios (_exergames_) #cites(<duffell2019icycle>, <rojo2023pedaleovr>).

Nesse contexto, #citeonline(<sousa2026>) desenvolveu na Universidade de Brasília a plataforma V-FES-Cycling (@fig-plataforma-vfes), que acopla um triciclo reclinado baseado no estimulador aberto HCFES @coelho_magalhaes2022hcfes a um _exergame_ implementado na _Unreal Engine_ 5.4.4, com suporte a modo imersivo (capacete HTC Vive Pro 2 operando a #c.f_hmd_90~Hz) e modo não imersivo. Na arquitetura operacional atual, o microcontrolador `STM32F765` da placa HCFES gera, temporiza e sincroniza localmente os pulsos bifásicos nos #c.fes_canais_fisicos canais físicos de corrente (#c.fes_saidas saídas selecionáveis `1L`/`1R` a `4L`/`4R`). O computador que executa a RV consulta periodicamente os sensores do triciclo (ângulo do pedal, cadência e direção do guidão) a #c.f_legado~Hz por meio do protocolo Modbus RTU #cites(<modbus_app_v11b3>, <modbus_serial_v102>) sobre um módulo Bluetooth Clássico `HC-05`, enviando parâmetros de estimulação somente quando o operador os modifica.

#figure(
  kind: image,
  caption: [Visão geral física e arquitetura original da plataforma V-FES-Cycling, integrando o triciclo adaptado, a placa estimuladora HCFES (escravo Modbus) e o módulo de Realidade Virtual na _Unreal Engine_ 5 (mestre)],
  [
    #image("../figuras/imagem1.png", width: 100%)
    #fonte([#citeonline(<sousa2026>).])
  ],
) <fig-plataforma-vfes>

== Descrição do Problema

Embora #citeonline(<sousa2026>) tenha demonstrado a viabilidade funcional da plataforma V-FES-Cycling em bancada, o trabalho relatou travamentos ocasionais na _Unreal Engine_ e atrasos visuais na movimentação do avatar durante as sessões, além de apontar a portabilidade para capacetes autônomos a exemplo do Meta Quest 3 como evolução futura. Como o controle de pulsos permanece na placa embarcada, essas ocorrências concentram-se na camada de integração ciberfísica que interliga o controlador `STM32F765`, o enlace sem fio e o motor gráfico.

Sob a ótica de Engenharia de Software e do modelo de qualidade ISO/IEC 25010:2023 @iso25010_2023, as limitações da plataforma distribuem-se por cinco dimensões que se manifestam em diferentes pontos do sistema:

1. *Desempenho temporal e idade da informação:* em capacetes de RV a #c.f_hmd_90 ou #c.f_hmd_120~Hz (janelas de #fmt(der.t_hmd_90_ms) ou #fmt(der.t_hmd_120_ms)~ms por quadro), atrasos de telemetria e variabilidade temporal (_jitter_) degradam a sincronia entre o movimento físico e o retorno visual, favorecendo sintomas de _cybersickness_ #cites(<laviola2000cybersickness>, <stauffert2020latency>). A consulta acoplada a #c.f_legado~Hz sobre Bluetooth SPP eleva a idade da informação (_Age of Information_, AoI) #cites(<kaul2012realtime>, <yates2021aoi_survey>) da amostra consumida pela `GameThread`.
2. *Robustez e confiabilidade de _software_ e comunicação:* defeitos de concorrência, sincronização por _mutex_ e configuração de _timeouts_ no componente serial C++ da _Unreal Engine_ podem bloquear a _thread_ principal e acumular tarefas em segundo plano, somando-se a potenciais desvios de _clock_ na interface serial `UART5` do `STM32F765`.
3. *Segurança clínica operacional:* a versão atual do _firmware_ não dispõe de um supervisor _deadman_ local no `STM32F765` capaz de inibir fisicamente os #c.fes_canais_fisicos canais de estimulação caso o enlace sem fio seja interrompido ou o computador de RV trave, requisito associado à segurança sob falha única em equipamentos eletromédicos #cites(<iec60601_1>, <iec60601_2_10>, <iec62304>).
4. *Segurança de dados:* o tráfego Modbus RTU sobre Bluetooth SPP conta apenas com `CRC16` para detecção de erros aleatórios, sem autenticação de origem, confidencialidade ou proteção contra repetição de quadros (_anti-replay_).
5. *Portabilidade e usabilidade da integração:* o componente de comunicação da _Unreal Engine_ acopla a lógica de protocolo diretamente à API `Windows.h` e exige configuração manual de porta serial virtual (COM), criando barreiras para uso _plug-and-play_, manutenção multiplataforma e portabilidade para capacetes _standalone_.

Sem instrumentação experimental dedicada, não é possível determinar qual parcela dos atrasos e travamentos observados provém de defeitos corrigíveis no _software_ do computador e qual parcela decorre de limites físicos do módulo `HC-05` e da pilha serial.

== Justificativa

Em um sistema ciberfísico de reabilitação desenvolvido de forma colaborativa por equipes multidisciplinares, propor alterações de _hardware_ sem evidência empírica sobre os gargalos reais introduz custo, risco de regressão e atrasos no cronograma clínico. Uma abordagem orientada por medições permite isolar primeiro as falhas de _software_ e os riscos operacionais que independem de troca de componentes físicos, gerando ganhos verificáveis diretamente sobre o protótipo existente.

A caracterização quantitativa da linha de base e a especificação de frentes independentes de melhoria (na _Unreal Engine_, no _firmware_ do `STM32F765` e na camada de comunicação) conferem rigor metodológico à evolução da plataforma V-FES-Cycling. Além de reduzir o risco de travamentos visuais e estabelecer pré-requisitos de segurança operacional antes de futuros ensaios clínicos, o trabalho prepara a arquitetura de _software_ para portabilidade e fornece critérios objetivos para a equipe técnica deliberar sobre eventual modernização do enlace sem fio.

== Perguntas de Pesquisa

Para conduzir o diagnóstico e a proposição de melhorias de forma verificável, o trabalho orienta-se por três perguntas de pesquisa:

- *QP1:* Qual é a contribuição relativa dos defeitos de concorrência no _software_ da _Unreal Engine_ 5.4.4 e dos limites físicos do enlace `HC-05`/Modbus RTU para a latência, a variabilidade temporal e a saturação da taxa de telemetria na plataforma V-FES-Cycling?
- *QP2:* Como instrumentar e mensurar de modo reproduzível, em bancada e no motor gráfico, os atributos de desempenho temporal, confiabilidade e segurança operacional nas três camadas de integração da plataforma?
- *QP3:* Quais melhorias em _software_, _firmware_ e abstração de comunicação permitem atender aos requisitos de desempenho, robustez, segurança clínica local e portabilidade de forma incremental, e sob quais critérios objetivos justifica-se uma eventual substituição do enlace físico?

== Objetivos

=== Objetivo Geral

Diagnosticar quantitativamente os gargalos de desempenho temporal, confiabilidade, segurança operacional, segurança de dados e portabilidade na camada de integração ciberfísica da plataforma V-FES-Cycling, bem como especificar, implementar e validar em bancada melhorias incrementais orientadas por medições no _software_ da _Unreal Engine_ 5.4.4, no _firmware_ do `STM32F765` e na abstração de comunicação.

=== Objetivos Específicos

Os objetivos específicos distribuem-se entre as atividades já executadas até o momento e as entregas planejadas para a continuidade deste trabalho:

1. Auditar o componente serial C++ da _Unreal Engine_ 5.4.4, corrigir os defeitos de concorrência, bloqueio e _timeout_ identificados e verificar qualitativamente seu efeito sobre os engasgos da animação _(concluído)_.
2. Projetar e executar bancadas instrumentadas com analisador lógico a #fmt(c.f_la_mhz, digits: 1)~MHz para decompor latência, fragmentação, saturação de taxa e desvio de _baud rate_ no enlace atual (`STM32F765`, `UART5`, `HC-05` e Windows), bem como caracterizar uma ponte sem fio exploratória (`nRF52840`/USB HID) como referência comparativa de desempenho _(concluído)_.
3. Especificar requisitos funcionais e não funcionais quantificados, a arquitetura de melhorias nas três camadas, a matriz de rastreabilidade, o plano de validação e o cronograma de execução _(concluído)_.
4. Executar o perfilamento quantitativo dentro da _Unreal Engine_ 5.4.4 (`FrameTime`, intervalos em `PD2`, impacto de escritas `FC 0x10` e comparação entre interpolação e predição circular), complementado pelos controles experimentais do enlace `HC-05` e pela medição de $Delta t_"STM32"$ _(planejado)_.
5. Implementar e validar em bancada sobre cargas resistivas (\~1~k$Omega$, sem paciente) a máquina de estados segura com supervisor _deadman_ local no `STM32F765`, além de diagnosticar o desvio de _clock_ `HSI` na `UART5` _(planejado)_.
6. Desacoplar a camada de comunicação da _Unreal Engine_ por meio de interface abstrata independente de `Windows.h`, avaliar a portabilidade multiplataforma/_standalone_ e subsidiar, a partir do conjunto completo de medições, a decisão técnica quanto à manutenção ou evolução do enlace sem fio _(planejado)_.

== Delimitação do Escopo

O escopo deste trabalho restringe-se à camada de integração ciberfísica da plataforma V-FES-Cycling, abrangendo três pontos de contato: (i) a interface serial, a instrumentação temporal e a máquina de estados de segurança operacional no _firmware_ do `STM32F765`; (ii) o enlace e o protocolo de comunicação entre a placa e o _host_; e (iii) o componente de comunicação, o condicionamento temporal de telemetria e o desacoplamento de plataforma na _Unreal Engine_ 5.4.4. Todas as medições e validações ocorrem exclusivamente em ambiente de bancada.

Ficam explicitamente fora do escopo:

- a realização de ensaios clínicos ou quaisquer testes envolvendo pacientes ou voluntários humanos;
- o redesenho eletrônico do estágio de potência da placa HCFES ou modificações mecânicas no triciclo reclinado e no rolo passivo;
- o desenvolvimento de novos cenários virtuais, avatares ou mecânicas de gamificação na _Unreal Engine_;
- a implementação de algoritmos de controle fisiológico em malha fechada (como PID ou lógica _Fuzzy_) para regulação automática da cadência; e
- a imposição de substituição do _hardware_ de comunicação sem fio, cuja eventual adoção nas etapas subsequentes permanece condicionada às evidências quantitativas no motor gráfico e à deliberação conjunta com a coordenação técnica do projeto.

== Organização do Trabalho

O restante desta monografia organiza-se em quatro capítulos:

- o Capítulo @cap:fundamentacao[] apresenta a fundamentação teórica sobre FES-Cycling e a plataforma V-FES-Cycling, requisitos temporais de RV e _Age of Information_, protocolos de comunicação em sistemas ciberfísicos, qualidade de _software_ (ISO/IEC 25010:2023), segurança clínica operacional e segurança de dados, além dos trabalhos relacionados;
- o Capítulo @cap:metodologia[] descreve a classificação da pesquisa, a instrumentação das bancadas experimentais (Experimentos I e II e medições planejadas), os requisitos funcionais e não funcionais quantificados, os materiais e ferramentas, o plano de validação e o cronograma das atividades restantes;
- o Capítulo @cap:proposta[] detalha a proposta arquitetural distribuída em três frentes (software na _Unreal Engine_ 5.4.4, _firmware_ e supervisor _deadman_ no `STM32F765`, e análise de compromissos da camada de comunicação), concluindo com a matriz de rastreabilidade; e
- o Capítulo @cap:resultados[] reporta os resultados preliminares já obtidos (auditoria e correção da _Unreal Engine_, diagnóstico do enlace `HC-05` e estudo exploratório da ponte `nRF52840`), discute a estratégia incremental orientada por medições e sintetiza as limitações atuais, próximos passos e considerações parciais.
