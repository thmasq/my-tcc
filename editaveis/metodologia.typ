#import "../fixos/template.typ": *
#import "@preview/zap:0.6.0"
#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node
#import "dados_experimentos.typ": c, der, fmt, fonte, stroke-ibge

= Metodologia <cap:metodologia>

== Classificação da Pesquisa e Abordagem Metodológica <sec-classificacao-metodo>

Este trabalho caracteriza-se como pesquisa de natureza aplicada, com abordagem predominantemente quantitativa e delineamento experimental e exploratório. A investigação parte de um sistema operacional preexistente, a plataforma V-FES-Cycling @sousa2026, e adota uma condução orientada por medições: nenhuma modificação arquitetural ou de _hardware_ é assumida como obrigatória antes de quantificar a origem dos gargalos e o impacto de cada limitação na experiência em Realidade Virtual (RV) e na segurança operacional.

O processo de desenvolvimento organiza-se em quatro fases encadeadas (@fig-fluxo-metodo), divididas entre as etapas já executadas (Fases 1 e 2, incluindo a prototipagem exploratória inicial) e as etapas planejadas para a continuidade do trabalho (Fases 3 e 4):

1. *Diagnóstico e linha de base:* auditoria estática do código C++ da _Unreal Engine_ 5.4.4, aplicação de _patches_ corretivos para defeitos evidentes de concorrência e medição em bancada do enlace atual (`STM32F765`, `UART5`, `HC-05` e Windows) sem alterar o _firmware_ do triciclo.
2. *Especificação de requisitos e frentes de melhoria:* definição quantitativa de atributos de qualidade de produto de _software_ com base no modelo ISO/IEC 25010 @iso25010_2023 e em princípios de segurança para dispositivos eletromédicos e _software_ médico #cites(<iec60601_1>, <iec60601_2_10>, <iec62304>), seguida pelo desenho de frentes independentes de intervenção nas três camadas do sistema.
3. *Intervenção incremental e medição no motor gráfico:* perfilamento quantitativo dentro da _Unreal Engine_ 5.4.4, implementação das melhorias de _software_ e _firmware_ sem alteração de _hardware_ (desacoplamento de plataforma, suavização temporal e supervisor _deadman_ local no `STM32F765`) e deliberação conjunta com a coordenação técnica do projeto sobre eventual evolução do enlace sem fio.
4. *Validação integrada:* verificação em bancada de cada requisito quantificado, incluindo validação elétrica do estado seguro com carga resistiva (sem paciente), ensaios de estabilidade e avaliação de portabilidade.

#figure(
  kind: image,
  caption: [Fluxo metodológico em quatro fases orientado por evidências, distinguindo etapas executadas e planejadas],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt)
    #diagram(
      spacing: (0.85cm, 0.9cm),
      node-stroke: 0.7pt,
      edge-stroke: 0.75pt,

      node(
        (0, 0),
        align(center)[*Fase 1 (Concluída)*\ Diagnóstico e\ Linha de Base\ #text(size: 7.5pt)[Auditoria UE5 +\ Bancada 24 MHz]],
        name: <f1>,
        width: 3.1cm,
        fill: rgb("#EFF6FF"),
        stroke: rgb("#1D4ED8"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (1, 0),
        align(center)[*Fase 2 (Concluída)*\ Requisitos e\ Arquitetura\ #text(size: 7.5pt)[ISO/IEC 25010 +\ Frentes e PoC]],
        name: <f2>,
        width: 3.1cm,
        fill: rgb("#EFF6FF"),
        stroke: rgb("#1D4ED8"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (2, 0),
        align(center)[*Fase 3 (Planejada)*\ Intervenção\ Incremental\ #text(size: 7.5pt)[Perfilamento UE5,\ _Deadman_ e Port.]],
        name: <f3>,
        width: 3.1cm,
        fill: rgb("#ECFDF5"),
        stroke: rgb("#059669"),
        inset: 5pt,
        corner-radius: 3pt,
      ),
      node(
        (3, 0),
        align(center)[*Fase 4 (Planejada)*\ Validação\ Experimental\ #text(size: 7.5pt)[Carga resistiva,\ UE5 e Relatório]],
        name: <f4>,
        width: 3.1cm,
        fill: rgb("#ECFDF5"),
        stroke: rgb("#059669"),
        inset: 5pt,
        corner-radius: 3pt,
      ),

      edge(<f1>, <f2>, "-|>"),
      edge(<f2>, <f3>, "-|>"),
      edge(<f3>, <f4>, "-|>"),
      edge(
        <f3.south>,
        <f2.south>,
        "..|>",
        bend: 32deg,
        label: [Decisão de enlace orientada por dados],
        label-side: left,
        label-sep: 6pt,
        stroke: rgb("#64748B"),
      ),
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-fluxo-metodo>

== Estratégia de Mensuração e Instrumentação <sec-instrumentacao>

Para separar o efeito de defeitos no _software_ do computador dos limites físicos do enlace de comunicação sem fio, a caracterização experimental foi dividida em duas bancadas com instrumentação direta de hardware. A primeira mede a linha de base da arquitetura operacional atual do triciclo (`STM32F765`, `UART5`, módulo `HC-05` e hospedeiro Windows), mantendo o _firmware_ da placa inalterado. A segunda avalia, em caráter exploratório e comparativo, uma ponte sem fio de referência em Rust baseada em dois microcontroladores Nordic `nRF52840` com entrega por USB HID.

=== Condições comuns de bancada e segurança elétrica

Os dois experimentos empregaram um analisador lógico Cypress EZ-USB FX2LP operando a #fmt(c.f_la_mhz, digits: 1)~MHz (período de amostragem $T_a = #fmt(der.t_la_ns) " ns"$) controlado via `sigrok-cli` @sigrok2026, conectado ao mesmo computador responsável pelos _scripts_ de coleta. Cada bateria de decomposição disparou $n = #fmt(c.n_ensaios, digits: 0)$ eventos, com pausa entre o término de um ciclo e o disparo seguinte sorteada uniformemente entre #fmt(c.pausa_min_ms, digits: 1)~ms e #fmt(c.pausa_max_ms, digits: 1)~ms. Esse espaçamento aleatório evita o travamento de fase com os quadros de #fmt(der.t_hid_ms, digits: 0)~ms do barramento USB e com as janelas periódicas de rádio.

Todos os ensaios foram conduzidos em bancada, sem paciente e com o estágio de potência da eletroestimulação desativado. Como o analisador FX2LP é alimentado pela porta USB do computador de medição, o terra lógico da placa sob teste compartilha referência com o instrumento. Em sessões com o estágio de potência ativo ou em qualquer ensaio clínico, não se devem unir terras entre extremidades sem fio, sendo obrigatória a isolação galvânica da instrumentação de captura conforme os princípios de segurança básica para equipamentos eletromédicos e estimuladores neuromusculares #cites(<iec60601_1>, <iec60601_2_10>).

Nos dois experimentos, os módulos de rádio permaneceram lado a lado na bancada, em linha de visada curta (cenário de melhor relação sinal-ruído), em ambiente interno com redes Wi-Fi em operação. Na ponte exploratória `nRF52840`, o enlace _Enhanced ShockBurst_ (ESB) utilizou o canal #c.esb_canal (#fmt(c.esb_freq_mhz, digits: 0)~MHz), acima dos canais Wi-Fi 1, 6 e 11 e fora dos canais de anúncio _Bluetooth Low Energy_ (BLE) 37, 38 e 39. No sistema atual, o módulo `HC-05` operou como escravo Bluetooth Clássico _Serial Port Profile_ (SPP) pareado ao adaptador Bluetooth interno do computador.

O Experimento I foi executado em Python no Windows 11, avaliando o enlace fora da _Unreal Engine_. O Experimento II foi executado em Linux e utilizou o subsistema `evdev` para registrar os carimbos de chegada dos relatórios HID no _kernel_. Os efeitos dessas diferenças de plataforma e de ponto de injeção sobre a comparação entre sistemas são delimitados na @sec-comparacao-zonas e na @sec-limitacoes-tcc1.

=== Experimento I: instrumentação do sistema atual no Windows <sec-exp1-metodo>

A caracterização do sistema atual sujeita-se a duas restrições práticas: a aplicação de Realidade Virtual executa no Windows sobre o adaptador Bluetooth interno do computador, que não expõe pontos físicos para pontas de prova, e o _firmware_ do `STM32F765` precisa permanecer inalterado durante o levantamento da linha de base.

Para isolar o tempo gasto na placa do tempo consumido pelo enlace sem fio e pela pilha serial do sistema operacional, cada um dos $n = #fmt(c.n_ensaios, digits: 0)$ ciclos de leitura Modbus RTU (`FC 0x04`) #cites(<modbus_app_v11b3>, <modbus_serial_v102>) de #c.mb_regs_prat registradores contíguos (`0x0002` a `0x0004`: ângulo do pedal, cadência e guidão) foi registrado em dois domínios de tempo independentes (@fig-bancada-legada)#footnote[O _script_ de coleta, varredura e decodificação corresponde a `scripts/legacy_latency_bench.py`.]:

1. *No computador Windows (via `QPC`):* o _script_ consulta o contador monotônico `QueryPerformanceCounter` imediatamente antes de enviar os #c.mb_req_bytes~bytes da pergunta `FC 0x04` pela porta serial virtual `COM8` ($t_"tx"$), executa `ser.read(1)` para carimbar a chegada do primeiro byte ($t_"rx, 1ºB"$) e, em seguida, #raw("ser.read(" + str(der.mb_resp_3reg_b - 1) + ")") (configurado com #raw("InterByteTimeoutMs = " + str(c.interbyte_timeout_ms)) e #raw("ResponseTimeoutMs = " + str(c.resp_timeout_ms))) para carimbar a conclusão dos #der.mb_resp_3reg_b~bytes da resposta ($t_"rx, fim"$).
2. *Na placa do triciclo (via FX2LP a #fmt(c.f_la_mhz, digits: 1)~MHz):* o canal `CH0` monitora o pino `PD2` (saída `TXD` do `HC-05`, entrada `UART5_RX` do `STM32F765`) e o canal `CH1` monitora o pino `PB13` (`UART5_TX` do `STM32F765`, entrada `RXD` do `HC-05`).

Na codificação UART `8N1`, o _stop bit_ possui o mesmo nível lógico da linha em repouso. Determinar o término do quadro pela última borda de subida introduziria erro sempre que os bits finais do `CRC16` fossem iguais a `1`. Por essa razão, o decodificador detecta a borda de descida do _start bit_ de cada byte, avança 9,3 tempos de bit (centro do _stop bit_) para buscar o byte seguinte e soma #fmt(c.uart_bits_per_byte, digits: 1) tempos de bit nominais (#fmt(der.uart_byte_us)~µs a #fmt(c.uart_baud, digits: 0)~baud) ao _start bit_ do último byte para determinar o fim do quadro. O intervalo entre _start bits_ consecutivos dentro de um mesmo quadro fornece também o período efetivo de byte e o _baud rate_ real de cada transmissor.

O pareamento por índice entre o $i$-ésimo ciclo no Windows e o $i$-ésimo par físico observado em `CH0`/`CH1` é aceito apenas quando todas as $n = #fmt(c.n_ensaios, digits: 0)$ requisições retornam com `CRC16` válido no Windows e a mesma janela contínua do analisador lógico contabiliza exatamente $n = #fmt(c.n_ensaios, digits: 0)$ pares completos de pergunta e resposta, sem perdas nem disparos espúrios. Satisfeito o critério, subtrai-se do tempo total de ida e volta medido no computador ($t_"rx, fim"^(i) - t_"tx"^(i)$) a duração física total na placa ($t_"CH1, stop"^(i) - t_"CH0, start"^(i)$). Como o primeiro bit chega a `PD2` após $t_"tx"^(i)$ e o último byte é recebido no Windows após deixar `PB13` em $t_"CH1, stop"^(i)$, os dois intervalos não se sobrepõem e a subtração cancela o deslocamento entre os dois relógios, conforme a Equação @eq-pareamento-bt[]:

$
  t_"BT, total"^(i) = underbrace((t_"rx, fim"^(i) - t_"tx"^(i)), "Relógio QPC (Windows)") - underbrace((t_"CH1, stop"^(i) - t_"CH0, start"^(i)), "Relógio 24 MHz (FX2LP)")
$ <eq-pareamento-bt>

#figure(
  kind: image,
  caption: [Ligações da bancada do Experimento I, com o analisador lógico FX2LP conectado ao computador Windows e aos fios UART entre o módulo HC-05 e o microcontrolador STM32F765],
  [
    #zap.circuit(length: 0.86cm, {
      import zap: *
      import zap.cetz.draw: content, line, set-style

      set-style(zap: (
        wire: (stroke: 0.7pt),
        mcu: (fill: rgb("#F8FAFC"), stroke: 0.9pt),
      ))

      mcu(
        "winpc",
        (0, 3.5),
        width: 5.0,
        label: (
          content: align(center)[
            *Host Windows 11*\
            #text(size: 8.5pt)[Porta COM8 + QPC]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`USB 2.0 (sigrok)`], side: "west"),
          (content: text(size: 8.5pt)[`GND`], side: "west"),
          (content: text(size: 8.5pt)[`BT Interno`], side: "east"),
        ),
      )

      mcu(
        "stm32",
        (10.8, 3.5),
        width: 4.0,
        label: (
          content: align(center)[
            *HC-05 + STM32F765*\
            #text(size: 8.5pt)[UART5 #c.uart_baud DMA]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`BT HC-05`], side: "west"),
          (content: text(size: 8.5pt)[`PD2 (UART5_RX)`], side: "west"),
          (content: text(size: 8.5pt)[`PB13 (UART5_TX)`], side: "west"),
          (content: text(size: 8.5pt)[`GND`], side: "east"),
        ),
      )

      line("winpc.pin3", ("winpc.pin3", "-|", (2.65, 0)), (2.65, 4.45), stroke: 0.7pt)
      antenna("ant_pc", (2.65, 4.45), distance: 0.35, number: 3, spacing: 0.22, length: 0.32)

      line("stm32.pin1", ("stm32.pin1", "-|", (8.3, 0)), (8.3, 4.45), stroke: 0.7pt)
      antenna("ant_hc", (8.3, 4.45), distance: 0.35, number: 3, spacing: 0.22, length: 0.32)

      line(
        (3.2, 4.95),
        (7.75, 4.95),
        stroke: (paint: rgb("#DC2626"), thickness: 0.9pt, dash: "dashed"),
        mark: (start: ">", end: ">", scale: 0.65),
      )
      content((5.45, 5.50), align(center)[
        #text(size: 8.0pt, fill: rgb("#B91C1C"))[*Enlace Bluetooth*\ *Clássico SPP*]
      ])

      mcu(
        "fx2",
        (5.2, -1.8),
        width: 4.4,
        label: (
          content: align(center)[
            *Analisador Lógico\ FX2LP*\
            #text(size: 8.5pt)[Amostragem a #fmt(c.f_la_mhz, digits: 0)~MHz]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`USB 2.0`], side: "west"),
          (content: text(size: 8.5pt)[`CH0 (PD2 RX)`], side: "east"),
          (content: text(size: 8.5pt)[`CH1 (PB13 TX)`], side: "east"),
        ),
      )

      line("winpc.pin1", ("winpc.pin1", "-|", (-3.4, 0)), ("fx2.pin1", "-|", (-3.4, 0)), "fx2.pin1", stroke: 0.7pt)
      line("stm32.pin2", ("stm32.pin2", "-|", (7.7, 0)), ("fx2.pin2", "-|", (7.7, 0)), "fx2.pin2", stroke: 0.7pt)
      line("stm32.pin3", ("stm32.pin3", "-|", (8.2, 0)), ("fx2.pin3", "-|", (8.2, 0)), "fx2.pin3", stroke: 0.7pt)

      line("winpc.pin2", ("winpc.pin2", "-|", (-2.9, 0)), stroke: 0.7pt)
      earth("gnd_w", ("winpc.pin2", "-|", (-2.9, 0)), distance: 0.35)
      line("stm32.pin4", ("stm32.pin4", "-|", (13.2, 0)), stroke: 0.7pt)
      earth("gnd_s", ("stm32.pin4", "-|", (13.2, 0)), distance: 0.35)
    })
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-bancada-legada>

A partir dos três carimbos `QPC` no Windows e das bordas amostradas em `CH0` (`PD2`) e `CH1` (`PB13`), o tempo total de ida e volta (`total_rtt_us` $= t_"rx, fim" - t_"tx"$) é decomposto nas métricas descritas a seguir:

1. `uart_req_wire_us` ($t_"CH0, stop" - t_"CH0, start"$): duração física dos #c.mb_req_bytes~bytes da pergunta `FC 0x04` no pino `PD2` (valor nominal de #fmt(der.uart_req_us)~µs a #fmt(c.uart_baud, digits: 0)~baud).
2. `stm32_turnaround_us` ($t_"CH1, start" - t_"CH0, stop"$): intervalo entre o término da pergunta e o primeiro bit da resposta do `STM32F765`, somando a detecção de linha ociosa do DMA (1 caractere, #fmt(der.uart_byte_us)~µs), a espera até o atendimento no laço principal e o cálculo do `CRC16`.
3. `uart_resp_wire_us` ($t_"CH1, stop" - t_"CH1, start"$): duração física da resposta de #der.mb_resp_3reg_b~bytes (#c.mb_regs_prat registradores) no pino `PB13` (valor nominal de #fmt(der.uart_resp_3reg_us)~µs). A soma das três parcelas define o tempo total na placa, `bike_total_us` ($t_"CH1, stop" - t_"CH0, start"$).
4. `bt_total_us` ($"total_rtt_us" - "bike_total_us"$): parcela consumida fora da placa do triciclo (pilha Bluetooth do Windows, enlace aéreo de ida e volta e eventual fragmentação no `HC-05`).
5. *Subdivisão auxiliar e classificação bimodal:* `bt_spp_air_us` ($(t_"rx, 1ºB" - t_"tx") - "bike_total_us"$) estima o trajeto aéreo até a chegada do primeiro byte ao Windows, enquanto `rx_frame_span_us` ($t_"rx, fim" - t_"rx, 1ºB"$) mede a janela entre `ser.read(1)` e #raw("ser.read(" + str(der.mb_resp_3reg_b - 1) + ")"). O limiar de 1~ms separa entregas em bloco único ($< 1 " ms"$) de entregas fragmentadas em dois ou mais pacotes RFCOMM/SPP ($>= 1 " ms"$). Enquanto a separação entre `bike_total_us` e `bt_total_us` é exata, essa subdivisão auxiliar é aproximada: o `HC-05` pode encaminhar o primeiro fragmento RFCOMM antes de o `STM32F765` concluir o #(der.mb_resp_3reg_b)º byte em `PB13`, o que pode subestimar `bt_spp_air_us` em até \~#fmt(der.leg_subest_1b_nom_ms)~ms nominais.
6. *Estimadores de idade na chegada e períodos de byte:* baseados no conceito de idade da informação (_Age of Information_, AoI) #cites(<kaul2012realtime>, <yates2021aoi_survey>), `aoi_arrival_ub_us` ($"total_rtt_us" - "uart_req_wire_us" - "stm32_turnaround_us"$) estabelece o limite superior da idade de transporte da amostra ao chegar ao Windows. Sob a hipótese de enlace aéreo simétrico até o primeiro byte, mantendo a janela de fragmentação integralmente no retorno da resposta, define-se `aoi_arrival_sym_us` $= "uart_resp_wire_us" + "bt_spp_air_us" / 2 + "rx_frame_span_us"$. As métricas `pd2_byte_period_us` e `pb13_byte_period_us` registram o período médio entre _start bits_ consecutivos em cada direção da `UART5`.

Em complemento à decomposição espaçada, foi executado um protocolo de varredura de frequência (`sweep`) em sessão única, sem captura simultânea no FX2LP. O ensaio disparou $n = #c.n_sweep$ consultas serializadas consecutivas por frequência alvo (25, 45, 60, 90, 120 e 200~Hz), com leitura única #raw("ser.read(" + str(der.mb_resp_3reg_b) + ")") configurada com #raw("InterByteTimeoutMs = " + str(c.interbyte_timeout_sweep_ms)) e #raw("ResponseTimeoutMs = " + str(c.resp_timeout_ms)). O objetivo dessa varredura é distinguir a taxa solicitada da taxa efetivamente recebida e localizar o patamar físico de saturação do enlace `HC-05`.

=== Experimento II: instrumentação da ponte exploratória nRF52840 <sec-exp2-metodo>

Para quantificar uma fronteira superior de desempenho para o transporte sem fio e de entrega via USB HID sem modificar a placa operacional do triciclo, foi montada uma segunda bancada com dois microcontroladores Nordic `nRF52840` (@fig-bancada-ponte)#footnote[O _script_ de medição e análise corresponde a `scripts/latency_bench.py`.]. Nessa bancada, o hospedeiro Linux injeta quadros Modbus `FC 0x10` (_Write Multiple Registers_) de #c.mb_fc16_bytes_17~bytes (#c.mb_fc16_payload_bytes~bytes de _payload_ no `ModbusSlaveCodec`) no módulo `Bridge` por meio de uma interface USB CDC auxiliar, representando um relatório de entrada HID. Em um eventual acoplamento ao triciclo, esse fluxo chegaria pela `UART5` do `STM32F765`. O relatório HID entregue pelo módulo `Dongle` é capturado via `evdev`, configurado para carimbar eventos no mesmo relógio `CLOCK_MONOTONIC` usado no instante de envio.

#figure(
  kind: image,
  caption: [Ligações da bancada do Experimento II entre o hospedeiro Linux, os módulos Bridge e Dongle nRF52840 e o analisador lógico FX2LP],
  [
    #zap.circuit(length: 0.88cm, {
      import zap: *
      import zap.cetz.draw: content, line, set-style

      set-style(zap: (
        wire: (stroke: 0.7pt),
        mcu: (fill: rgb("#F8FAFC"), stroke: 0.9pt),
      ))

      mcu(
        "bridge",
        (0, 3.0),
        width: 3.8,
        label: (
          content: align(center)[
            *Bridge nRF52840*\
            #text(size: 8.5pt)[`0x1915:0xEEEF`]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`USB CDC`], side: "west"),
          (content: text(size: 8.5pt)[`GND`], side: "west"),
          (content: text(size: 8.5pt)[`RF 2.4 GHz`], side: "east"),
          (content: text(size: 8.5pt)[`P0.17 (D0)`], side: "east"),
          (content: text(size: 8.5pt)[`P0.20 (D1)`], side: "east"),
          (content: text(size: 8.5pt)[`P0.22 (D2/PPI)`], side: "east"),
          (content: text(size: 8.5pt)[`P0.24 (D3)`], side: "east"),
        ),
      )

      mcu(
        "dongle",
        (10.8, 3.0),
        width: 3.8,
        label: (
          content: align(center)[
            *Dongle nRF52840*\
            #text(size: 8.5pt)[`0x1915:0xEEEE`]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`RF 2.4 GHz`], side: "west"),
          (content: text(size: 8.5pt)[`P0.17 (D7)`], side: "west"),
          (content: text(size: 8.5pt)[`P0.20 (D6)`], side: "west"),
          (content: text(size: 8.5pt)[`P0.22 (D4/PPI)`], side: "west"),
          (content: text(size: 8.5pt)[`P0.24 (D5)`], side: "west"),
          (content: text(size: 8.5pt)[`USB HID`], side: "east"),
          (content: text(size: 8.5pt)[`GND`], side: "east"),
        ),
      )

      wire("bridge.pin3", (2.6, 3.8), (2.6, 4.45))
      antenna("ant_tx", (2.6, 4.45), distance: 0.35, number: 3, spacing: 0.22, length: 0.32)

      wire("dongle.pin1", (8.2, 3.8), (8.2, 4.45))
      antenna("ant_rx", (8.2, 4.45), distance: 0.35, number: 3, spacing: 0.22, length: 0.32)

      line(
        (3.15, 4.95),
        (7.65, 4.95),
        stroke: (paint: rgb("#1D4ED8"), thickness: 0.9pt, dash: "dashed"),
        mark: (start: ">", end: ">", scale: 0.65),
      )
      content((5.4, 5.5), align(center)[
        #text(size: 8.5pt, fill: rgb("#1D4ED8"))[*Enlace ESB 2,4~GHz (Ch. #c.esb_canal)*\ (PTX $arrow.l.r$ PRX + ACK)]
      ])

      mcu(
        "fx2lp",
        (5.4, -1.8),
        width: 4.2,
        label: (
          content: align(center)[
            *Analisador Lógico\ FX2LP*\
            #text(size: 8.5pt)[Amostragem a #fmt(c.f_la_mhz, digits: 0)~MHz]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`CH0 (D0)`], side: "west"),
          (content: text(size: 8.5pt)[`CH1 (D1)`], side: "west"),
          (content: text(size: 8.5pt)[`CH2 (D2)`], side: "west"),
          (content: text(size: 8.5pt)[`CH3 (D3)`], side: "west"),
          (content: text(size: 8.5pt)[`USB 2.0`], side: "west"),
          (content: text(size: 8.5pt)[`CH4 (D7)`], side: "east"),
          (content: text(size: 8.5pt)[`CH5 (D6)`], side: "east"),
          (content: text(size: 8.5pt)[`CH6 (D4)`], side: "east"),
          (content: text(size: 8.5pt)[`CH7 (D5)`], side: "east"),
        ),
      )

      mcu(
        "host",
        (5.4, -6.0),
        width: 5.0,
        label: (
          content: align(center)[
            *Hospedeiro Linux*\
            #text(size: 8.5pt)[Python 3.14 / `CLOCK_MONOTONIC`]
          ],
          anchor: "north",
        ),
        pins: (
          (content: text(size: 8.5pt)[`sigrok-cli`], side: "west"),
          (content: text(size: 8.5pt)[`CDC TX`], side: "west"),
          (content: text(size: 8.5pt)[`HID RX (evdev)`], side: "east"),
        ),
      )

      wire("bridge.pin7", (2.15, 2.2), (2.15, -2.2), "fx2lp.pin4")
      wire("bridge.pin6", (2.50, 2.6), (2.50, -1.8), "fx2lp.pin3")
      wire("bridge.pin5", (2.85, 3.0), (2.85, -1.4), "fx2lp.pin2")
      wire("bridge.pin4", (3.20, 3.4), (3.20, -1.0), "fx2lp.pin1")

      wire("dongle.pin5", (8.65, 2.2), (8.65, -2.2), "fx2lp.pin9")
      wire("dongle.pin4", (8.30, 2.6), (8.30, -1.8), "fx2lp.pin8")
      wire("dongle.pin3", (7.95, 3.0), (7.95, -1.4), "fx2lp.pin7")
      wire("dongle.pin2", (7.60, 3.4), (7.60, -1.0), "fx2lp.pin6")

      wire("bridge.pin2", (-2.25, 3.4))
      earth("gnd_b", (-2.25, 3.4), distance: 0.35)
      wire("dongle.pin7", (13.05, 3.4))
      earth("gnd_d", (13.05, 3.4), distance: 0.35)

      wire("bridge.pin1", (-2.75, 3.8), (-2.75, -6.2), "host.pin2")
      content((-2.85, -0.6), angle: 90deg, anchor: "south", text(size: 8.5pt)[`/dev/ttyACM1` (estímulo USB CDC)])

      wire("fx2lp.pin5", (1.0, -2.6), (1.0, -5.8), "host.pin1")
      content((0.90, -3.9), angle: 90deg, anchor: "south", text(size: 8.5pt)[USB Bulk #fmt(c.f_la_mhz, digits: 0)~MHz])

      wire("dongle.pin6", (13.55, 3.8), (13.55, -5.8), "host.pin3")
      content((13.65, -0.6), angle: -90deg, anchor: "south", text(size: 8.5pt)[`/dev/input/event25` (USB HID)])
    })
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-bancada-ponte>

Os pinos que delimitam o início e o fim dos pacotes no ar (`D2` no `Bridge` e `D4` no `Dongle`) são acionados diretamente pelo periférico `RADIO` por meio de canais `PPI` e `GPIOTE` do `nRF52840` @nordic2023, evitando acréscimo de latência de CPU nas rotinas críticas de rádio. No `Dongle`, o pino `D7` sobe antes da escrita no _endpoint_ USB HID e desce na rotina de interrupção que confirma a transação `IN`/`DATA`/`ACK` (Tabela 8-1) do controlador `USBD` #cite(<usb2000>, supplement: [p. 196]). A @tab-canais-la resume o mapeamento dos oito canais monitorados.

#figure(
  kind: table,
  caption: [Mapeamento dos canais do analisador lógico FX2LP conectados aos módulos nRF52840 no Experimento II],
  [
    #set text(size: 9.0pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (1.5cm, 1.4cm, 1.8cm, 2.4cm, 1fr, 2.5cm),
      align: (center, center, center, left, left, left),
      stroke: 0.5pt,
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Placa*],
      [*Pino*],
      [*Canal (FX2LP)*],
      [*Símbolo*],
      [*Intervalo Medido (Subida $->$ Descida)*],
      [*Acionamento*],

      [Bridge], [`P0.17`], [`CH0`], [`CH_D0` (bit 0)], [Recepção USB CDC até atualização do relatório no roteador], [GPIO via CPU],
      [Bridge], [`P0.20`], [`CH1`], [`CH_D1` (bit 1)], [Cifra AES-128-CTR e autenticação CBC-MAC até `TASKS_TXEN`], [GPIO via CPU],
      [Bridge], [`P0.22`], [`CH2`], [`CH_D2` (bit 2)], [`RADIO.EVENTS_READY` até `RADIO.EVENTS_END`], [`GPIOTE` + `PPI`],
      [Bridge], [`P0.24`], [`CH3`], [`CH_D3` (bit 3)], [_Timeslot_ bloqueado/cancelado pelo BLE até próximo início], [GPIO via CPU],
      [Dongle], [`P0.17`], [`CH4`], [`CH_D7` (bit 4)], [Chamada de escrita HID até confirmação `EPDATASTATUS` na USB], [GPIO + ISR USB],
      [Dongle], [`P0.20`], [`CH5`], [`CH_D6` (bit 5)], [Despertar da tarefa receptora até despertar da tarefa USB HID], [GPIO via CPU],
      [Dongle], [`P0.22`], [`CH6`], [`CH_D4` (bit 6)], [`RADIO.EVENTS_ADDRESS` até `RADIO.EVENTS_END` (RX e ACK)], [`GPIOTE` + `PPI`],
      [Dongle], [`P0.24`], [`CH7`], [`CH_D5` (bit 7)], [Entrada na ISR de rádio P0 até sinalização do _waker_], [GPIO via CPU],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-canais-la>

Combinando os carimbos `CLOCK_MONOTONIC` do Linux com as bordas registradas de `D0` a `D7` no FX2LP, o atraso ponta a ponta é decomposto em três níveis:

1. *Métricas de topo no hospedeiro e em hardware:* `total_e2e_us` ($t_"rx, user" - t_"tx"$) mede a latência ponta a ponta em espaço de usuário; `os_rx_sched_us` ($t_"rx, user" - t_"rx, kernel"$) mede o escalonamento entre o carimbo de interrupção `evdev` no _kernel_ e a leitura no _script_; `hw_total_us` ($t_"D7↓" - t_"D0↑"$) mede a travessia física completa pelos dois `nRF52840`; e `host_usb_tx_rx_irq_us` é obtida por resíduo ($t_"rx, kernel" - t_"tx" - "hw_total_us"$), agregando o envio USB CDC do hospedeiro ao `Bridge` e eventuais deslocamentos de fronteira entre a interrupção USB no controlador do PC e a descida do pino `D7` no `Dongle`.
2. *Subetapas internas em hardware (Bridge e rádio):* `bridge_fw_us` (largura de `D0`), `mpsl_wait_all_us` (`D0↓` $arrow.r$ `D1↑`, segregada em `mpsl_wait_unblocked_us` e `mpsl_wait_blocked_us` segundo a ocorrência de preempção em `D3`), `bridge_crypto_us` (largura de `D1`), `radio_ramp_us` (`D1↓` $arrow.r$ `D2↑`), `radio_air_tx_us` (largura de `D2`) e `air_sync_err_us` (`D2↓` $arrow.r$ `D4↓`).
3. *Subetapas internas em hardware (Dongle e USB HID):* `dongle_isr_entry_us` (`D4↓` $arrow.r$ `D5↑`), `dongle_isr_work_us` (largura de `D5`), `dongle_ack_turnaround_us` (intervalo entre o término da recepção e o fim do pulso de ACK em `D4`), `dongle_thread_wakeup_us` (`D5↓` $arrow.r$ `D6↑`), `dongle_signal_handoff_us` (largura de `D6`) e `dongle_usb_hid_sof_us` (largura de `D7`, correspondente à espera pelo quadro USB _Full-Speed_ de #fmt(der.t_hid_ms, digits: 0)~ms até `EPDATASTATUS`).

Como verificação de consistência interna no analisador lógico, confronta-se `hw_total_us` com a soma das onze subetapas sequenciais entre `D0↑` e `D7↓` (o resíduo corresponde ao trecho não instrumentado entre `D6↓` e `D7↑`) e verifica-se a razão de 2:1 entre o total de pulsos de rádio em `D4` (recepção e ACK) e o total de interrupções em `D5` ao longo de toda a captura.

=== Instrumentação planejada para o motor gráfico e validação de segurança <sec-inst-planejada>

Para fechar os segmentos ainda não medidos da cadeia completa até o HMD e validar mecanismos de segurança operacional nas etapas planejadas, o protocolo experimental prevê três extensões de medição:

1. *Perfilamento dentro da _Unreal Engine_ 5.4.4:* execução controlada de sessões padronizadas em três configurações (cliente Modbus isolado em Python, aplicação original @sousa2026 e aplicação com o _patch_ corretivo e estratégias de suavização temporal). A coleta empregará o comando nativo `csvprofile` para registrar `FrameTime` e `GameThreadTime`, simultaneamente à monitoração de `PD2` (`CH0`) pelo FX2LP para aferir o intervalo real entre quadros `FC 0x04`, o atraso introduzido por escritas esporádicas `FC 0x10` (até #der.fes_cfg_payload_b~B de _payload_) e o erro angular de interpolação frente à predição circular a \~#c.f_legado~Hz.
2. *Caracterização de atrasos residuais ($Delta t_"STM32"$ e $Delta t_"HID, Win"$):* instrumentação de um pino GPIO livre no `STM32F765` para medir o período do laço `FesCyclingLoop` e o atraso de grupo da média móvel de 10 amostras do ADC do guidão; e medição da latência de entrega da pilha HID no Windows para relatórios _Vendor-Defined_, caso a interface HID integre a avaliação comparativa na etapa seguinte.
3. *Bancada de segurança clínica operacional (sem paciente):* validação do supervisor _deadman_ local no `STM32F765` com os #c.fes_canais_fisicos canais de estimulação conectados exclusivamente a cargas resistivas de referência (\~1~k$Omega$, reproduzindo o método de bancada de #citeonline(<sousa2026>)). Por meio de osciloscópio com referência eletricamente isolada, medir-se-á o intervalo entre a interrupção forçada do enlace (ou travamento simulado do computador) e a anulação efetiva da corrente nas saídas, bem como a retenção do estado inibido até confirmação explícita do operador.

== Levantamento e Priorização de Requisitos <sec-requisitos>

Os requisitos foram organizados segundo a priorização MoSCoW (_Must have_, _Should have_, _Could have_ e _Won't have_) e classificados em Requisitos Funcionais (`RF`, @tab-req-func) e Requisitos Não Funcionais de qualidade (`RNF`, @tab-req-nfunc), alinhados ao modelo ISO/IEC 25010 @iso25010_2023 e às normas de segurança aplicáveis #cites(<iec60601_1>, <iec60601_2_10>, <iec62304>). Todos os requisitos obrigatórios (`Must`) e desejáveis (`Should`) são formulados de modo independente de _hardware_ específico de rádio, garantindo aderência às restrições do projeto.

#figure(
  kind: table,
  caption: [Requisitos funcionais do sistema de integração, diagnóstico e segurança operacional],
  [
    #set text(size: 8.6pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (1.2cm, 1fr, 2.3cm, 1.4cm),
      align: (center, left, left, center),
      stroke: stroke-ibge(8),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*ID*], [*Descrição do Requisito Funcional*], [*Camada*], [*MoSCoW*],

      [`RF01`], [Desacoplar a comunicação serial da `GameThread` da _Unreal Engine_ 5.4.4, eliminando bloqueio por _mutex_, empilhamento de tarefas e disparos prematuros de eventos.], [UE5], [Must],
      [`RF02`], [Preservar integralmente a leitura de telemetria (`FC 0x04`: ângulo do pedal, cadência e guidão) e a escrita de parâmetros FES (`FC 0x10`) compatíveis com o mapa Modbus da placa HCFES @sousa2026.], [UE5 / `STM32`], [Must],
      [`RF03`], [Instrumentar a _Unreal Engine_ 5.4.4 para coletar `FrameTime`, taxa de telemetria consumida pelo avatar e impacto de escritas `FC 0x10` em ensaios comparativos reproduzíveis.], [UE5], [Must],
      [`RF04`], [Implementar no `STM32F765` uma máquina de estados segura com supervisor _deadman_ local capaz de inibir os #c.fes_canais_fisicos canais físicos (#c.fes_saidas saídas) em perda de enlace ou travamento do _host_.], [`STM32`], [Must],
      [`RF05`], [Exigir confirmação explícita do operador para reabilitação da estimulação após qualquer transição para estado de falha segura (`FAULT_SAFE`), proibindo religamento automático.], [`STM32` / UE5], [Must],
      [`RF06`], [Abstrair a camada de transporte na _Unreal Engine_ 5.4.4 por meio de interface C++ desacoplada de `Windows.h` e da seleção manual de porta COM, suportando múltiplos _backends_ de comunicação.], [UE5 / Enlace], [Should],
      [`RF07`], [Implementar e avaliar suavização temporal com aritmética circular (`359°` $arrow.r$ `0°`) e detecção de expiração de amostra (_staleness_) para animação do avatar e direção do guidão.], [UE5], [Should],
      [`RF08`], [Avaliar a portabilidade da camada de comunicação abstraída para ambiente multiplataforma ou capacete _standalone_ (ex.: Meta Quest 3 via BLE ou USB HID), caso aprovada a evolução do enlace.], [UE5 / Enlace], [Could],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-req-func>

#figure(
  kind: table,
  caption: [Requisitos não funcionais quantificados segundo atributos de qualidade ISO/IEC 25010 e segurança operacional],
  [
    #set text(size: 8.5pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (1.2cm, 2.4cm, 1fr, 1.4cm),
      align: (center, left, left, center),
      stroke: stroke-ibge(8),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*ID*], [*Dimensão*], [*Critério Quantitativo Verificável*], [*MoSCoW*],

      [`RNF01`], [Desempenho (UE5)], [Manter o `FrameTime` da _Unreal Engine_ em `p95` $< "11,11"$~ms (compatível com 90~Hz) e zero bloqueios da `GameThread` por espera de E/S durante sessões contínuas de 15~min.], [Must],
      [`RNF02`], [Desempenho (Enlace)], [Caracterizar a idade da informação (AoI) ponta a ponta com resolução temporal $< 1$~µs em hardware (FX2LP a 24~MHz) e avaliar alternativas capazes de manter a latência de transporte $< "5,0"$~ms quando aplicável.], [Must],
      [`RNF03`], [Confiabilidade], [Garantir 0% de empilhamento não controlado de tarefas assíncronas e 0% de corrupção silenciosa de quadros (rejeição integral de erros de `CRC16` ou `MIC`) em baterias de $n >= 1 thin 000$ transações.], [Must],
      [`RNF04`], [Confiabilidade (Clock)], [Diagnosticar e, quando viável no _firmware_, reduzir o erro de _baud rate_ da `UART5` do `STM32F765` de $+"2,44%"$ para dentro da faixa de $plus.minus "1,0%"$, preservando margem de recepção UART @stm32f76x_rm0410.], [Should],
      [`RNF05`], [Segurança Clínica], [Garantir tempo máximo de corte das saídas de estimulação $< 500$~ms após interrupção do enlace ou falha de _heartbeat_, validado em 100% de $n >= 20$ injeções de falha sobre carga resistiva de \~1~k$Omega$, sem paciente.], [Must],
      [`RNF06`], [Segurança de Dados], [Para qualquer alternativa de enlace moderno avaliada no Nível 3, exigir cifra autenticada de carga útil (ex.: AES-128-CTR + CBC-MAC) e rejeição de 100% de quadros retransmitidos fora de janela (_anti-replay_).], [Should],
      [`RNF07`], [Portabilidade], [Manter o código de lógica de jogo e controle de interface na UE5 livre de chamadas diretas a `Windows.h`, isolando dependências de sistema operacional em adaptadores de transporte substituíveis.], [Should],
      [`RNF08`], [Manutenibilidade], [Garantir compilação sem erros, modularidade por camadas e scripts de _benchmark_ reproduzíveis que gerem tabelas e estatísticas diretamente dos vetores brutos coletados.], [Must],
    )
    #fonte([Elaborado pelo autor (2026), com dimensões derivadas de #citeonline(<iso25010_2023>).])
  ],
) <tab-req-nfunc>

Pelo critério _Won't have_ (explicitamente fora do escopo deste trabalho), ficam excluídos: ensaios clínicos ou testes com voluntários humanos; alterações eletrônicas no estágio de potência da placa HCFES ou modificações mecânicas no triciclo e no rolo passivo; criação de novos cenários ou mecânicas de gamificação na UE5; e implementação de algoritmos de controle fisiológico em malha fechada (PID ou _Fuzzy_) no _firmware_ da placa.

== Materiais, Ferramentas e Ambiente Experimental <sec-materiais>

A @tab-materiais lista o _hardware_, a instrumentação de medição e as ferramentas de _software_ já empregados nos experimentos iniciais e previstos para as etapas subsequentes de validação.

#figure(
  kind: table,
  caption: [Materiais, instrumentação de medição e ferramentas de _software_ do projeto],
  [
    #set text(size: 8.6pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (3.2cm, 4.3cm, 1fr),
      align: (left, left, left),
      stroke: stroke-ibge(10),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Categoria*], [*Item*], [*Papel no Trabalho*],

      [Hardware V-FES], [Placa HCFES (`STM32F765VGTx`)], [Controlador embarcado de estimulação (4 canais físicos, 8 saídas), leitura de encoder/Hall e escravo Modbus RTU @sousa2026.],
      [Hardware V-FES], [Módulo Bluetooth `HC-05`], [Enlace sem fio operacional atual (Bluetooth Clássico SPP a 115~200~baud na `UART5`).],
      [Hardware V-FES], [Estação PC Windows 11 + HMD], [Execução do _exergame_ na _Unreal Engine_ 5.4.4 e hospedeiro de linha de base do Experimento I.],
      [Instrumentação], [Analisador lógico Cypress FX2LP], [Captura digital de até 8 canais a 24,0~MHz ($T_a = "41,67"$~ns) para decomposição de latências em _hardware_.],
      [Instrumentação], [Osciloscópio isolado + cargas \~1~k$Omega$], [Validação elétrica em bancada do tempo de corte do supervisor _deadman_ nas etapas planejadas, sem paciente.],
      [Protótipo exploratório], [Dois módulos Nordic `nRF52840`], [Bancada comparativa do Experimento II (ESB 2~Mbps, AES-128, USB HID a 1~000~Hz) @nordic2023.],
      [_Software_ (RV)], [_Unreal Engine_ 5.4.4 (C++ / Blueprints)], [Motor gráfico do _exergame_, auditoria de concorrência, abstração de transporte e perfilamento (`csvprofile`).],
      [_Software_ (FES)], [`STM32CubeIDE` / HAL STM32], [Manutenção do _firmware_ do `STM32F765`, diagnóstico do `HSI`, instrumentação de $Delta t_"STM32"$ e supervisor _deadman_.],
      [_Software_ (Coleta)], [Python 3, `pyserial`, `evdev`, `sigrok-cli`], [Automação dos _benchmarks_, captura a 24~MHz @sigrok2026, decodificação UART e análise estatística.],
      [_Software_ (Ponte)], [Rust (`no_std`), Embassy, `nrf-mpsl`/`nrf-sdc`], [_Firmwares_ exploratórios `bridge-fw` e `dongle-fw` do Experimento II #cites(<embassy_nrf2026>, <embassy_usb2026>, <nordic_mpsl2026>, <nordic_sdc2026>).],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-materiais>

== Plano de Validação e Métricas-Alvo <sec-plano-validacao>

A @tab-plano-validacao consolida os procedimentos experimentais e os critérios objetivos que definirão o atendimento de cada requisito ao término das atividades planejadas.

#figure(
  kind: table,
  caption: [Plano de validação experimental e métricas-alvo para a continuidade do trabalho],
  [
    #set text(size: 8.5pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.6cm, 2.0cm, 1fr, 3.5cm),
      align: (left, center, left, left),
      stroke: stroke-ibge(6),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Frente de Teste*], [*Requisitos*], [*Procedimento Experimental*], [*Critério de Aceitação*],

      [Concorrência e _FrameTime_ na UE5], [`RF01`, `RF03`, `RNF01`, `RNF03`], [Sessões padronizadas comparando UE5 original, UE5 com _patch_ e cliente isolado, coletando `csvprofile` e pulsos em `PD2` (FX2LP), incluindo rajadas `FC 0x10` (96~B).], [`FrameTime` `p95` $< "11,11"$~ms; 0 bloqueios de `GameThread` por E/S; 0 empilhamento de tarefas.],
      [Controles do Experimento I e $Delta t_"STM32"$], [`RF02`, `RNF02`, `RNF03`, `RNF04`, `RNF08`], [Repetição do enlace `HC-05` com `--no-sigrok`, ritmo contínuo a 45~Hz, _timeout_ de 200~ms e registro de fragmentos; medição do laço `FesCyclingLoop` e do filtro do guidão via GPIO.], [Separar efeito do observador; 0 erros silenciosos de `CRC16`; quantificar $Delta t_"STM32"$ e erro de _baud rate_; tabelas reproduzíveis dos vetores brutos.],
      [Suavização temporal na UE5], [`RF07`, `RNF01`], [Comparação em bancada de interpolação linear vs. predição circular (`359°` $arrow.r$ `0°`) sob cadências de 25 a 55~RPM e inversão brusca de direção do guidão.], [Eliminação de saltos em cruzamento de zero e quantificação do erro de rastreamento vs. atraso.],
      [Segurança clínica local (`STM32`)], [`RF04`, `RF05`, `RNF05`], [Injeção de $n >= 20$ falhas (desconexão física/RF, pausa forçada do processo do _host_ e quadro malformado) com saídas FES sobre cargas resistivas de \~1~k$Omega$, sem paciente.], [Corte físico em 100% das falhas em $< 500$~ms; 0 religamentos automáticos sem reabilitação explícita.],
      [Portabilidade e abstração], [`RF06`, `RF08`, `RNF07`], [Verificação estática de ausência de `Windows.h` fora do adaptador serial e compilação/execução de teste com _backend_ alternativo (ex.: HID ou BLE).], [Compilação limpa desacoplada e troca de transporte sem alteração nos Blueprints/lógica de jogo.],
      [Ensaios estendidos de enlace (condicional)], [`RNF02`, `RNF06`], [Caso o Nível 3 seja selecionado: operação prolongada sob interferência 2,4~GHz, teste de rejeição _anti-replay_ e medição de $Delta t_"HID, Win"$ com descritor _Vendor-Defined_.], [Rejeição de 100% de pacotes adulterados/repetidos; latência de transporte $< "5,0"$~ms e medição completa de `p99`/máx.],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-plano-validacao>

== Cronograma de Execução <sec-cronograma>

O cronograma planejado para os cinco meses restantes de desenvolvimento (@tab-cronograma) respeita a precedência técnica da estratégia orientada por medições: conclui primeiro os controles experimentais e a medição de $Delta t_"STM32"$ (Mês 1) em conjunto com o perfilamento dentro da _Unreal Engine_ (Meses 1 e 2), executa as melhorias independentes de troca de _hardware_ nos Meses 2 e 3 (supervisor _deadman_, diagnóstico de _clock_, abstração de transporte e suavização temporal), posiciona a validação em bancada do estado seguro e a decisão sobre o Nível 3 no Mês 3, e reserva os Meses 4 e 5 para a frente condicional de enlace/portabilidade, validação integrada, consolidação estatística, escrita final e defesa.

#figure(
  kind: table,
  caption: [Cronograma de atividades planejado para os cinco meses restantes de execução do trabalho],
  [
    #set text(size: 8.8pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (1fr, 1.3cm, 1.3cm, 1.3cm, 1.3cm, 1.3cm),
      align: (left, center, center, center, center, center),
      stroke: stroke-ibge(9),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Atividade*], [*Mês 1*], [*Mês 2*], [*Mês 3*], [*Mês 4*], [*Mês 5*],

      [Controles do Experimento I (`--no-sigrok`, 45~Hz contínuos, 200~ms) e medição de $Delta t_"STM32"$], [X], [], [], [], [],
      [Perfilamento quantitativo na _Unreal Engine_ 5.4.4 (`csvprofile` + FX2LP em `PD2`)], [X], [X], [], [], [],
      [Investigação do desvio de _clock_ HSI e implementação do supervisor _deadman_ no `STM32F765`], [], [X], [X], [], [],
      [Validação elétrica em bancada (cargas \~1~k$Omega$, sem paciente) do estado seguro `FAULT_SAFE`], [], [], [X], [], [],
      [Refatoração da abstração de transporte (remoção de `Windows.h`) e suavização circular na UE5], [], [X], [X], [], [],
      [Deliberação técnica baseada em dados (manutenção do `HC-05`, BLE ou ponte HID)], [], [], [X], [], [],
      [Execução da frente condicional de portabilidade/enlace ($Delta t_"HID, Win"$ ou testes BLE/RF)], [], [], [], [X], [],
      [Validação integrada do plano de testes e consolidação estatística final], [], [], [], [X], [X],
      [Redação final da monografia, revisão com orientação e defesa perante banca], [], [], [], [X], [X],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-cronograma>
