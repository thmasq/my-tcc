#import "../fixos/template.typ": *
#import "@preview/zap:0.6.0"
#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node
#import "dados_experimentos.typ": c, der, fmt, fmt-signed, fonte, stroke-ibge

= Proposta de Solução <cap:proposta>

== Visão Sistêmica em Camadas e Critérios de Intervenção <sec-visao-camadas>

Na arquitetura operacional atual da plataforma V-FES-Cycling @sousa2026, o controle e a temporização dos pulsos bifásicos nos #c.fes_canais_fisicos canais físicos (#c.fes_saidas saídas selecionáveis `1L`/`1R` a `4L`/`4R`) executam localmente no microcontrolador `STM32F765` da placa HCFES. A placa comunica-se pela `UART5` (pinos `PB13` e `PD2`, a #fmt(c.uart_baud, digits: 0)~baud, formato `8N1`) com um módulo Bluetooth Clássico `HC-05`, atuando como escravo Modbus RTU no endereço 1 #cites(<modbus_app_v11b3>, <modbus_serial_v102>). No computador Windows 11, o módulo é exposto como porta serial virtual (`COM8`), consultada a #c.f_legado~Hz pelo componente C++ `UModbusRTUMasterComponent` da _Unreal Engine_ 5.4.4 (@fig-arq-legada). O computador lê periodicamente o estado dos sensores (ângulo da manivela, cadência e direção do guidão) para animar o avatar e atualizar a física do triciclo virtual, enviando escritas de configuração FES (`FC 0x10`, até #der.fes_cfg_payload_b~B de _payload_) apenas quando o operador altera parâmetros.

#figure(
  kind: image,
  caption: [Caminho de ida e volta de uma leitura Modbus RTU (`FC 0x04`) a #c.f_legado~Hz na arquitetura operacional atual da plataforma V-FES-Cycling],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt)
    #diagram(
      spacing: (0.85cm, 1.0cm),
      node-stroke: 0.7pt,
      edge-stroke: 0.7pt,

      node((0, 0), [*Unreal 5.4.4*\ _Thread_ Principal\ _Timer_ #c.f_legado~Hz], name: <ue>, width: 2.5cm, fill: rgb("#EFF6FF"), inset: 4.5pt, corner-radius: 3pt),
      node((1, 0), [*_Background_*\ _Pool_ da Unreal\ _Mutex_ Serial], name: <bg>, width: 2.5cm, fill: rgb("#FEF3C7"), inset: 4.5pt, corner-radius: 3pt),
      node((2, 0), [*Windows*\ Porta COM8\ _Timeouts_], name: <win>, width: 2.4cm, fill: rgb("#F8FAFC"), inset: 4.5pt, corner-radius: 3pt),
      node((3, 0), [*Módulo HC-05*\ Bluetooth SPP\ _Buffer_ Serial/RF], name: <hc05>, width: 2.5cm, fill: rgb("#FDF2F8"), inset: 4.5pt, corner-radius: 3pt),
      node((4, 0), [*STM32F765*\ UART5 com DMA\ Laço Principal], name: <stm>, width: 2.5cm, fill: rgb("#ECFDF5"), inset: 4.5pt, corner-radius: 3pt),

      edge(<ue.north-east>, <bg.north-west>, "-|>", bend: 38deg, label: [Tarefa], label-side: left, label-sep: 3pt),
      edge(<bg.north-east>, <win.north-west>, "-|>", bend: 38deg, label: [Escrita (#c.mb_req_bytes~B)], label-side: left, label-sep: 3pt),
      edge(<win.north-east>, <hc05.north-west>, "-|>", bend: 38deg, label: [Ar 2,4~GHz], label-side: left, label-sep: 3pt),
      edge(<hc05.north-east>, <stm.north-west>, "-|>", bend: 38deg, label: [`PD2` (#c.mb_req_bytes~B)], label-side: left, label-sep: 3pt),

      edge(<stm.south-west>, <hc05.south-east>, "-|>", bend: 38deg, stroke: rgb("#DC2626"), label: [`PB13` (#der.mb_resp_3reg_b~B)], label-side: left, label-sep: 3pt),
      edge(<hc05.south-west>, <win.south-east>, "-|>", bend: 38deg, stroke: rgb("#DC2626"), label: [1 a 2 Pacotes SPP], label-side: left, label-sep: 3pt),
      edge(<win.south-west>, <bg.south-east>, "-|>", bend: 38deg, stroke: rgb("#DC2626"), label: [Leitura (#der.mb_resp_3reg_b~B)], label-side: left, label-sep: 3pt),
      edge(<bg.south-west>, <ue.south-east>, "-|>", bend: 38deg, stroke: rgb("#DC2626"), label: [Retorno], label-side: left, label-sep: 3pt),
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-arq-legada>

Para endereçar de forma estruturada os problemas levantados sem assumir antecipadamente modificações de _hardware_, a plataforma é decomposta em três camadas de integração ciberfísica: (i) _Controlador Embarcado_ (`STM32F765`), (ii) _Enlace e Protocolo de Comunicação_ (`UART5`, rádio e pilha do sistema operacional) e (iii) _Aplicação de Realidade Virtual_ (_Unreal Engine_ 5.4.4). A @tab-dimensoes-camadas mapeia onde cada uma das cinco dimensões de qualidade se manifesta nessas camadas.

#figure(
  kind: table,
  caption: [Mapeamento das dimensões de qualidade e segurança nas três camadas de integração da plataforma V-FES-Cycling],
  [
    #set text(size: 8.6pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.7cm, 1fr, 1fr, 1fr),
      align: (left, left, left, left),
      stroke: stroke-ibge(5),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Dimensão*], [*Camada 1: `STM32F765`*], [*Camada 2: Enlace / Protocolo*], [*Camada 3: _Unreal Engine_ 5.4.4*],

      [Desempenho temporal], [Atraso interno de amostragem/filtragem ($Delta t_"STM32"$) e tempo de ciclo `UART5`.], [Latência de ida e volta, fragmentação RFCOMM/SPP e teto de saturação (\~45,6~Hz).], [`FrameTime` a 90/120~Hz, retenção $T_s / 2$ e atraso extra de interpolação ($T_"interp"$).],
      [Robustez e confiabilidade], [Desvio de _clock_ `HSI` na `UART5` ($+"2,44%"$) e recuperação de quadros corrompidos.], [Truncamento de pacotes sob _timeout_ curto e indisponibilidade silenciosa do enlace.], [Disputa de _mutex_ na `GameThread`, corridas em dados de Blueprint e empilhamento de tarefas.],
      [Segurança clínica operacional], [Ausência de supervisor _deadman_ local para corte físico dos #c.fes_canais_fisicos canais em perda de enlace.], [Sinalização de perda de conexão ou expiração de _heartbeat_ (sem substituir o corte local).], [Indicação explícita de estado de falha (`FAULT_SAFE`) e fluxo controlado de reabilitação pelo operador.],
      [Segurança de dados], [Validação de `CRC16` e limites de parâmetros FES nos registradores de retenção.], [Tráfego Modbus sobre SPP sem confidencialidade, autenticação nem proteção _anti-replay_.], [Validação de integridade e rejeição de estados inconsistentes antes da aplicação na cena/interface.],
      [Portabilidade e usabilidade], [Estabilidade da interface serial `UART5` independente do _host_.], [Pareamento manual de porta COM no Windows vs. perfis nativos (BLE ou USB HID).], [Acoplamento a `Windows.h`, impedindo compilação direta para Linux ou capacetes _standalone_ (Meta Quest 3).],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-dimensoes-camadas>

A proposta arquitetural organiza-se em três frentes complementares (@sec-frente-ue5, @sec-frente-stm32 e @sec-frente-enlace). As duas primeiras atuam exclusivamente em _software_ e _firmware_ sobre o _hardware_ atual, enquanto a terceira estabelece uma análise objetiva de alternativas para o transporte sem fio, sujeita às evidências experimentais no motor gráfico e à aprovação da equipe técnica do projeto.

== Frente de Software na Unreal Engine 5.4.4 <sec-frente-ue5>

A evolução na camada da _Unreal Engine_ 5.4.4 endereça simultaneamente robustez de concorrência, fidelidade temporal da animação e desacoplamento de plataforma, dividindo-se em três componentes:

1. *Consolidação da concorrência e do ciclo assíncrono:* consolidação do modelo sem bloqueio da `GameThread` introduzido no _patch_ da @sec-auditoria-ue5 (`SerialLock` restrito ao _handle_ do dispositivo em segundo plano, cópia local via `ExtractReadRegisters`, transferência por `MoveTemp`, guarda atômica `bInputReadInFlight`, `CancelIoEx` no encerramento e eliminação de pausas artificiais). Além das leituras periódicas `FC 0x04`, o escalonamento de escritas `FC 0x10` (configuração FES) deverá ser serializado com prioridade explícita sem bloquear o laço de renderização.
2. *Interface abstrata de transporte e remoção de `Windows.h`:* atualmente, `UModbusRTUMasterComponent` concentra no mesmo módulo o enquadramento Modbus RTU, o gerenciamento de porta serial via API `Windows.h` e a notificação aos Blueprints do jogo @sousa2026. Propõe-se isolar o transporte físico atrás de uma interface C++ abstrata (`IFesTransport`), conforme ilustrado na @fig-arq-ifestransport, com operações mínimas de abertura (`Open`), encerramento (`Close`), envio assíncrono (`SendAsync`), entrega de estado mais recente (`TryConsumeLatest`) e consulta de saúde do enlace (`GetLinkHealth`). A lógica de jogo, a interface clínica e o registro em `.csv` passam a consumir apenas essa abstração. O adaptador serial do Windows (`FWinSerialModbusAdapter`) permanece isolado em módulo específico de plataforma, permitindo incorporar adaptadores alternativos (`FBleFesAdapter` para BLE nativo em Android/Linux ou `FUsbHidFesAdapter` para USB HID) sem alterar o restante do projeto e viabilizando a preparação para capacetes autônomos baseados em Android, como o Meta Quest 3 @sousa2026.
3. *Tratamento temporal de telemetria e detecção de expiração:* no modelo de consulta a #c.f_legado~Hz com HMD a #c.f_hmd_90~Hz, cada amostra é consumida por cerca de dois quadros visuais consecutivos. A #c.rpm_ref~RPM (#fmt(der.deg_per_s_ref, digits: 0)°/s), uma taxa de recepção de 40 a #c.f_legado~Hz espaça amostras sucessivas em #fmt(der.deg_step_40hz)° a #fmt(der.deg_step_45hz)°. A arquitetura prevê um módulo configurável de condicionamento temporal na `GameThread` para comparar experimentalmente duas estratégias com tratamento de ângulo circular (`359°` $arrow.r$ `0°`): interpolação entre amostras consecutivas (custo adicional de $T_"interp" = #fmt(der.t_legado_ms) " ms"$) e predição linear de curto prazo baseada na cadência medida. O módulo incorpora ainda um carimbo de idade da última amostra válida para sinalizar perda de comunicação (_staleness_) à interface do operador.

#figure(
  kind: image,
  caption: [Arquitetura proposta de desacoplamento de transporte na _Unreal Engine_ 5.4.4 via interface `IFesTransport` e adaptadores substituíveis],
  [
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #zap.cetz.canvas(length: 0.98cm, {
      import zap.cetz.draw: content, line, rect

      // Camada superior: nucleo independente de sistema operacional
      rect(
        (0.0, 3.05),
        (14.6, 8.85),
        fill: rgb("#F8FAFC"),
        stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed"),
        radius: 0.12,
      )
      content(
        (7.3, 8.56),
        text(size: 8.1pt, weight: "bold", fill: rgb("#334155"))[Núcleo independente de sistema operacional (C++ / _GameThread_, sem `Windows.h`)],
      )

      // Linha 1: consumidores da aplicacao
      rect((0.3, 6.80), (4.35, 8.20), fill: rgb("#EFF6FF"), stroke: 0.75pt + rgb("#1D4ED8"), radius: 0.08)
      content(
        (2.325, 7.50),
        align(center, text(size: 7.9pt)[*Blueprints do _Exergame_*\ Avatar (`Control Rig`),\ física e interface clínica]),
      )

      rect((5.30, 6.80), (9.35, 8.20), fill: rgb("#EFF6FF"), stroke: 0.75pt + rgb("#1D4ED8"), radius: 0.08)
      content(
        (7.325, 7.50),
        align(center, text(size: 7.9pt)[*Condicionamento Temporal*\ Ângulo circular (`359°` $arrow.r$ `0°`),\ suavização e _staleness_]),
      )

      rect((10.25, 6.80), (14.30, 8.20), fill: rgb("#EFF6FF"), stroke: 0.75pt + rgb("#1D4ED8"), radius: 0.08)
      content(
        (12.275, 7.50),
        align(center, text(size: 7.9pt)[*Registro e Diagnóstico*\ Coleta `.csv`, `FrameTime`\ e estado do enlace]),
      )

      // Linha 2: fachada de comunicacao
      rect((2.3, 4.95), (12.3, 6.10), fill: rgb("#FFFFFF"), stroke: 0.8pt + rgb("#334155"), radius: 0.08)
      content(
        (7.3, 5.525),
        align(center, text(size: 8.0pt)[*`UModbusRTUMasterComponent`* (fachada desacoplada)\ Enquadramento Modbus (`FC 0x04` / `FC 0x10`), guarda `bInputReadInFlight` e `MoveTemp`]),
      )

      // Linha 3: interface abstrata
      rect((2.3, 3.25), (12.3, 4.32), fill: rgb("#DBEAFE"), stroke: 1.0pt + rgb("#1D4ED8"), radius: 0.08)
      content(
        (7.3, 3.785),
        align(center, text(size: 8.0pt)[`<<interface>>` *`IFesTransport`*\ `Open()` $dot.c$ `Close()` $dot.c$ `SendAsync()` $dot.c$ `TryConsumeLatest()` $dot.c$ `GetLinkHealth()`]),
      )

      // Fluxos internos no nucleo
      // Condicionamento -> Blueprints
      line((5.30, 7.50), (4.35, 7.50), stroke: 0.75pt + rgb("#1D4ED8"), mark: (end: ">", scale: 0.42))
      content((4.825, 7.78), text(size: 7.2pt, fill: rgb("#1E40AF"))[Estado])

      // Blueprints -> Fachada (Comandos FES)
      line((3.4, 6.80), (3.4, 6.10), stroke: 0.75pt + rgb("#334155"), mark: (end: ">", scale: 0.42))
      content((3.25, 6.45), anchor: "east", text(size: 7.4pt, fill: rgb("#334155"))[Comandos FES])

      // Fachada -> Condicionamento (Amostras)
      line((7.3, 6.10), (7.3, 6.80), stroke: 0.75pt + rgb("#1D4ED8"), mark: (end: ">", scale: 0.42))
      content((7.46, 6.45), anchor: "west", text(size: 7.4pt, fill: rgb("#1E40AF"))[Amostras])

      // Fachada -> Registro (Metricas)
      line((11.2, 6.10), (11.2, 6.80), stroke: 0.75pt + rgb("#334155"), mark: (end: ">", scale: 0.42))
      content((11.36, 6.45), anchor: "west", text(size: 7.4pt, fill: rgb("#334155"))[Métricas])

      // Fachada -> Interface (depende de)
      line((7.3, 4.95), (7.3, 4.32), stroke: 0.8pt + rgb("#1D4ED8"), mark: (end: ">", scale: 0.45))
      content((7.46, 4.64), anchor: "west", text(size: 7.5pt, fill: rgb("#1E40AF"))[consome abstração])

      // Camada inferior: adaptadores especificos de plataforma
      rect(
        (0.0, 0.0),
        (14.6, 2.42),
        fill: rgb("#FAFAF9"),
        stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed"),
        radius: 0.12,
      )
      content(
        (7.3, 0.24),
        text(size: 8.0pt, weight: "bold", fill: rgb("#475569"))[Adaptadores de transporte substituíveis (dependências restritas à plataforma-alvo)],
      )

      // Card 1: Windows Serial
      rect((0.3, 0.52), (4.5, 2.22), fill: rgb("#FEF3C7"), stroke: 0.8pt + rgb("#B45309"), radius: 0.08)
      content(
        (2.4, 1.37),
        align(center, text(size: 7.7pt)[*`FWinSerialModbusAdapter`*\ API `Windows.h` / porta COM\ `HC-05` $dot.c$ `SerialLock` $dot.c$ `CancelIoEx`\ _Nível 1 (plataforma atual)_]),
      )

      // Card 2: BLE Nativo
      rect((5.2, 0.52), (9.4, 2.22), fill: rgb("#ECFDF5"), stroke: 0.8pt + rgb("#047857"), radius: 0.08)
      content(
        (7.3, 1.37),
        align(center, text(size: 7.7pt)[*`FBleFesAdapter`*\ BLE nativo (Android / Linux)\ Sem porta COM ou _dongle_\ _Nível 2 (preparo standalone)_]),
      )

      // Card 3: USB HID
      rect((10.1, 0.52), (14.3, 2.22), fill: rgb("#FDF2F8"), stroke: 0.8pt + rgb("#BE185D"), radius: 0.08)
      content(
        (12.2, 1.37),
        align(center, text(size: 7.7pt)[*`FUsbHidFesAdapter`*\ USB HID _Vendor-Defined_\ Semântica de estado (1~ms)\ _Nível 3 (condicional)_]),
      )

      // Setas tracejadas de realizacao UML (implementa IFesTransport)
      line((2.4, 2.22), (2.4, 2.74), (4.3, 2.74), (4.3, 3.25), stroke: (paint: rgb("#475569"), thickness: 0.75pt, dash: "dashed"), mark: (end: ">", fill: white, scale: 0.55))
      line((7.3, 2.22), (7.3, 3.25), stroke: (paint: rgb("#475569"), thickness: 0.75pt, dash: "dashed"), mark: (end: ">", fill: white, scale: 0.55))
      line((12.2, 2.22), (12.2, 2.74), (10.3, 2.74), (10.3, 3.25), stroke: (paint: rgb("#475569"), thickness: 0.75pt, dash: "dashed"), mark: (end: ">", fill: white, scale: 0.55))
      content((7.46, 2.74), anchor: "west", text(size: 7.4pt, fill: rgb("#475569"))[implementa])
    })
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-arq-ifestransport>

== Frente de Firmware e Segurança Clínica Local no STM32F765 <sec-frente-stm32>

No _firmware_ da placa HCFES, o `STM32F765` recebe quadros Modbus pela `UART5` via DMA com interrupção de linha ociosa (`ReceptionToIdle`) e atualiza encoder, média móvel de 10 amostras do ADC do guidão e respostas Modbus no laço `FesCyclingLoop` @sousa2026. Embora a geração de pulsos já seja local, a versão atual não interrompe fisicamente a estimulação caso o computador trave ou o enlace sem fio caia após o comando de início.

Em alinhamento com requisitos de segurança sob falha única e processos de _software_ médico #cites(<iec60601_1>, <iec60601_2_10>, <iec62304>), propõe-se estruturar a lógica de operação do `STM32F765` como uma máquina de estados determinística com supervisor _deadman_ local (@fig-fsm-deadman):

- *`IDLE` (Repouso seguro):* estado inicial após _reset_ ou parada voluntária; todas as #c.fes_saidas saídas dos #c.fes_canais_fisicos canais permanecem fisicamente inibidas e os DACs zerados.
- *`ARMED` (Pronto para estimulação):* parâmetros dos registradores de retenção validados dentro dos limites clínicos configurados (corrente, largura de pulso, frequência e ângulos), aguardando comando explícito de início (`Start FES`) com enlace ativo.
- *`ACTIVE` (Estimulação em curso):* geração de pulsos conforme o modo selecionado, condicionada à renovação periódica de um temporizador _deadman_ ($T_"deadman"$) a cada quadro válido recebido do _host_ (seja consulta `FC 0x04` com `CRC16` íntegro ou _heartbeat_ dedicado) e à supervisão independente pelo _watchdog_ de hardware (`IWDG`) do `STM32F765` @stm32f76x_rm0410.
- *`FAULT_SAFE` (Falha segura):* alcançado imediatamente diante de expiração de $T_"deadman"$, comando de emergência, inconsistência de parâmetros ou reinício por `IWDG`. A transição zera as saídas de corrente e desabilita o acionamento dos canais em tempo determinístico ($< 500$~ms). Como o disparo do `IWDG` reinicia fisicamente o microcontrolador, a rotina de inicialização do _firmware_ inspeciona o registrador de causa de _reset_ do `STM32F765` (`RCC_CSR`, sinalizador `IWDGRSTF`) @stm32f76x_rm0410 e entra travada diretamente em `FAULT_SAFE`, evitando que o estimulador reinicie silenciosamente em `IDLE`. A saída de `FAULT_SAFE` só ocorre para `IDLE` mediante comando explícito de reconhecimento e reabilitação (`Clear Fault`) enviado pelo operador após restabelecimento estável do enlace, impedindo qualquer religamento automático imprevisto.

O limiar $T_"deadman" < 500$~ms estabelece um compromisso técnico e operacional: é amplo o bastante para evitar falsos cortes diante de oscilações transitórias do enlace Bluetooth (cujos picos em bancada atingiram \~50~ms e podem alargar sob interferência em operação contínua), mas suficientemente restrito para interromper a estimulação em menos de meia revolução do pedal à cadência de referência de #c.rpm_ref~RPM (\~165° em 500~ms).

#figure(
  kind: image,
  caption: [Máquina de estados segura proposta para o supervisor _deadman_ local no microcontrolador STM32F765],
  [
    #set text(size: 8.3pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt)
    #diagram(
      spacing: (2.3cm, 1.4cm),
      node-stroke: 0.75pt,
      edge-stroke: 0.75pt,

      node(
        (0, 0),
        align(center)[*`IDLE`*\ Saídas inibidas\ DACs em 0~mA],
        name: <idle>,
        width: 3.0cm,
        fill: rgb("#F8FAFC"),
        stroke: rgb("#475569"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (1, 0),
        align(center)[*`ARMED`*\ Parâmetros válidos\ Enlace ativo],
        name: <armed>,
        width: 3.0cm,
        fill: rgb("#EFF6FF"),
        stroke: rgb("#1D4ED8"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (2, 0),
        align(center)[*`ACTIVE`*\ Pulsos FES ativos\ _Deadman_ + `IWDG`],
        name: <active>,
        width: 3.1cm,
        fill: rgb("#ECFDF5"),
        stroke: rgb("#059669"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (1, 1),
        align(center)[*`FAULT_SAFE`*\ Corte físico $< 500$~ms\ Bloqueio de religamento],
        name: <fault>,
        width: 3.8cm,
        fill: rgb("#FEE2E2"),
        stroke: rgb("#DC2626"),
        inset: 5pt,
        corner-radius: 3pt,
      ),

      edge(<idle>, <armed>, "-|>", bend: 18deg, label: [Config. válida], label-side: left, label-sep: 3pt),
      edge(<armed>, <idle>, "-|>", bend: 18deg, label: [Stop / Desarmar], label-side: left, label-sep: 3pt),
      edge(<armed>, <active>, "-|>", bend: 18deg, label: [Start FES], label-side: left, label-sep: 3pt),
      edge(<active>, <armed>, "-|>", bend: 18deg, label: [Stop FES], label-side: left, label-sep: 3pt),

      edge(
        <active.south>,
        <fault.east>,
        "-|>",
        bend: -18deg,
        stroke: rgb("#DC2626"),
        label: [_Timeout_ $T_"deadman"$\ / Emergência / `IWDG`],
        label-side: left,
        label-sep: 4pt,
      ),
      edge(
        <armed.south>,
        <fault.north>,
        "-|>",
        stroke: rgb("#DC2626"),
        label: [Perda enlace / Erro],
        label-side: left,
        label-sep: 4pt,
      ),
      edge(
        <fault.west>,
        <idle.south>,
        "-|>",
        bend: -18deg,
        stroke: rgb("#1D4ED8"),
        label: [`Clear Fault` explícito\ (operador)],
        label-side: left,
        label-sep: 4pt,
      ),
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-fsm-deadman>

Em paralelo, esta frente inclui duas ações diagnósticas no _firmware_: (i) investigar a causa do erro de $#fmt-signed(der.pb13_baud_err_pct)%$ no _baud rate_ da `UART5` observado no Experimento I, verificando a calibração de `HSITRIM` ou a disponibilidade de cristal externo (`HSE`) na placa HCFES @stm32f765_ds11532, e (ii) instrumentar o período real de `FesCyclingLoop` e o atraso da média móvel do guidão para quantificar $Delta t_"STM32"$, sem quebrar a compatibilidade com o mapa de registradores Modbus existente.

== Frente de Comunicação, Portabilidade e Segurança de Dados <sec-frente-enlace>

Na telemetria voltada à RV, distinguem-se três taxas: a *taxa solicitada* pelo temporizador da aplicação, a *taxa recebida* após o enlace e a *taxa consumida* pelo motor gráfico a cada quadro do capacete (#c.f_hmd_90 ou #c.f_hmd_120~Hz). A relação entre essas taxas e o atraso de transporte determina a idade da informação (_Age of Information_, AoI) #cites(<kaul2012realtime>, <yates2021aoi_survey>) da amostra utilizada pela `GameThread` ao montar cada cena (@fig-paradigmas).

No modelo atual de consulta acoplada, o microcontrolador lê os sensores ao processar a pergunta após o trajeto de ida ($t_"ida"$), e a idade de transporte na chegada ao computador depende apenas do retorno ($t_"volta"$). Como o tempo total medido de ida e volta é $"RTT"_"SPP" = t_"ida" + t_"turnaround" + t_"volta"$, descontar a parcela conhecida da pergunta na `UART5` ($t_"UART, req" < t_"ida"$) e o tempo de resposta interna na placa ($t_"turnaround"$) fornece um limite superior para a idade máxima da amostra na `GameThread`, expresso pela Equação @eq-aoi-legado[]:

$
  "AoI"_"máx, legado" &= Delta t_"STM32" + t_"volta" + T_s + T_"interp" \
  &< Delta t_"STM32" + ("RTT"_"SPP" - t_"UART, req" - t_"turnaround") + T_s + T_"interp"
$ <eq-aoi-legado>

#noindent[onde $T_s = #fmt(der.t_legado_ms) " ms"$ é o período entre consultas a #c.f_legado~Hz (retenção média $T_s / 2 = #fmt(der.t_legado_ret_ms) " ms"$ quando assíncrona ao quadro de RV) e $T_"interp"$ representa o atraso adicional introduzido quando o jogo interpola duas amostras consecutivas já recebidas. Em contraste, no paradigma de recepção independente com transmissão contínua via USB HID a #fmt(c.f_hid, digits: 0)~Hz, o transporte sem fio atualiza o _kernel_ do sistema operacional a cada #fmt(der.t_hid_ms, digits: 0)~ms (retenção média de #fmt(der.t_hid_ret_ms)~ms), e o motor gráfico apenas consome o estado mais recente no início do quadro, sem transações seriais nem disputa de _mutex_.]

#figure(
  kind: image,
  caption: [Comparação estrutural entre a consulta serial acoplada ao motor de jogo (#c.f_legado~Hz) e a recepção independente via USB HID (#fmt(c.f_hid, digits: 0)~Hz)],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #diagram(
      spacing: (0.9cm, 1.75cm),
      node-stroke: 0.7pt,
      edge-stroke: 0.75pt,

      node((0, 0), [*Arquitetura Atual:\ Consulta Acoplada (#c.f_legado~Hz)*], fill: rgb("#FEF2F2"), stroke: rgb("#DC2626"), inset: 6pt, corner-radius: 3pt),
      node((1, 0), [*Referência Desacoplada:\ Recepção Independente HID (#fmt(c.f_hid, digits: 0)~Hz)*], fill: rgb("#ECFDF5"), stroke: rgb("#059669"), inset: 6pt, corner-radius: 3pt),

      node(
        (0, 1),
        align(left)[
          *1. Pedido no jogo ($t = 0$):*\
          Temporizador (#fmt(der.t_legado_ms, digits: 1)~ms) cria tarefa em segundo plano e aguarda liberação do _mutex_ serial.
        ],
        width: 6.9cm,
        fill: rgb("#FFFBEB"),
        inset: 5pt,
      ),
      node(
        (1, 1),
        align(left)[
          *1. Transporte externo (#fmt(c.f_hid, digits: 0)~Hz):*\
          Transmissor envia estado via rádio 2,4~GHz ao receptor USB HID, que atualiza o _kernel_ a cada #fmt(der.t_hid_ms, digits: 0)~ms.
        ],
        width: 6.9cm,
        fill: rgb("#F0FDF4"),
        inset: 5pt,
      ),

      edge(
        (0, 1),
        (0, 2),
        "-|>",
        label-side: center,
        label-fill: white,
        label-sep: 0pt,
        label: align(center)[Ida e volta serial\ (Pedido + Bluetooth + UART + Resposta)],
      ),
      edge(
        (1, 1),
        (1, 2),
        "-|>",
        label-side: center,
        label-fill: white,
        label-sep: 0pt,
        label: align(center)[Entrega ao _driver_ HID do SO\ (sem tarefas na Unreal)],
      ),

      node(
        (0, 2),
        align(left)[
          *2. Chegada da resposta ($t = "RTT"$):*\
          Recepção da resposta após travessia e eventual fragmentação no HC-05, com retorno à `GameThread`.
        ],
        width: 6.9cm,
        fill: rgb("#FEF2F2"),
        inset: 5pt,
      ),
      node(
        (1, 2),
        align(left)[
          *2. Consulta pelo jogo:*\
          No início de cada quadro de RV (#c.f_hmd_90/#c.f_hmd_120~Hz), a Unreal consome a última entrada entregue ao SO.
        ],
        width: 6.9cm,
        fill: rgb("#ECFDF5"),
        inset: 5pt,
      ),

      edge((0, 2), (0, 3), "-|>"),
      edge((1, 2), (1, 3), "-|>"),

      node(
        (0, 3),
        align(left)[
          *Efeito no quadro de RV (#c.f_hmd_90~Hz):*\
          Amostra aguarda o retorno serial ($t_"volta"$) e fica retida até o ciclo seguinte ($T_s = #fmt(der.t_legado_ms, digits: 1) " ms"$). Taxa limitada por $1 / "RTT"$.
        ],
        width: 6.9cm,
        fill: rgb("#FEE2E2"),
        stroke: rgb("#DC2626"),
        inset: 5pt,
      ),
      node(
        (1, 3),
        align(left)[
          *Efeito no quadro de RV (#c.f_hmd_90~Hz):*\
          Janela entre relatórios USB de #fmt(der.t_hid_ms, digits: 1)~ms (média de #fmt(der.t_hid_ret_ms, digits: 1)~ms) + entrega no _host_ ($Delta t_"HID, Win"$).
        ],
        width: 6.9cm,
        fill: rgb("#D1FAE5"),
        stroke: rgb("#059669"),
        inset: 5pt,
      ),
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-paradigmas>

Como a modificação do _hardware_ de comunicação depende de evidências completas no motor gráfico e de decisão conjunta com a coordenação técnica do projeto, a @tab-tradeoffs-enlace compara três alternativas arquiteturais compatíveis com a interface `IFesTransport`, explicitando seus compromissos em desempenho, segurança de dados, portabilidade e impacto invasivo sobre a placa HCFES. Em particular, qualquer alternativa ao enlace atual precisa suportar comunicação bidirecional: além da telemetria de sensores do triciclo para o _host_, o sentido inverso (_downlink_) deve entregar comandos críticos de configuração FES (`FC 0x10`, até #der.fes_cfg_payload_b~B de _payload_), `Start/Stop FES` e `Clear Fault`. No caso da Opção C (ponte `nRF52840`), esse canal reverso pode operar por _Output/Feature Reports_ USB HID encaminhados no enlace ESB como _ACK payload_ (ou janela reversa dedicada), exigindo também especificação formal de persistência e renovação de chaves e _nonces_ (`session_epoch`) após reinicializações caso o Nível 3 venha a ser adotado.

#figure(
  kind: table,
  caption: [Comparação de compromissos técnicos entre alternativas para a camada de comunicação da plataforma V-FES-Cycling],
  [
    #set text(size: 8.5pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.4cm, 1fr, 1fr, 1fr),
      align: (left, left, left, left),
      stroke: stroke-ibge(6),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Critério*], [*Opção A: `HC-05` + Software Otimizado*], [*Opção B: Enlace BLE (GATT / BLE HID)*], [*Opção C: Ponte `nRF52840` (ESB + USB HID)*],

      [Alteração de _hardware_], [Nenhuma; mantém o módulo `HC-05` atual na `UART5`.], [Substituição ou adição de rádio BLE na `UART5` (sem _dongle_ no _host_).], [Adição de módulo `Bridge` na `UART5` e receptor `Dongle` USB no _host_.],
      [Desempenho de transporte], [Satura em \~#fmt(der.sw_sat_mean, digits: 1)~Hz; atraso de #fmt(der.leg_bt_cont_est_ms, digits: 0) a #fmt(der.leg_bt_spaced_ms, digits: 0)~ms e fragmentação bimodal (+12~ms).], [Intervalo de conexão mínimo de 7,5~ms (\~133~Hz teóricos), sujeito à pilha BLE do SO.], [#fmt(der.ponte_hw_ms)~ms medidos em hardware; 1~000~Hz RF/HID (teto físico UART5: 538–768~Hz).],
      [Segurança de dados], [Apenas `CRC16` (Modbus) e pareamento legado; sem autenticação de quadro nem _anti-replay_.], [Criptografia e pareamento nativos da pilha BLE (LE Secure Connections).], [AES-128-CTR + AES-128-CBC-MAC (MIC 64~bits) e contador monotônico _anti-replay_ em hardware.],
      [Portabilidade / _Standalone_], [Limitada: depende de SPP e configuração manual de porta COM; atrito elevado no Meta Quest 3.], [Alta: suporte nativo em Windows, Linux e Android/Meta Quest 3 sem receptor externo.], [Alta em PC (Windows/Linux _plug-and-play_ via HID) e viável via USB-C OTG; pode coexistir com _fallback_ BLE.],
      [Acoplamento na UE5], [Requer _thread_ serial dedicada e gestão de _timeouts_ por plataforma.], [Consumo por eventos BLE ou perfil HID do SO.], [Consumo desacoplado via _driver_ HID (_Vendor-Defined_), sem porta COM.],
      [Risco / Esforço de adoção], [Baixo; aplicável de imediato sobre o sistema atual.], [Médio; exige validação de _jitter_ BLE em Android/Windows.], [Médio a alto; depende de aprovação técnica, ensaios prolongados de RF e validação de $Delta t_"HID, Win"$.],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-tradeoffs-enlace>

== Rastreabilidade entre Requisitos e Frentes Arquiteturais <sec-rastreabilidade>

A @tab-rastreabilidade estabelece o vínculo direto entre cada requisito especificado na @sec-requisitos, as frentes arquiteturais detalhadas nas Seções @sec-frente-ue5[] a @sec-frente-enlace[] e o procedimento de verificação correspondente no plano de validação (@sec-plano-validacao).

#figure(
  kind: table,
  caption: [Matriz de rastreabilidade entre requisitos, frentes arquiteturais e procedimentos de validação],
  [
    #set text(size: 8.5pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.2cm, 3.0cm, 1fr, 3.2cm),
      align: (left, left, left, left),
      stroke: stroke-ibge(7),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Requisitos*], [*Frente Arquitetural*], [*Mecanismo Proposto*], [*Validação (@tab-plano-validacao)*],

      [`RF01`, `RF03`, `RNF01`, `RNF03`], [UE5 (@sec-frente-ue5)], [Separação de `SerialLock`, `MoveTemp`, guarda `bInputReadInFlight` e perfilamento `csvprofile` + FX2LP.], [Concorrência e `FrameTime` na UE5],
      [`RF02`, `RNF02`, `RNF08`], [UE5 / `STM32` (@sec-visao-camadas)], [Preservação do mapa Modbus (`FC 0x04`/`FC 0x10`) e _benchmarks_ automatizados a 24~MHz.], [Controles do Experimento I e $Delta t_"STM32"$],
      [`RF07`, `RNF01`], [UE5 (@sec-frente-ue5)], [Condicionamento temporal com aritmética angular circular (`359°` $arrow.r$ `0°`) e detecção de _staleness_.], [Suavização temporal na UE5],
      [`RF04`, `RF05`, `RNF05`], [`STM32F765` (@sec-frente-stm32)], [Máquina de estados segura (`IDLE`/`ARMED`/`ACTIVE`/`FAULT_SAFE`), _deadman_ local, `IWDG` e `Clear Fault` explícito.], [Segurança clínica local em cargas \~1~k$Omega$],
      [`RNF04`], [`STM32F765` (@sec-frente-stm32)], [Diagnóstico de `HSITRIM` / fonte de _clock_ (`HSI` vs. `HSE`) na `UART5` e instrumentação de $Delta t_"STM32"$.], [Controles do Experimento I e $Delta t_"STM32"$],
      [`RF06`, `RF08`, `RNF07`], [UE5 / Enlace (@sec-frente-ue5 e @sec-frente-enlace)], [Interface abstrata `IFesTransport`, isolamento de `Windows.h` e avaliação de adaptador multiplataforma/BLE/HID.], [Portabilidade e abstração],
      [`RNF02`, `RNF06`], [Enlace (@sec-frente-enlace)], [Comparativo de alternativas (Opções A, B e C), com cifra AES-128-CTR/CBC-MAC e _anti-replay_ no Nível 3.], [Ensaios estendidos de enlace (condicional)],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-rastreabilidade>
