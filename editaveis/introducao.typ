#import "../fixos/template.typ": *
#import "dados_experimentos.typ": c, der, fmt

= Introdução <cap:introducao>

== Descrição do Problema

Embora #citeonline(<sousa2026>) tenha demonstrado a viabilidade funcional da plataforma V-FES-Cycling em bancada, o trabalho relatou travamentos ocasionais na _Unreal Engine_ e atrasos visuais na movimentação do avatar, além de apontar a portabilidade para capacetes autônomos (como o Meta Quest 3) como evolução futura. Como a geração de pulsos permanece local no `STM32F765`, as limitações concentram-se na camada de integração ciberfísica entre o controlador embarcado, o enlace sem fio e o motor gráfico, distribuídas em cinco dimensões:

- *Desempenho temporal e idade da informação:* defasagem entre consultas a #c.f_legado~Hz sobre Bluetooth SPP e quadros de RV a #c.f_hmd_90/#c.f_hmd_120~Hz, além de _jitter_ de entrega;
- *Robustez e confiabilidade:* defeitos de concorrência, sincronização e _timeouts_ no cliente serial C++ da _Unreal Engine_ e desvios de _clock_ na `UART5` do `STM32F765`;
- *Segurança clínica operacional:* ausência de supervisor _deadman_ local no `STM32F765` para corte físico dos #c.fes_canais_fisicos canais de estimulação em falha de enlace ou travamento do computador;
- *Segurança de dados:* tráfego Modbus sobre Bluetooth SPP restrito a `CRC16`, sem autenticação, confidencialidade nem proteção _anti-replay_;
- *Portabilidade e usabilidade:* acoplamento direto a `Windows.h` e seleção manual de porta COM, dificultando manutenção multiplataforma e evolução para capacetes _standalone_.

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
