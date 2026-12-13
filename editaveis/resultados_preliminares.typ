#import "../fixos/template.typ": *
#import "@preview/zap:0.6.0"
#import "@preview/fletcher:0.5.8" as fletcher: diagram, edge, node
#import "dados_experimentos.typ": (
  c, captura, der, fmt, fmt-ic, fmt-opt, fmt-signed, fonte, ic95, leg, leg_hist,
  ponte, stroke-ibge, sweep, sweep-at, sweep-sat,
)

= Resultados Preliminares e Próximos Passos <cap:resultados>

Este capítulo apresenta os resultados obtidos na primeira etapa do trabalho, estruturados em três frentes: a auditoria e correção de defeitos de concorrência no cliente serial da _Unreal Engine_ 5.4.4, o diagnóstico experimental em bancada do enlace Bluetooth atual da plataforma V-FES-Cycling e um estudo exploratório com uma ponte sem fio baseada em `nRF52840` utilizada como referência comparativa de desempenho. A partir dessas medições, delineia-se uma estratégia incremental de intervenção orientada por evidências e delimitam-se as limitações e as atividades planejadas para a continuidade deste trabalho.

== Auditoria e Correção de Concorrência no Componente Serial da Unreal Engine 5 <sec-auditoria-ue5>

Na dissertação original da plataforma V-FES-Cycling, #citeonline(<sousa2026>) relatou atrasos visuais e travamentos ocasionais durante a execução do _exergame_ na _Unreal Engine_ 5.4.4. Antes de atribuir esse comportamento exclusivamente ao enlace Bluetooth `HC-05`, realizou-se uma auditoria do componente C++ responsável pelo mestre Modbus RTU no projeto do jogo#footnote[Arquivo `Source/Exergame/ModbusRTUMasterComponent.cpp` do repositório do _exergame_.].

A inspeção do código revelou seis defeitos de concorrência, sincronização e configuração de _timeouts_ diretamente compatíveis com os travamentos de interface e os saltos de animação observados:

1. *Inversão de bloqueio na _thread_ principal (`GameThread`):* as rotinas de leitura despachavam a transação serial para uma _thread_ de segundo plano que mantinha o _mutex_ `ModbusCriticalSection` adquirido durante toda a escrita e leitura na porta COM. Ao concluir, a _thread_ agendava o retorno na `GameThread`, que tentava adquirir o mesmo _mutex_. Como o temporizador de #c.f_legado~Hz continuava disparando novas tarefas, outra _thread_ de segundo plano podia obter o _mutex_ antes e bloquear a `GameThread` enquanto a porta serial aguardava resposta.
2. *Acesso concorrente às estruturas expostas ao Blueprint:* a função `ParseReadResponse` executava na _thread_ de segundo plano e escrevia diretamente em `LastReadContext`, `InputRegisters` e `HoldingRegisters` antes do retorno à `GameThread`.
3. *Empilhamento ilimitado de tarefas a #c.f_legado~Hz:* o temporizador enfileirava uma nova tarefa a cada #fmt(der.t_legado_ms)~ms sem verificar se a leitura anterior havia concluído. Qualquer atraso adicional no enlace Bluetooth acumulava tarefas bloqueadas no _pool_ de _threads_ do motor gráfico.
4. *Disparo prematuro do evento de telemetria:* o _delegate_ `OnInputRegisterRead.Broadcast()` era invocado na `GameThread` imediatamente após o enfileiramento da tarefa assíncrona, antes de a requisição ser transmitida pela porta serial.
5. *Truncamento de `COMMTIMEOUTS` e pausa artificial no laço de leitura:* em `OpenSerialPort`, o código atribuía `0.01` ao campo inteiro `DWORD ReadIntervalTimeout`, truncado para zero pelo compilador, o que desativava a detecção de fim de pacote por silêncio entre bytes. O código configurava ainda `ReadTotalTimeoutConstant = 1` (1~ms) e executava `FPlatformProcess::Sleep(0.001f)` a cada iteração do laço em `SendRequest`.
6. *Bloqueio na segunda chamada de `ReadFile`:* em `SendRequest`, o laço `while (true)` lia blocos de 64~bytes até obter `BytesRead == 0`. Na API serial do Windows, `ReadIntervalTimeout` passa a contar somente após a chegada do primeiro byte da chamada. A primeira invocação retornava os #der.mb_resp_2reg_b a #der.mb_resp_13reg_b~bytes da resposta e a segunda, com o _buffer_ vazio, permanecia bloqueada até a expiração de `ReadTotalTimeoutConstant`. Essa interação explica a redução prévia dessa constante de #c.resp_timeout_ms~ms para 1~ms no código herdado.

Um _patch_ corretivo foi implementado e aplicado antes da etapa comparativa em bancada. O _mutex_ (`SerialLock`, encapsulado em `TSharedRef<FSerialPortState>`) foi restrito à proteção do _handle_ da porta serial nas _threads_ de segundo plano. Essas _threads_ passaram a extrair os registradores em um vetor local (`ExtractReadRegisters`) e a transferi-lo via `MoveTemp` para a `GameThread`, onde ocorrem a atualização de `InputRegisters` e `HoldingRegisters` e o disparo de `OnInputRegisterRead.Broadcast()`, sem disputa de bloqueio. Uma _flag_ atômica (`bInputReadInFlight`) descarta disparos sobrepostos do temporizador, o fechamento da porta passou a utilizar `CancelIoEx`, e `SendRequestInternal` executa `PurgeComm(..., PURGE_RXCLEAR)` antes da escrita e efetua a leitura sem `Sleep(0.001f)`, com _timeouts_ inteiros (#raw("InterByteTimeoutMs = " + str(c.interbyte_timeout_ms)) e #raw("ResponseTimeoutMs = " + str(c.resp_timeout_ms))).

Em teste qualitativo na _Unreal Engine_ conduzido em conjunto com o autor original da plataforma @sousa2026, o _patch_ eliminou os picos visíveis de latência e os saltos bruscos na posição das pernas do avatar. Conclui-se que a parcela mais perceptível dos engasgos relatados tinha origem no _software_ de comunicação do computador. A quantificação objetiva do impacto em `FrameTime` dentro do motor gráfico permanece entre as atividades planejadas para a continuidade do trabalho; os experimentos a seguir medem o atraso remanescente imposto pelo enlace sem fio após essa correção.

== Diagnóstico Experimental do Sistema Atual (Experimento I) <sec-res-exp1>

Seguindo a instrumentação descrita na @sec-exp1-metodo, realizou-se a leitura periódica de #c.mb_regs_prat registradores (`0x0002` a `0x0004`: ângulo do pedal, cadência e direção do guidão, totalizando #der.mb_resp_3reg_b~bytes de resposta) no sistema operacional atual (`STM32F765`, `UART5`, `HC-05` e Windows 11). O analisador lógico FX2LP registrou #fmt(captura.leg_amostras, digits: 0) amostras ao longo de #fmt(der.leg_dur_s)~s a #fmt(c.f_la_mhz, digits: 1)~MHz. O critério estrito de pareamento foi satisfeito: todas as #fmt(leg.total_rtt.n, digits: 0) transações Modbus completaram com `CRC16` válido no Windows e a captura registrou exatamente #fmt(leg.bike_total.n, digits: 0) pares completos de pergunta em `PD2` (`CH0`) e resposta em `PB13` (`CH1`), sem perdas nem expiração de `COMMTIMEOUTS`.

A @tab-legado consolida a decomposição estatística dos #fmt(leg.total_rtt.n, digits: 0) ciclos em microssegundos, separando entregas em bloco único ($t_"rx, span" < 1 " ms"$, $n = #leg.rx_frame_span_1b.n$) das entregas fragmentadas ($t_"rx, span" >= 1 " ms"$, $n = #leg.rx_frame_span_2b.n$), além dos períodos de byte nas duas direções da `UART5` e dos estimadores de idade na chegada. A @fig-seq-legado resume o encadeamento temporal e as médias aferidas em cada estágio. Por construção, as três parcelas na placa somam `bike_total_us` ($#fmt(leg.uart_req_wire.mean) thin mu"s" + #fmt(leg.stm32_turnaround.mean) thin mu"s" + #fmt(leg.uart_resp_wire.mean) thin mu"s" = #fmt(der.leg_bike_soma_us / 1000.0) " ms"$), e `bike_total_us` mais `bt_total_us` ($#fmt(der.leg_bike_ms) " ms" + #fmt(der.leg_bt_spaced_ms) " ms" = #fmt(der.leg_rtt_soma_us / 1000.0) " ms"$) fecham `total_rtt_us`.

#let leg-rows = (
  leg.total_rtt,
  leg.total_rtt_1b,
  leg.total_rtt_2b,
  leg.bt_total,
  leg.bt_spp_air,
  leg.rx_frame_span,
  (
    ..leg.rx_frame_span_1b,
    label: [`rx_frame_span_us` (1 bloco, #fmt(der.leg_1b_pct, digits: 1)%)],
  ),
  (
    ..leg.rx_frame_span_2b,
    label: [`rx_frame_span_us` ($>= 2$ blocos, #fmt(der.leg_2b_pct, digits: 1)%)],
  ),
  leg.uart_req_wire,
  leg.stm32_turnaround,
  leg.uart_resp_wire,
  leg.bike_total,
  leg.pd2_byte_period,
  leg.pb13_byte_period,
  leg.aoi_arrival_ub,
  leg.aoi_arrival_sym,
)

#page(flipped: true)[
  #figure(
    kind: table,
    caption: [Latência por estágio, decomposição bimodal da fragmentação, períodos UART e idade na chegada para #c.mb_regs_prat registradores (#der.mb_resp_3reg_b~B) no Experimento I ($n = #fmt(c.n_ensaios, digits: 0)$, amostragem a #fmt(c.f_la_mhz, digits: 1)~MHz, valores em µs)],
    [
      #set text(size: 8.8pt)
      #set par(
        first-line-indent: 0pt,
        leading: 0.65em,
        spacing: 0.65em,
        justify: false,
      )
      #table(
        columns: (
          1fr,
          1.1cm,
          1.85cm,
          1.85cm,
          1.85cm,
          1.85cm,
          1.65cm,
          1.85cm,
          1.85cm,
          1.85cm,
        ),
        align: (
          left,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
        ),
        stroke: stroke-ibge(leg-rows.len()),
        inset: (x: 4pt, y: 4pt),
        fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else if y in (1, 4, 12) {
          rgb("#F8FAFC")
        } else { none },
        [*Métrica (`_us`)*],
        [*$n$*],
        [*Mín.*],
        [*Med.*],
        [*Média*],
        [*IC 95%*],
        [*Desv.*],
        [*p95*],
        [*p99*],
        [*Máx.*],

        ..leg-rows
          .map(r => (
            r.label,
            str(r.n),
            fmt-opt(r.min),
            fmt-opt(r.med),
            fmt-opt(r.mean),
            fmt-ic(r),
            fmt-opt(r.std),
            fmt-opt(r.p95),
            fmt-opt(r.p99),
            fmt-opt(r.max),
          ))
          .flatten(),
      )
      #fonte(
        [Elaborado pelo autor (2026), a partir dos vetores brutos de `legacy.npz` (`scripts/legacy_latency_bench.py`). IC~95% calculado como $plus.minus "1,96" dot s / sqrt(n)$.],
      )
    ],
  ) <tab-legado>
]

#figure(
  kind: image,
  caption: [Sequência temporal de eventos e médias aferidas no Experimento I (`bt_total_us` $= #fmt(der.leg_bt_spaced_ms) " ms"$ como parcela externa à placa; subdivisão #fmt(leg.bt_spp_air.mean / 1000.0) / #fmt(leg.rx_frame_span.mean / 1000.0)~ms aproximada)],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #diagram(
      spacing: (1.7cm, 0.55cm),
      node-stroke: 0.65pt,
      edge-stroke: 0.7pt,

      node(
        (0, 0),
        [*Host Windows*\ (Relógio QPC)],
        name: <hdr_win>,
        width: 3.1cm,
        fill: rgb("#EFF6FF"),
        inset: 4pt,
        corner-radius: 2pt,
      ),
      node(
        (1, 0),
        [*Enlace BT SPP*\ (PC $arrow.l.r$ HC-05)],
        name: <hdr_bt>,
        width: 3.2cm,
        fill: rgb("#FDF2F8"),
        inset: 4pt,
        corner-radius: 2pt,
      ),
      node(
        (2, 0),
        [*STM32F765*\ (DMA + Laço)],
        name: <hdr_stm>,
        width: 3.3cm,
        fill: rgb("#ECFDF5"),
        inset: 4pt,
        corner-radius: 2pt,
      ),

      node(
        (0, 1),
        [`t_tx` (QPC): Envio (#c.mb_req_bytes~B)],
        name: <s1_tx>,
        width: 3.1cm,
        fill: rgb("#DBEAFE"),
        inset: 3.5pt,
        corner-radius: 2pt,
      ),
      node(
        (1, 2),
        [Ida BT SPP $->$ HC-05],
        name: <s1_hc_rx>,
        width: 3.2cm,
        fill: rgb("#FCE7F3"),
        inset: 3.5pt,
        corner-radius: 2pt,
      ),
      node(
        (1, 3),
        [],
        width: 0pt,
        height: 1.4cm,
        inset: 0pt,
        stroke: none,
        fill: none,
      ),
      node(
        (2, 4),
        [`stm32_turnaround_us`\ #fmt(leg.stm32_turnaround.mean) µs (`CH0` $->$ `CH1`)],
        name: <s1_stm>,
        width: 3.3cm,
        fill: rgb("#D1FAE5"),
        inset: 3.5pt,
        corner-radius: 2pt,
      ),
      node(
        (1, 5),
        [],
        width: 0pt,
        height: 1.4cm,
        inset: 0pt,
        stroke: none,
        fill: none,
      ),
      node(
        (1, 6),
        [`bt_spp_air_us` (Aux. até 1º~B)\ #fmt(leg.bt_spp_air.mean / 1000.0)~ms],
        name: <s1_hc_tx>,
        width: 3.9cm,
        fill: rgb("#FCE7F3"),
        inset: 3.5pt,
        corner-radius: 2pt,
      ),
      node(
        (0, 7),
        [`rx_frame_span_us` (bimodal)\ #fmt(leg.rx_frame_span.mean / 1000.0)~ms (Total: #fmt(leg.total_rtt.mean / 1000.0)~ms)],
        name: <s1_tail>,
        width: 4.0cm,
        fill: rgb("#FEE2E2"),
        stroke: rgb("#DC2626"),
        inset: 3.5pt,
        corner-radius: 2pt,
      ),

      edge(<hdr_win.south>, <s1_tx.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<s1_tx.south>, <s1_tail.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<hdr_bt.south>, <s1_hc_rx.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<s1_hc_rx.south>, <s1_hc_tx.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<s1_hc_tx.south>, (1, 7.3), stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<hdr_stm.south>, <s1_stm.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<s1_stm.south>, (2, 7.3), stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),

      edge(
        <s1_tx.south-east>,
        <s1_hc_rx.north-west>,
        "-|>",
        label: [Pilha BT],
        label-side: left,
        label-anchor: "west",
        label-pos: 0.3,
        label-sep: 3pt,
      ),
      edge(
        <s1_hc_rx.south-east>,
        <s1_stm.north-west>,
        "-|>",
        label-pos: 0.5,
        label-side: center,
        label-sep: 0pt,
        label-fill: none,
        label: box(
          fill: rgb("#FDE68A"),
          stroke: 0.65pt + rgb("#B45309"),
          inset: 3.5pt,
          radius: 2pt,
        )[
          #set align(center)
          *UART5 #c.uart_baud* (PD2↓ / `CH0`)\
          `uart_req_wire_us`: #fmt(leg.uart_req_wire.mean)~µs\
          `t_CH0, start` $arrow.r$ `stop` (#c.mb_req_bytes~B)
        ],
      ),
      edge(
        <s1_stm.south-west>,
        <s1_hc_tx.north-east>,
        "-|>",
        stroke: rgb("#DC2626"),
        label-pos: 0.5,
        label-side: center,
        label-sep: 0pt,
        label-fill: none,
        label: box(
          fill: rgb("#FDE68A"),
          stroke: 0.65pt + rgb("#DC2626"),
          inset: 3.5pt,
          radius: 2pt,
        )[
          #set align(center)
          *UART5 #c.uart_baud* (PB13↓ / `CH1`)\
          `uart_resp_wire_us`: #fmt(leg.uart_resp_wire.mean)~µs\
          `t_CH1, start` $arrow.r$ `stop` (#c.mb_regs_prat reg / #der.mb_resp_3reg_b~B)
        ],
      ),
      edge(
        <s1_hc_tx.south-west>,
        <s1_tail.north-east>,
        "-|>",
        stroke: rgb("#DC2626"),
        label: [`t_rx, 1ºB`],
        label-side: right,
        label-sep: 4pt,
      ),
    )
    #fonte([Elaborado pelo autor (2026), com dados da @tab-legado.])
  ],
) <fig-seq-legado>

O processamento interno no `STM32F765` não constitui gargalo: o microcontrolador respondeu em média em $#fmt(leg.stm32_turnaround.mean) plus.minus #fmt(ic95(leg.stm32_turnaround))$~µs (mediana de #fmt(leg.stm32_turnaround.med)~µs e máximo de #fmt(leg.stm32_turnaround.max)~µs), o que representa #fmt(der.leg_stm32_pct)% do RTT total. Descontados os #fmt(der.uart_byte_us)~µs necessários para a detecção de linha ociosa do DMA, o laço principal (`FesCyclingLoop`) e o cálculo do `CRC16` consumiram em média #fmt(der.leg_stm32_loop_us)~µs.

A medição simultânea dos períodos de byte nos dois fios da `UART5` validou o decodificador e revelou um desvio de frequência na placa do triciclo. Em `CH0` (`PD2`), os #c.mb_req_bytes~bytes transmitidos pelo `HC-05` duraram #fmt(leg.uart_req_wire.mean)~µs, com período médio entre _start bits_ de $#fmt(leg.pd2_byte_period.mean) plus.minus #fmt(ic95(leg.pd2_byte_period))$~µs ($s < "0,005"$~µs, compatível com a quantização de $plus.minus 1$ amostra de #fmt(der.t_la_ns)~ns a #fmt(c.f_la_mhz, digits: 1)~MHz), correspondendo a #fmt(der.pd2_baud, digits: 1)~baud (erro de $#fmt-signed(der.pd2_baud_err_pct, digits: 3)%$ frente aos #fmt(c.uart_baud, digits: 0)~baud nominais). Em `CH1` (`PB13`), a resposta de #der.mb_resp_3reg_b~bytes do `STM32F765` durou $#fmt(leg.uart_resp_wire.mean) plus.minus #fmt(ic95(leg.uart_resp_wire))$~µs, com período médio de $#fmt(leg.pb13_byte_period.mean) plus.minus #fmt(ic95(leg.pb13_byte_period))$~µs por byte ($s = #fmt(leg.pb13_byte_period.std)$~µs), equivalendo a #fmt(der.pb13_baud, digits: 1)~baud, ou $#fmt-signed(der.pb13_baud_err_pct)%$ acima da taxa nominal. O código-fonte de inicialização (`Core/Src/main.c`) deriva o relógio do sistema do oscilador RC interno de #c.hsi_mhz~MHz (`RCC_OSCILLATORTYPE_HSI`), cuja tolerância de fábrica a 25~°C é especificada em $plus.minus #c.hsi_tol_pct%$ @stm32f765_ds11532. O desvio observado indica descalibração de `HSITRIM` na unidade sob teste ou divergência na configuração de _clock_ do binário gravado, consumindo cerca de metade da margem teórica de recepção de uma UART com superamostragem de 16 vezes (\~#fmt(c.uart_margin_pct, digits: 1)%) @stm32f76x_rm0410. Uma aferição futura contra referência externa calibrada determinará o fator de escala absoluto do analisador lógico.

Embora os #der.mb_resp_3reg_b~bytes saiam de `PB13` de forma contínua em #fmt(leg.uart_resp_wire.mean)~µs, a janela de recepção no Windows (`rx_frame_span_us`, entre `ser.read(1)` e #raw("ser.read(" + str(der.mb_resp_3reg_b - 1) + ")")) exibiu distribuição bimodal (@fig-hist-bimodal):

- *Modo 1 (entrega em bloco único, $t_"rx, span" < 1 " ms"$, $n = #leg.rx_frame_span_1b.n$, ou #fmt(der.leg_1b_pct, digits: 1)% dos ciclos):* ao retorno de `ser.read(1)`, os #(der.mb_resp_3reg_b - 1)~bytes restantes já se encontram no _buffer_ do _driver_ serial do Windows, e a segunda leitura conclui em mediana de #fmt(leg.rx_frame_span_1b.med)~µs (`p95` de #fmt(leg.rx_frame_span_1b.p95)~µs). Nesses ciclos, o RTT mediano é de #fmt(leg.total_rtt_1b.med / 1000.0)~ms (média de $#fmt(leg.total_rtt_1b.mean / 1000.0) plus.minus #fmt(ic95(leg.total_rtt_1b) / 1000.0)$~ms).
- *Modo 2 (entrega fragmentada, $t_"rx, span" >= 1 " ms"$, $n = #leg.rx_frame_span_2b.n$, ou #fmt(der.leg_2b_pct, digits: 1)% dos ciclos):* #raw("ser.read(" + str(der.mb_resp_3reg_b - 1) + ")") bloqueia à espera de um segundo pacote RFCOMM/SPP. A espera mediana é de #fmt(leg.rx_frame_span_2b.med / 1000.0)~ms (média de $#fmt(leg.rx_frame_span_2b.mean / 1000.0) plus.minus #fmt(ic95(leg.rx_frame_span_2b) / 1000.0)$~ms, `p95` de #fmt(leg.rx_frame_span_2b.p95 / 1000.0)~ms e `p99` de #fmt(leg.rx_frame_span_2b.p99 / 1000.0)~ms), elevando o RTT mediano para #fmt(leg.total_rtt_2b.med / 1000.0)~ms (média de $#fmt(leg.total_rtt_2b.mean / 1000.0) plus.minus #fmt(ic95(leg.total_rtt_2b) / 1000.0)$~ms). Como a distribuição combina dois regimes separados por \~#fmt(leg.rx_frame_span_2b.med / 1000.0, digits: 0)~ms, a média global de #fmt(leg.rx_frame_span.mean / 1000.0)~ms recai no vale praticamente vazio entre os dois modos e não representa um ciclo típico. Em teste preliminar com #raw("InterByteTimeoutMs = " + str(c.interbyte_timeout_ms)) em leitura única, #captura.leg_trunc_prelim das #fmt(c.n_ensaios, digits: 0) respostas foram truncadas antes da chegada do segundo fragmento (no ensaio em bancada, #leg_hist.span_ge_5ms dos #fmt(c.n_ensaios, digits: 0) ciclos superaram 5~ms). Essa evidência de bancada indica que o parâmetro #raw("InterByteTimeoutMs = " + str(c.interbyte_timeout_ms)) adotado inicialmente no _patch_ da @sec-auditoria-ue5 expõe o cliente C++ da _Unreal Engine_ a truncamentos sob fragmentação do `HC-05`, motivando elevá-lo para $20$ a $25$~ms (ou realizar leitura pelo comprimento exato esperado do quadro Modbus) durante o perfilamento planejado na etapa seguinte.

No regime espaçado, `bt_total_us` respondeu por $#fmt(der.leg_bt_spaced_ms) plus.minus #fmt(ic95(leg.bt_total) / 1000.0)$~ms (#fmt(der.leg_bt_pct)%) do RTT médio de #fmt(leg.total_rtt.mean / 1000.0)~ms, frente a $#fmt(der.leg_bike_ms) plus.minus #fmt(ic95(leg.bike_total) / 1000.0, digits: 3)$~ms (#fmt(der.leg_bike_pct)%) na placa. Sob #raw("ResponseTimeoutMs = " + str(c.resp_timeout_ms)), todos os #fmt(leg.total_rtt.n, digits: 0) ciclos concluíram sem descarte: #captura.leg_gt_40ms (#fmt(der.leg_gt_40ms_pct, digits: 1)%) superaram 40,0~ms, #captura.leg_le_43ms_n (#fmt(der.leg_le_43ms_pct, digits: 1)%) concluíram em até #fmt(captura.leg_le_43ms_val)~ms e um único ciclo atingiu #fmt(leg.total_rtt.max / 1000.0)~ms. A proximidade desse máximo em relação ao limite de #c.resp_timeout_ms~ms indica risco de censura à direita, razão pela qual o ensaio deverá ser repetido com #raw("ResponseTimeoutMs = " + str(c.resp_timeout_rec_ms)).

#figure(
  kind: image,
  caption: [Distribuição bimodal no Experimento I ($n = #fmt(leg.total_rtt.n, digits: 0, sep: true)$): (a) janela de recepção `rx_frame_span_us` em classes de 1~ms e (b) tempo total `total_rtt_us` em classes de 2~ms estratificado por modo de entrega],
  [
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #zap.cetz.canvas(length: 0.96cm, {
      import zap.cetz.draw: content, line, rect

      let oy = 0.85
      let h = 3.55

      // Legenda compartilhada no topo
      rect((2.35, 5.10), (13.35, 5.56), fill: rgb("#FFFFFF"), stroke: 0.55pt + rgb("#CBD5E1"), radius: 0.06)
      rect((2.58, 5.24), (2.92, 5.42), fill: rgb("#059669"), stroke: 0.5pt + rgb("#047857"))
      content((3.04, 5.33), anchor: "west", text(size: 7.7pt)[Modo 1: bloco único ($n = #leg.rx_frame_span_1b.n$; #fmt(der.leg_1b_pct, digits: 1)%)])
      rect((8.05, 5.24), (8.39, 5.42), fill: rgb("#DC2626"), stroke: 0.5pt + rgb("#B91C1C"))
      content((8.51, 5.33), anchor: "west", text(size: 7.7pt)[Modo 2: fragmentado ($n = #leg.rx_frame_span_2b.n$; #fmt(der.leg_2b_pct, digits: 1)%)])

      // ================================================================
      // Painel (a): rx_frame_span_us (0..20 ms, bins de 1 ms)
      // ================================================================
      let ax = 1.25
      let aw = 6.0
      let amax_y = 350.0
      let asx(ms) = ax + (ms / 20.0) * aw
      let asy(cnt) = oy + (cnt / amax_y) * h

      content((ax + aw / 2.0, oy + h + 0.34), text(size: 8.2pt, weight: "bold")[(a) Janela de recepção `rx_frame_span_us`])

      // Grade e eixo Y (a)
      for gy in (0, 100, 200, 300) {
        let yy = asy(gy)
        if gy > 0 {
          line((ax, yy), (ax + aw, yy), stroke: (paint: rgb("#E2E8F0"), thickness: 0.5pt))
        }
        line((ax - 0.08, yy), (ax, yy), stroke: 0.65pt)
        content((ax - 0.14, yy), anchor: "east", text(size: 7.5pt)[#gy])
      }
      content((ax - 1.02, oy + h / 2.0), angle: 90deg, text(size: 8.2pt, weight: "bold")[Frequência [ciclos]])

      // Eixo X (a)
      for gx in (0, 5, 10, 15, 20) {
        let xx = asx(gx)
        line((xx, oy - 0.08), (xx, oy), stroke: 0.65pt)
        content((xx, oy - 0.16), anchor: "north", text(size: 7.5pt)[#gx])
      }
      content((ax + aw / 2.0, oy - 0.66), text(size: 8.2pt, weight: "bold")[Duração da janela [ms]])

      // Barras (a)
      for (i, cnt) in leg_hist.span_counts.enumerate() {
        if cnt > 0 {
          let x0 = asx(i * leg_hist.span_bin_w) + 0.025
          let x1 = asx((i + 1) * leg_hist.span_bin_w) - 0.025
          let fill-c = if i == 0 { rgb("#059669") } else { rgb("#DC2626") }
          let stroke-c = if i == 0 { rgb("#047857") } else { rgb("#B91C1C") }
          rect((x0, oy), (x1, asy(cnt)), fill: fill-c, stroke: 0.45pt + stroke-c)
        }
      }

      // Linhas de referencia em (a)
      // InterByteTimeoutMs = 5 ms
      line((asx(5.0), oy), (asx(5.0), asy(305)), stroke: (paint: rgb("#D97706"), thickness: 0.75pt, dash: "dashed"))
      content((asx(4.75), asy(295)), anchor: "east", text(size: 7.1pt, fill: rgb("#B45309"))[Corte\ 5~ms])

      // Media global = 9.10 ms (no vale entre modos)
      let mean_span_ms = leg.rx_frame_span.mean / 1000.0
      line((asx(mean_span_ms), oy), (asx(mean_span_ms), asy(210)), stroke: (paint: rgb("#475569"), thickness: 0.7pt, dash: "dotted"))
      content((asx(mean_span_ms) - 0.08, asy(192)), anchor: "east", text(size: 7.0pt, fill: rgb("#334155"))[Média\ #fmt(mean_span_ms)~ms])

      // Mediana Modo 2 = 12.01 ms
      content((asx(13.3), asy(312)), anchor: "west", text(size: 7.1pt, fill: rgb("#B91C1C"))[Med. M2:\ #fmt(leg.rx_frame_span_2b.med / 1000.0)~ms])

      // Eixos solidos (a) por cima das barras
      line((ax, oy), (ax + aw, oy), stroke: 0.75pt)
      line((ax, oy), (ax, oy + h), stroke: 0.75pt)

      // ================================================================
      // Painel (b): total_rtt_us (16..50 ms, bins de 2 ms, empilhado M1+M2)
      // ================================================================
      let bx = 8.95
      let bw = 6.0
      let bmax_y = 300.0
      let bsx(ms) = bx + ((ms - 16.0) / 34.0) * bw
      let bsy(cnt) = oy + (cnt / bmax_y) * h

      content((bx + bw / 2.0, oy + h + 0.34), text(size: 8.2pt, weight: "bold")[(b) Tempo total `total_rtt_us` por modo])

      // Grade e eixo Y (b)
      for gy in (0, 100, 200, 300) {
        let yy = bsy(gy)
        if gy > 0 {
          line((bx, yy), (bx + bw, yy), stroke: (paint: rgb("#E2E8F0"), thickness: 0.5pt))
        }
        line((bx - 0.08, yy), (bx, yy), stroke: 0.65pt)
        content((bx - 0.14, yy), anchor: "east", text(size: 7.5pt)[#gy])
      }

      // Eixo X (b)
      for gx in (16, 20, 25, 30, 35, 40, 45, 50) {
        let xx = bsx(gx)
        line((xx, oy - 0.08), (xx, oy), stroke: 0.65pt)
        content((xx, oy - 0.16), anchor: "north", text(size: 7.5pt)[#gx])
      }
      content((bx + bw / 2.0, oy - 0.66), text(size: 8.2pt, weight: "bold")[RTT total [ms]])

      // Barras empilhadas (b)
      for i in range(leg_hist.rtt_m1.len()) {
        let c1 = leg_hist.rtt_m1.at(i)
        let c2 = leg_hist.rtt_m2.at(i)
        let x0 = bsx(leg_hist.rtt_x0 + i * leg_hist.rtt_bin_w) + 0.025
        let x1 = bsx(leg_hist.rtt_x0 + (i + 1) * leg_hist.rtt_bin_w) - 0.025
        if c1 > 0 {
          rect((x0, oy), (x1, bsy(c1)), fill: rgb("#059669"), stroke: 0.45pt + rgb("#047857"))
        }
        if c2 > 0 {
          rect((x0, bsy(c1)), (x1, bsy(c1 + c2)), fill: rgb("#DC2626"), stroke: 0.45pt + rgb("#B91C1C"))
        }
      }

      // Linhas de referencia em (b)
      let med_m1_ms = leg.total_rtt_1b.med / 1000.0
      let med_m2_ms = leg.total_rtt_2b.med / 1000.0

      line((bsx(med_m1_ms), oy), (bsx(med_m1_ms), bsy(145)), stroke: (paint: rgb("#047857"), thickness: 0.7pt, dash: "dashed"))
      content((bsx(med_m1_ms), bsy(168)), text(size: 7.1pt, fill: rgb("#047857"))[Med. M1:\ #fmt(med_m1_ms)~ms])

      line((bsx(med_m2_ms), oy), (bsx(med_m2_ms), bsy(292)), stroke: (paint: rgb("#B91C1C"), thickness: 0.7pt, dash: "dashed"))
      content((bsx(34.5), bsy(275)), anchor: "west", text(size: 7.1pt, fill: rgb("#B91C1C"))[Med. M2: #fmt(med_m2_ms)~ms])

      // Limite ResponseTimeoutMs = 50 ms e maximo 49,77 ms
      line((bsx(50.0), oy), (bsx(50.0), bsy(155)), stroke: (paint: rgb("#475569"), thickness: 0.7pt, dash: "dashed"))
      line((bsx(45.8), bsy(72)), (bsx(48.9), bsy(12)), stroke: 0.6pt + rgb("#B91C1C"), mark: (end: ">", scale: 0.35))
      content((bsx(49.2), bsy(105)), anchor: "east", text(size: 6.9pt, fill: rgb("#334155"))[Máx. #fmt(leg.total_rtt.max / 1000.0)~ms\ (limite #c.resp_timeout_ms~ms)])

      // Eixos solidos (b)
      line((bx, oy), (bx + bw, oy), stroke: 0.75pt)
      line((bx, oy), (bx, oy + h), stroke: 0.75pt)
    })
    #fonte([Elaborado pelo autor (2026), a partir dos #fmt(leg.total_rtt.n, digits: 0, sep: true) ciclos pareados de `legacy_3reg_fixed.npz` (@tab-legado).])
  ],
) <fig-hist-bimodal>

A varredura de frequência de #sweep.first().f_alvo a #sweep.last().f_alvo~Hz (@tab-sweep-legado e @fig-saturacao) delimita o teto físico de consulta do enlace `HC-05`.

#figure(
  kind: table,
  caption: [Varredura de frequência de consulta no sistema atual para #c.mb_regs_prat registradores (#der.mb_resp_3reg_b~B, sessão única de $n = #c.n_sweep$ por faixa, #raw("ser.read(" + str(der.mb_resp_3reg_b) + ")") sem captura FX2LP)],
  [
    #set text(size: 9.0pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.6cm, 2.1cm, 2.5cm, 2.0cm, 2.4cm, 1fr),
      align: (left, right, right, right, right, right),
      stroke: stroke-ibge(sweep.len()),
      inset: 4.5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else if y == 2 {
        rgb("#F8FAFC")
      } else { none },
      [*Frequência Alvo*],
      [*Período ($1/f$)*],
      [*Taxa Medida (Hz)*],
      [*_Timeouts_ (%)*],
      [*RTT Médio (ms)*],
      [*Excesso s/ Guarda (tarefas/s)*],

      ..sweep
        .map(r => (
          r.label,
          [#fmt(1000.0 / r.f_alvo)~ms],
          [#fmt(r.f_med)~Hz],
          [#fmt(r.timeouts)%],
          [#fmt(r.rtt_ms)~ms],
          fmt(calc.max(0.0, r.f_alvo - r.f_med)),
        ))
        .flatten(),
    )
    #fonte(
      [Elaborado pelo autor (2026), a partir da varredura de `scripts/legacy_latency_bench.py sweep`. O excesso corresponde à diferença entre a frequência alvo e a taxa efetivamente medida.],
    )
  ],
) <tab-sweep-legado>

#figure(
  kind: image,
  caption: [Curva de saturação da taxa efetiva de consulta no módulo HC-05 frente à frequência alvo do temporizador (#sweep.first().f_alvo a #sweep.last().f_alvo~Hz)],
  [
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt)
    #zap.cetz.canvas(length: 0.92cm, {
      import zap.cetz.draw: circle, content, line

      let ox = 1.6
      let oy = 1.0
      let w = 11.5
      let h = 4.6

      let sx(f) = ox + (f / 210.0) * w
      let sy(f) = oy + (f / 210.0) * h

      for fy in (0, 45, 90, 120, 160, 200) {
        let y = sy(fy)
        line((ox, y), (ox + w, y), stroke: (paint: rgb("#E2E8F0"), thickness: 0.5pt))
        content((ox - 0.2, y), anchor: "east", text(size: 8.5pt)[#fy])
      }

      for r in sweep {
        let fx = r.f_alvo
        let x = sx(fx)
        line((x, oy), (x, oy + h), stroke: (paint: rgb("#E2E8F0"), thickness: 0.5pt))
        content((x, oy - 0.28), anchor: "north", text(size: 8.5pt)[#fx])
      }

      line((ox, oy), (ox + w, oy), stroke: 0.8pt)
      line((ox, oy), (ox, oy + h), stroke: 0.8pt)

      content((ox + w / 2, oy - 0.85), text(size: 9.0pt, weight: "bold")[Frequência Alvo do Temporizador [Hz]])
      content((ox - 1.2, oy + h / 2), angle: 90deg, text(size: 9.0pt, weight: "bold")[Taxa Efetiva [Hz]])

      line(
        (sx(sweep.first().f_alvo), sy(sweep.first().f_alvo)),
        (sx(sweep.last().f_alvo), sy(sweep.last().f_alvo)),
        stroke: (paint: rgb("#64748B"), thickness: 0.8pt, dash: "dashed"),
      )
      content((sx(162), sy(176)), angle: 21deg, text(size: 8.5pt, fill: rgb("#475569"))[Resposta ideal ($f_"medida" = f_"alvo"$)])

      line(
        (ox, sy(der.sw_sat_mean)),
        (ox + w, sy(der.sw_sat_mean)),
        stroke: (paint: rgb("#DC2626"), thickness: 0.65pt, dash: "dotted"),
      )
      content((ox + w - 0.15, sy(der.sw_sat_mean) - 0.34), anchor: "east", text(
        size: 8.5pt,
        fill: rgb("#B91C1C"),
      )[Patamar saturado: $#fmt(der.sw_sat_mean) plus.minus #fmt(der.sw_sat_std)$~Hz (média $plus.minus s$)])

      for i in range(sweep.len() - 1) {
        let p0 = sweep.at(i)
        let p1 = sweep.at(i + 1)
        line((sx(p0.f_alvo), sy(p0.f_med)), (sx(p1.f_alvo), sy(p1.f_med)), stroke: 1.3pt + rgb("#DC2626"))
      }

      for p in sweep {
        circle((sx(p.f_alvo), sy(p.f_med)), radius: 0.08, fill: rgb("#DC2626"), stroke: 0.6pt + white)
      }

      let sw90 = sweep-at(90)
      line(
        (sx(sw90.f_alvo), sy(sw90.f_med) + 0.12),
        (sx(sw90.f_alvo), sy(sw90.f_alvo) - 0.12),
        stroke: (paint: rgb("#D97706"), thickness: 0.8pt),
        mark: (start: ">", end: ">", scale: 0.45),
      )
      content((sx(sw90.f_alvo) + 0.18, sy(68)), anchor: "west", text(
        size: 8.5pt,
        fill: rgb("#92400E"),
      )[#sw90.f_alvo~Hz RV: excesso de\ #fmt(der.sw_excesso_90, digits: 1) disparos/s])
    })
    #fonte([Elaborado pelo autor (2026), com dados da @tab-sweep-legado.])
  ],
) <fig-saturacao>

A frequência de #c.f_legado~Hz adotada no projeto original coincide com o limite físico de saturação do enlace. Enquanto o ensaio espaçado com captura FX2LP registrou RTT médio global de #fmt(leg.total_rtt.mean / 1000.0)~ms (mediana de #fmt(leg.total_rtt_1b.med / 1000.0)~ms nos #fmt(der.leg_1b_pct, digits: 1)% de ciclos sem fragmentação), a varredura sem o tráfego USB de 24~MB/s do FX2LP registrou RTT médio de #fmt(sweep-at(25).rtt_ms)~ms a 25~Hz (folga de \~#fmt(der.sw_25_folga_ms, digits: 1)~ms) e estabilizou entre #fmt(der.sw_sat_rtt_min) e #fmt(der.sw_sat_rtt_max)~ms a partir de #c.f_legado~Hz ($1/f <= #fmt(der.t_legado_ms) " ms"$). A diferença de \~#fmt(der.sw_diff_spaced_ms, digits: 1)~ms entre os dois ensaios pode decorrer tanto da manutenção do rádio do `HC-05` em estado ativo sob consultas contínuas quanto de contenção no controlador USB do computador induzida pelo fluxo de 24~MB/s do FX2LP (efeito do observador). Separar essas duas hipóteses exige repetição com `--no-sigrok` e captura FX2LP em ritmo contínuo de #c.f_legado~Hz.

Nas #sweep-sat.len() faixas saturadas (#sweep-sat.first().f_alvo a #sweep-sat.last().f_alvo~Hz), a taxa medida manteve-se entre #fmt(der.sw_sat_rate_min) e #fmt(der.sw_sat_rate_max)~Hz, com média de #fmt(der.sw_sat_mean)~Hz e desvio padrão entre faixas de #fmt(der.sw_sat_std)~Hz. Como esses cinco pontos correspondem a frequências-alvo distintas em sessão única (e não a réplicas independentes na mesma condição), reportam-se a média, o desvio padrão e a faixa observada, reservando o cálculo de intervalos de confiança por faixa para as repetições planejadas na continuidade deste trabalho. Com consultas serializadas não houve _timeouts_ (#fmt(sweep-at(45).timeouts)%). Sem a guarda `bInputReadInFlight`, o déficit entre taxa solicitada e taxa entregue acumularia #fmt(der.sw_excesso_60) tarefas/s a 60~Hz e #fmt(der.sw_excesso_200) tarefas/s a 200~Hz, comportamento compatível com a degradação para 30 a 40~Hz e os travamentos observados antes do _patch_ na _Unreal Engine_.

== Estudo Exploratório de Alternativa de Baixa Latência (Experimento II) <sec-res-exp2>

Em caráter exploratório, sem pressupor ou exigir a substituição do _hardware_ de comunicação atualmente adotado na plataforma V-FES-Cycling, mediu-se uma ponte sem fio prototipada pelo autor com o propósito de estabelecer uma referência quantitativa de desempenho, determinismo e segurança de transporte. A arquitetura avaliada emprega dois microcontroladores Nordic `nRF52840` @nordic2023 programados em Rust (`no_std`) sobre o executor assíncrono Embassy (`embassy-nrf` e `embassy-usb`) #cites(<embassy_nrf2026>, <embassy_usb2026>), organizados em bibliotecas compartilhadas (`controller-core`, `esb-proto`, `modbus-codec` e `nrf-common`) e dois _firmwares_ (`bridge-fw` e `dongle-fw`), ilustrados na @fig-arq-ponte#footnote[Firmwares em `firmware/bridge-fw` (USB VID:PID `0x1915:0xEEEF`) e `firmware/dongle-fw` (USB VID:PID `0x1915:0xEEEE`).].

O transmissor (`Bridge`) decodifica quadros Modbus (`FC 0x10`) e mantém o último estado válido em um _buffer_ duplo sem bloqueio. A cada #fmt(der.t_hid_ms, digits: 0)~ms, dentro de um _timeslot_ de #c.timeslot_us~µs gerenciado pelo escalonador multiprotocolo `nrf-mpsl` com o controlador `nrf-sdc` #cites(<nordic_mpsl2026>, <nordic_sdc2026>), a carga útil é cifrada com AES-128-CTR e autenticada com o cabeçalho em claro (#c.esb_hdr_b~B, incluindo `session_epoch` e contador monotônico _anti-replay_) por AES-128-CBC-MAC truncado em #c.esb_mic_b~bytes via bloco criptográfico `ECB` em hardware (`mpsl_ecb_block_encrypt_extended`), seguindo pelo rádio a #c.esb_rate_mbps~Mbps em protocolo ESB. O anúncio BLE permanece desabilitado enquanto o receptor responde, evitando disputa de antena.

O receptor (`Dongle`) conecta-se à porta USB do computador e trata a interrupção de rádio na prioridade máxima do processador (prioridade 0), enquanto as seções críticas do _firmware_ mascaram apenas prioridades inferiores via `BASEPRI`. Validado o pacote e enviado o ACK autenticado, a rotina de interrupção grava os dados em uma estrutura _seqlock_ e desperta a tarefa USB, que entrega o relatório por um _endpoint_ HID de interrupção _Full-Speed_ com intervalo de consulta de 1 quadro (#fmt(der.t_hid_ms, digits: 0)~ms), o mínimo previsto na especificação USB 2.0 (Tabelas 5-7, 9-13 e 11-2) #cite(<usb2000>, supplement: [p. 50, 269, 301]). As duas placas mantêm temporizador _watchdog_ (`WDT`), semântica de estado (sobrescrita sem fila) e emissão de relatório neutro em silêncio de UART ou perda de enlace RF. Esses mecanismos atuam apenas na camada de transporte e não substituem o supervisor _deadman_ local no `STM32F765`. Na bancada, utilizou-se um relatório HID de #c.esb_payload_b~bytes como carga representativa no sentido unidirecional (`Bridge` $arrow.r$ `Dongle`). Em uma eventual adoção no Nível 3 integrada à _Unreal Engine_, a arquitetura empregaria uma coleção HID _Vendor-Defined_ com canal de retorno (_downlink_) via _Output/Feature Reports_ encaminhados no enlace ESB como _ACK payload_ (ou janela reversa) para escritas de configuração FES (`FC 0x10`, até #der.fes_cfg_payload_b~B) e comandos `Start/Stop FES` e `Clear Fault`, além de canal CDC-ACM opcional para diagnóstico e mecanismo formal de persistência e renovação de chaves e _nonces_ (`session_epoch`) após reinicializações.

#figure(
  kind: image,
  caption: [Fluxo unidirecional de transporte a #fmt(c.f_hid, digits: 0)~Hz na ponte exploratória nRF52840 com entrega via USB HID],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt)
    #diagram(
      spacing: (2.4cm, 1.4cm),
      node-stroke: 0.7pt,
      edge-stroke: 0.75pt,

      node(
        (0, 0),
        [*STM32F765*\ Controle FES\ UART5 #c.uart_baud],
        name: <stm2>,
        width: 3.2cm,
        fill: rgb("#F8FAFC"),
        inset: 4.5pt,
        corner-radius: 3pt,
      ),
      node(
        (1, 0),
        [*Bridge nRF52840*\ _Timeslot_ 1~kHz\ AES-128 + ESB],
        name: <br>,
        width: 3.2cm,
        fill: rgb("#EFF6FF"),
        inset: 4.5pt,
        corner-radius: 3pt,
      ),
      node(
        (2, 0),
        [*Dongle nRF52840*\ Interrupção P0\ _Seqlock_ + HID],
        name: <dg>,
        width: 3.2cm,
        fill: rgb("#ECFDF5"),
        inset: 4.5pt,
        corner-radius: 3pt,
      ),
      node(
        (2, 1),
        [*_Kernel_ do SO*\ _Driver_ USB HID\ Fila de Entrada],
        name: <os>,
        width: 3.2cm,
        fill: rgb("#F0FDF4"),
        inset: 4.5pt,
        corner-radius: 3pt,
      ),
      node(
        (1, 1),
        [*Unreal 5.4.4*\ _Thread_ Principal\ Entrada HID],
        name: <ue2>,
        width: 3.2cm,
        fill: rgb("#D1FAE5"),
        stroke: rgb("#059669"),
        inset: 4.5pt,
        corner-radius: 3pt,
      ),

      edge(<stm2.east>, <br.west>, "-|>", label: [Cabo local], label-side: left, label-sep: 4pt),
      edge(
        <br.east>,
        <dg.west>,
        "-|>",
        label: [ESB #c.esb_rate_mbps~Mbps\ (1~kHz)],
        label-side: left,
        label-sep: 4pt,
        stroke: rgb("#1D4ED8"),
      ),
      edge(
        <dg.south-west>,
        <br.south-east>,
        "..|>",
        bend: 24deg,
        label: [ACK RF],
        label-side: left,
        label-sep: 3pt,
        stroke: rgb("#64748B"),
      ),
      edge(
        <dg.south>,
        <os.north>,
        "-|>",
        label: [USB #fmt(der.t_hid_ms, digits: 0)~ms],
        label-side: left,
        label-sep: 5pt,
        stroke: rgb("#059669"),
      ),
      edge(
        <os.west>,
        <ue2.east>,
        "-|>",
        label: [HID / _Raw Input_],
        label-side: right,
        label-sep: 4pt,
        stroke: rgb("#059669"),
      ),
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <fig-arq-ponte>

Na bancada da @sec-exp2-metodo, a captura registrou #fmt(captura.ponte_amostras, digits: 0) amostras durante #fmt(der.ponte_dur_s)~s a #fmt(c.f_la_mhz, digits: 1)~MHz. As #fmt(ponte.total_e2e.n, digits: 0) transições injetadas pelo computador foram pareadas nos canais `D0`, `D1`, `D6` e `D7`, sem perdas nem retransmissões nos ciclos pareados. O _script_ não registrou o total de transmissões em `D2` ao longo dos #fmt(der.ponte_dur_s)~s, o que impede o confronto direto com `D5`. O canal `D3` permaneceu em zero durante todo o ensaio, confirmando ausência de preempção por BLE com o receptor conectado. Ao longo dos #fmt(der.ponte_dur_s)~s de fluxo contínuo a #fmt(c.f_hid, digits: 0)~Hz, o canal `D4` contabilizou #fmt(captura.ponte_d4_pulsos, digits: 0) pulsos de rádio (um de recepção e um de ACK por pacote) para #fmt(captura.ponte_d5_isrs, digits: 0) interrupções em `D5` (\~#fmt(der.ponte_d5_hz)~Hz), mantendo exatamente a razão de #fmt(captura.ponte_d4_pulsos / captura.ponte_d5_isrs, digits: 0):1.

A @tab-ponte-completa apresenta a distribuição estatística de todas as métricas em microssegundos, a @tab-ponte-orcamento agrupa a latência média por natureza do atraso e a @fig-seq-ponte ilustra o encadeamento temporal com as médias medidas. Como `host_usb_tx_rx_irq_us` (#fmt(ponte.host_usb_tx_rx_irq.mean)~µs) é definida por resíduo, o fechamento das três parcelas de topo ($#fmt(ponte.host_usb_tx_rx_irq.mean) thin mu"s" + #fmt(der.ponte_hw_ms) " ms" + #fmt(ponte.os_rx_sched.mean) thin mu"s" = #fmt(der.ponte_top_soma_us / 1000.0) " ms"$) frente a `total_e2e_us` (#fmt(der.ponte_e2e_ms)~ms) é uma identidade algébrica. O mínimo negativo em `host_usb_tx_rx_irq_us` (#fmt(ponte.host_usb_tx_rx_irq.min)~µs) decorre da fronteira entre domínios: o controlador USB do computador pode disparar a interrupção de conclusão logo após emitir o `ACK` no barramento, levando o _kernel_ Linux a carimbar `rx_kernel_ns` alguns microssegundos antes de a rotina `USBD` do `nRF52840` baixar `D7`. Já o fechamento interno ao analisador lógico é independente: a soma das onze subetapas sequenciais entre `D0↑` e `D7↓` (#fmt(der.ponte_hw_sub_soma_us / 1000.0)~ms) difere de `hw_total_us` (#fmt(der.ponte_hw_ms)~ms) em apenas #fmt(der.ponte_hw_gap_us)~µs, referentes ao trecho não instrumentado entre `D6↓` e `D7↑`.

#let ponte-rows = (
  ponte.total_e2e,
  ponte.os_rx_sched,
  ponte.host_usb_tx_rx_irq,
  ponte.bridge_fw,
  ponte.mpsl_wait_all,
  ponte.mpsl_wait_unblocked,
  ponte.mpsl_wait_blocked,
  ponte.bridge_crypto,
  ponte.radio_ramp,
  ponte.radio_air_tx,
  ponte.air_sync_err,
  ponte.dongle_isr_entry,
  ponte.dongle_isr_work,
  ponte.dongle_ack_turnaround,
  ponte.dongle_thread_wakeup,
  ponte.dongle_signal_handoff,
  ponte.dongle_usb_hid_sof,
  ponte.hw_total,
)

#page(flipped: true)[
  #figure(
    kind: table,
    caption: [Tempos por estágio na ponte exploratória nRF52840 no Experimento II ($n = #fmt(c.n_ensaios, digits: 0)$, amostragem a #fmt(c.f_la_mhz, digits: 1)~MHz, valores em µs)],
    [
      #set text(size: 8.8pt)
      #set par(
        first-line-indent: 0pt,
        leading: 0.65em,
        spacing: 0.65em,
        justify: false,
      )
      #table(
        columns: (
          1fr,
          1.1cm,
          1.85cm,
          1.85cm,
          1.85cm,
          1.85cm,
          1.65cm,
          1.85cm,
          1.85cm,
          1.85cm,
        ),
        align: (
          left,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
          right,
        ),
        stroke: stroke-ibge(ponte-rows.len()),
        inset: (x: 4pt, y: 4pt),
        fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else if y in (1, 18) {
          rgb("#F8FAFC")
        } else { none },
        [*Métrica (`_us`)*],
        [*$n$*],
        [*Mín.*],
        [*Med.*],
        [*Média*],
        [*IC 95%*],
        [*Desv.*],
        [*p95*],
        [*p99*],
        [*Máx.*],

        ..ponte-rows
          .map(r => (
            r.label,
            str(r.n),
            fmt-opt(r.min),
            fmt-opt(r.med),
            fmt-opt(r.mean),
            fmt-ic(r),
            fmt-opt(r.std),
            fmt-opt(r.p95),
            fmt-opt(r.p99),
            fmt-opt(r.max),
          ))
          .flatten(),
      )
      #fonte(
        [Elaborado pelo autor (2026). IC~95% calculado como $plus.minus "1,96" dot s / sqrt(n)$.],
      )
    ],
  ) <tab-ponte-completa>
]

#figure(
  kind: table,
  caption: [Divisão da latência média ponta a ponta na ponte exploratória nRF52840 por grupo de atraso],
  [
    #set text(size: 9.5pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (1fr, 3.0cm, 2.8cm),
      align: (left, right, right),
      stroke: stroke-ibge(6),
      inset: 5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else if y == 6 {
        rgb("#F1F5F9")
      } else { none },
      [*Grupo*], [*Média [µs]*], [*Fração [%]*],
      [Espera pelo próximo _timeslot_ de #fmt(der.t_hid_ms, digits: 0)~ms no Bridge (`mpsl_wait_all_us`)],
      fmt(ponte.mpsl_wait_all.mean),
      [#fmt(der.ponte_mpsl_pct)%],

      [Espera pelo quadro USB HID de #fmt(der.t_hid_ms, digits: 0)~ms no Dongle (`dongle_usb_hid_sof_us`)],
      fmt(ponte.dongle_usb_hid_sof.mean),
      [#fmt(der.ponte_usb_sof_pct)%],

      [Processamento nos dois nRF52840, criptografia e rádio],
      fmt(der.ponte_determ_us),
      [#fmt(der.ponte_determ_pct)%],

      [Resíduo CDC TX / IRQ USB no computador (`host_usb_tx_rx_irq_us`)],
      fmt(ponte.host_usb_tx_rx_irq.mean),
      [#fmt(der.ponte_host_res_pct)%],

      [Entrega do evento no _kernel_ Linux (`os_rx_sched_us`)],
      fmt(ponte.os_rx_sched.mean),
      [#fmt(der.ponte_os_rx_pct)%],

      [*Total Ponta a Ponta (`total_e2e_us`)*],
      [*#fmt(ponte.total_e2e.mean)*],
      [*100,00%*],
    )
    #fonte([Elaborado pelo autor (2026), a partir dos dados da @tab-ponte-completa.])
  ],
) <tab-ponte-orcamento>

#figure(
  kind: image,
  caption: [Sequência temporal de eventos e médias aferidas nos estágios da ponte exploratória nRF52840 (Experimento II)],
  [
    #set text(size: 8.5pt)
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #diagram(
      spacing: (1.5cm, 0.55cm),
      node-stroke: 0.65pt,
      edge-stroke: 0.7pt,

      node((0, 0), [*Host*\ (CDC / `evdev`)], name: <p2_hdr_host>, width: 2.8cm, fill: rgb("#EFF6FF"), inset: 4pt, corner-radius: 2pt),
      node((1, 0), [*Bridge nRF52840*\ (`D0` a `D3`)], name: <p2_hdr_br>, width: 3.6cm, fill: rgb("#F8FAFC"), inset: 4pt, corner-radius: 2pt),
      node((2, 0), [*Dongle nRF52840*\ (`D4` a `D7`)], name: <p2_hdr_dg>, width: 3.7cm, fill: rgb("#F8FAFC"), inset: 4pt, corner-radius: 2pt),

      node((0, 1), [`t_tx`: Escrita CDC], name: <p2_tx>, width: 2.8cm, fill: rgb("#DBEAFE"), inset: 3pt, corner-radius: 2pt),
      node((1, 2), [`D0`: `bridge_fw_us` (#fmt(ponte.bridge_fw.mean)~µs)], name: <p2_br_fw>, width: 4.0cm, fill: rgb("#EFF6FF"), inset: 3pt, corner-radius: 2pt),
      node(
        (1, 3),
        [Espera de _timeslot_ #c.f_hid~Hz\ `mpsl_wait_all_us`: #fmt(ponte.mpsl_wait_all.mean) µs],
        name: <p2_br_mpsl>,
        width: 3.8cm,
        fill: rgb("#FEF3C7"),
        stroke: rgb("#D97706"),
        inset: 3pt,
        corner-radius: 2pt,
      ),
      node(
        (1, 4),
        [`D1`: `bridge_crypto_us` (#fmt(ponte.bridge_crypto.mean) µs)\ + `radio_ramp_us` (#fmt(ponte.radio_ramp.mean) µs)],
        name: <p2_br_cry>,
        width: 4.2cm,
        fill: rgb("#ECFDF5"),
        inset: 3pt,
        corner-radius: 2pt,
      ),
      node((1, 5), [], width: 0pt, height: 1.5cm, inset: 0pt, stroke: none, fill: none),
      node(
        (2, 6),
        [`D5`: ISR P0 (#fmt(ponte.dongle_isr_entry.mean) + #fmt(ponte.dongle_isr_work.mean)~µs)\ (em paralelo: ACK em `D4` = #fmt(ponte.dongle_ack_turnaround.mean)~µs)],
        name: <p2_dg_isr>,
        width: 4.9cm,
        fill: rgb("#ECFDF5"),
        inset: 3pt,
        corner-radius: 2pt,
      ),
      node(
        (2, 7),
        [`D6`: `wakeup` (#fmt(ponte.dongle_thread_wakeup.mean) µs) +\ `handoff` (#fmt(ponte.dongle_signal_handoff.mean) µs)],
        name: <p2_dg_thr>,
        width: 3.7cm,
        fill: rgb("#EFF6FF"),
        inset: 3pt,
        corner-radius: 2pt,
      ),
      node(
        (2, 8),
        [`D7`: Espera de quadro USB #c.f_hid~Hz\ `dongle_usb_hid_sof_us`: #fmt(ponte.dongle_usb_hid_sof.mean) µs],
        name: <p2_dg_usb>,
        width: 4.5cm,
        fill: rgb("#FEE2E2"),
        stroke: rgb("#DC2626"),
        inset: 3pt,
        corner-radius: 2pt,
      ),
      node(
        (0, 9),
        [`t_rx`: Entrega no _kernel_\ Total E2E: #fmt(der.ponte_e2e_ms)~ms],
        name: <p2_rx>,
        width: 3.6cm,
        fill: rgb("#DBEAFE"),
        stroke: rgb("#1D4ED8"),
        inset: 3pt,
        corner-radius: 2pt,
      ),

      edge(<p2_hdr_host.south>, <p2_tx.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<p2_tx.south>, <p2_rx.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<p2_hdr_br.south>, <p2_br_fw.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<p2_br_cry.south>, (1, 9.35), stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<p2_hdr_dg.south>, <p2_dg_isr.north>, stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),
      edge(<p2_dg_usb.south>, (2, 9.35), stroke: (paint: rgb("#94A3B8"), thickness: 0.65pt, dash: "dashed")),

      edge(<p2_br_fw.south>, <p2_br_mpsl.north>, "-|>"),
      edge(<p2_br_mpsl.south>, <p2_br_cry.north>, "-|>"),
      edge(<p2_dg_isr.south>, <p2_dg_thr.north>, "-|>"),
      edge(<p2_dg_thr.south>, <p2_dg_usb.north>, "-|>"),

      edge(
        <p2_tx.south-east>,
        <p2_br_fw.north-west>,
        "-|>",
        label: [`host_usb_tx` (resíduo):\ #fmt(ponte.host_usb_tx_rx_irq.mean) µs],
        label-anchor: "west",
        label-pos: 0.3,
        label-side: left,
        label-sep: 8pt,
      ),
      edge(
        <p2_br_cry.south-east>,
        <p2_dg_isr.north-west>,
        "-|>",
        stroke: rgb("#059669"),
        label-pos: 0.5,
        label-side: center,
        label-sep: 0pt,
        label-fill: none,
        label: box(
          fill: rgb("#D1FAE5"),
          stroke: 0.65pt + rgb("#059669"),
          inset: 3.5pt,
          radius: 2pt,
        )[
          #set align(center)
          *Ar ESB #c.esb_rate_mbps~Mbps* (`D2↑` $arrow.r$ `D4↓`)\
          `radio_air_tx_us`: #fmt(ponte.radio_air_tx.mean)~µs (quant. $plus.minus$#fmt(der.t_la_ns)~ns)\
          `air_sync_err_us`: #fmt(ponte.air_sync_err.mean)~µs
        ],
      ),
      edge(
        <p2_dg_usb.south-west>,
        <p2_rx.north-east>,
        "-|>",
        stroke: rgb("#2563EB"),
        label: [`os_rx_sched`: #fmt(ponte.os_rx_sched.mean) µs],
        label-side: right,
        label-sep: 4pt,
        label-fill: white,
      ),
    )
    #fonte([Elaborado pelo autor (2026), com dados da @tab-ponte-completa.])
  ],
) <fig-seq-ponte>

Mais da metade da latência média da ponte (#fmt(der.ponte_esperas_1khz_pct, digits: 1)%, ou #fmt(der.ponte_esperas_1khz_us / 1000.0)~ms) resulta da espera de alinhamento a dois relógios independentes de #fmt(c.f_hid, digits: 0)~Hz: a abertura do _timeslot_ no `Bridge` (`nrf-mpsl`) e o quadro USB _Full-Speed_ de #fmt(der.t_hid_ms, digits: 0)~ms no `Dongle` (Tabelas 5-7 e 11-2) #cite(<usb2000>, supplement: [p. 50, 301]). Para chegadas uniformes em uma janela de 0 a 1~ms, a média teórica é de #fmt(der.unif_1ms_mean_us, digits: 0)~µs e o desvio padrão é de $1000 / sqrt(12) approx #fmt(der.unif_1ms_std_us) " µs"$. Os valores observados em `mpsl_wait_all_us` (#fmt(ponte.mpsl_wait_all.mean)~µs, $s = #fmt(ponte.mpsl_wait_all.std) thin mu"s"$) e `dongle_usb_hid_sof_us` (#fmt(ponte.dongle_usb_hid_sof.mean)~µs, $s = #fmt(ponte.dongle_usb_hid_sof.std) thin mu"s"$) concordam com esse modelo.

As etapas determinísticas de processamento, cifra AES-128-CTR/CBC-MAC, transmissão a #c.esb_rate_mbps~Mbps e tratamento de interrupção nos dois microcontroladores somaram #fmt(der.ponte_determ_us)~µs. O tempo no ar medido em `D2` (`radio_air_tx_us` $= #fmt(ponte.radio_air_tx.mean) thin mu"s"$) coincide com o tamanho do quadro configurado no _firmware_ (#c.esb_preamble_b~B de preâmbulo, #c.esb_addr_b~B de endereço, #c.esb_len_b~B de comprimento, #c.esb_hdr_b~B de `RadioHeader`, #c.esb_payload_b~B de carga cifrada, #c.esb_mic_b~B de `MIC` e #c.esb_crc_b~B de CRC-16-CCITT, totalizando #der.esb_air_total_b~bytes ou #fmt(der.esb_air_nom_us)~µs nominais a #c.esb_rate_mbps~Mbps, diferença de $#fmt-signed(der.esb_air_diff_us) thin mu"s"$). O desvio padrão de #fmt(ponte.bridge_crypto.std) a #fmt(ponte.air_sync_err.std)~µs nessas etapas é inferior ao passo de amostragem (#fmt(der.t_la_ns)~ns) e reflete apenas a quantização de $plus.minus 1$ amostra do FX2LP. A latência de entrada na ISR de rádio do `Dongle` (`dongle_isr_entry_us`) manteve-se entre #fmt(ponte.dongle_isr_entry.min)~µs e #fmt(ponte.dongle_isr_entry.max)~µs nos #fmt(ponte.dongle_isr_entry.n, digits: 0) ciclos, confirmando que o mascaramento seletivo por `BASEPRI` impediu bloqueios pelo restante do _firmware_.

As bordas em `D4` também quantificaram o tempo de retorno do receptor (`dongle_ack_turnaround_us`, média de #fmt(ponte.dongle_ack_turnaround.mean)~µs). Descontados #fmt(c.dongle_tx_ramp_us, digits: 0)~µs de rampa rápida de transmissão @nordic2023 e #fmt(c.dongle_preamble_addr_us, digits: 0)~µs de preâmbulo e endereço a #c.esb_rate_mbps~Mbps, o `Dongle` levou #fmt(der.dongle_rx_to_ack_us)~µs entre o fim da recepção e o início do ACK, #fmt(der.dongle_rx_to_ack_excess_us)~µs acima dos #fmt(c.dongle_turnaround_est_us, digits: 0)~µs previamente estimados no transmissor. Adicionalmente, a inspeção do módulo UART do `Bridge` indicou que sinalizar o novo estado ao roteador antes de devolver o ACK serial `FC 0x10` economiza #fmt(der.uart_fc16_ack_us, digits: 1)~µs no caminho de leitura do triciclo.

== Estratégia Incremental Orientada por Medições e Fronteiras de Comparação <sec-comparacao-zonas>

Como os Experimentos I e II diferem em ponto de injeção e sistema operacional, a comparação entre o enlace operacional atual e o protótipo exploratório divide-se em três zonas ao longo do percurso entre os sensores do triciclo e a renderização no HMD (@fig-timeline-comparativa):

1. *Zona A (placa do triciclo, enlace `UART5` e teto físico de renovação):* no Experimento I, o ciclo escravo `FC 0x04` no `STM32F765` consumiu #fmt(der.leg_bike_ms)~ms (`bike_total_us`: #fmt(leg.uart_req_wire.mean)~µs da pergunta de #c.mb_req_bytes~B, #fmt(leg.stm32_turnaround.mean)~µs de _turnaround_ e #fmt(leg.uart_resp_wire.mean)~µs da resposta de #der.mb_resp_3reg_b~B). No Experimento II, o hospedeiro injetou por USB CDC (resíduo de #fmt(ponte.host_usb_tx_rx_irq.mean)~µs) um quadro `FC 0x10` de #c.mb_fc16_bytes_17~B (#c.mb_fc16_payload_bytes~B de _payload_). Em um eventual acoplamento pela `UART5` a #fmt(c.uart_baud, digits: 0)~baud, a transmissão proativa de um quadro `FC 0x10` pelo `STM32F765` consumiria #fmt(der.ponte_uart_17b_ms)~ms (#c.mb_fc16_bytes_17~B), ou #fmt(der.ponte_uart_15b_ms)~ms para #c.mb_fc16_bytes_15~B com #c.mb_regs_prat registradores (acrescidos de #fmt(der.uart_fc16_ack_us, digits: 1)~µs caso o ACK serial preceda a sinalização interna). Mantendo o `STM32F765` como escravo `FC 0x04`, a Zona A permanece em #fmt(der.leg_bike_ms)~ms.

  A `UART5` a #fmt(c.uart_baud, digits: 0)~baud impõe um teto físico à taxa de novas amostras: o ciclo `FC 0x04` (#fmt(der.leg_bike_ms)~ms) limita a renovação a no máximo \~#fmt(der.uart_fc04_max_hz, digits: 0)~Hz, enquanto a escrita `FC 0x10` de #c.mb_fc16_bytes_15 a #c.mb_fc16_bytes_17~B limita a \~#fmt(der.uart_fc16_17b_max_hz, digits: 0) a #fmt(der.uart_fc16_15b_max_hz, digits: 0)~Hz sem ACK, ou \~#fmt(der.uart_fc16_17b_ack_max_hz, digits: 0)~Hz com ACK serializado. Assim, os #fmt(c.f_hid, digits: 0)~Hz do Experimento II correspondem à cadência de transporte RF/USB HID (com retenção média de #fmt(der.t_hid_ret_ms)~ms na saída), e não a #fmt(c.f_hid, digits: 0) leituras físicas novas por segundo.
2. *Zona B (transporte sem fio até o computador):* descontados os #fmt(der.leg_bike_ms)~ms da placa no Experimento I, o transporte via `HC-05` (`bt_total_us`) consumiu $#fmt(der.leg_bt_spaced_ms) plus.minus #fmt(ic95(leg.bt_total) / 1000.0)$~ms no regime espaçado (mediana de #fmt(der.leg_bt_1b_med_ms)~ms nos #fmt(der.leg_1b_pct, digits: 0)% sem fragmentação e #fmt(der.leg_bt_2b_med_ms)~ms nos #fmt(der.leg_2b_pct, digits: 0)% fragmentados). Na varredura contínua a #c.f_legado~Hz (RTT de #fmt(sweep-at(45).rtt_ms)~ms sem FX2LP), com o mesmo tempo de placa, estima-se o enlace em #fmt(der.leg_bt_cont_est_ms)~ms. Na ponte `nRF52840`, a travessia em hardware (`hw_total_us`) foi de $#fmt(der.ponte_hw_ms) plus.minus #fmt(ic95(ponte.hw_total) / 1000.0)$~ms, o que representa uma redução de #fmt(der.reducao_min_x, digits: 1) a #fmt(der.reducao_max_x, digits: 1) vezes no transporte sem fio e elimina a fragmentação bimodal de #fmt(leg.rx_frame_span_2b.med / 1000.0)~ms.
3. *Zona C (idade da amostra, retenção e atualização na _Unreal Engine_):* excluindo $Delta t_"STM32"$ (comum às duas arquiteturas), o limite superior da idade média de transporte na chegada ao Windows no sistema atual (`aoi_arrival_ub_us`) foi de $#fmt(der.aoi_ub_spaced_ms) plus.minus #fmt(ic95(leg.aoi_arrival_ub) / 1000.0)$~ms (`p99` de #fmt(leg.aoi_arrival_ub.p99 / 1000.0)~ms) no regime espaçado e de \~#fmt(der.aoi_ub_cont_ms)~ms na varredura contínua a #c.f_legado~Hz; sob hipótese de enlace Bluetooth simétrico, a idade espaçada ($"uart_resp_wire_us" + "bt_spp_air_us" / 2 + "rx_frame_span_us"$) foi de $#fmt(der.aoi_sym_spaced_ms) plus.minus #fmt(ic95(leg.aoi_arrival_sym) / 1000.0)$~ms. Somada a retenção média a #c.f_legado~Hz ($T_s / 2 = #fmt(der.t_legado_ret_ms) " ms"$), o limite superior da idade média em memória situa-se entre #fmt(der.aoi_mem_ub_cont_ms, digits: 1) e #fmt(der.aoi_mem_ub_spaced_ms, digits: 1)~ms sem interpolação (#fmt(der.aoi_mem_ub_cont_frames, digits: 1) a #fmt(der.aoi_mem_ub_spaced_frames, digits: 1) quadros a #c.f_hmd_90~Hz; no caso simétrico, \~#fmt(der.aoi_mem_sym_cont_ms, digits: 1) a #fmt(der.aoi_mem_sym_spaced_ms, digits: 1)~ms, empregando $"bt_total_us" / 2$ no regime contínuo por não haver medição de `rx_frame_span_us` na varredura). A interpolação entre duas amostras consecutivas acrescenta #fmt(der.t_legado_ms)~ms, ao passo que a predição de curto prazo com tratamento de ângulo circular (`359°` $arrow.r$ `0°`) evita a janela $T_"interp"$, mas não suprime o atraso físico de transporte nem o _jitter_ bimodal de #fmt(leg.rx_frame_span_2b.med / 1000.0)~ms do `HC-05`. Na referência a #fmt(c.f_hid, digits: 0)~Hz ($T_s / 2 = #fmt(der.t_hid_ret_ms) " ms"$), a soma da `UART5` (#fmt(der.ponte_uart_15b_ms) a #fmt(der.leg_bike_ms)~ms), da ponte (#fmt(der.ponte_hw_ms)~ms) e da retenção média resulta em #fmt(der.ponte_aoi_min_ms) a #fmt(der.ponte_aoi_max_ms)~ms até o _driver_ USB, restando somar $Delta t_"STM32"$, $Delta t_"HID, Win"$ e $Delta t_"UE5 + HMD"$.

#figure(
  kind: image,
  caption: [Idade retrospectiva da amostra consumida pelo quadro atual ($Q_0 = "0,0 ms"$) sobre a grade de quadros passados de RV a #c.f_hmd_90~Hz ($Q_(-1)$ a $Q_(-6)$), distinguindo etapas medidas (borda sólida) de retenções e estimativas (borda tracejada)],
  [
    #zap.cetz.canvas(length: 0.92cm, {
      import zap.cetz.draw: content, line, rect

      let x-q0 = 14.2
      let w-scale = 0.18
      let tx(age-ms) = x-q0 - age-ms * w-scale

      let y1 = 6.90
      let y2 = 5.15
      let y3 = 3.40
      let bh = 0.60
      let max-age = 6 * der.t_hmd_90_ms

      for q in range(7) {
        let age-ms = q * der.t_hmd_90_ms
        let x = tx(age-ms)
        let is-now = q == 0
        line(
          (x, 3.00),
          (x, 8.45),
          stroke: (
            paint: if is-now { rgb("#0F172A") } else { rgb("#CBD5E1") },
            thickness: if is-now { 1.0pt } else { 0.55pt },
            dash: if is-now { "solid" } else { "dashed" },
          ),
        )
        let q-lbl = if is-now { [$Q_0$ (Agora)\ 0,0~ms] } else {
          [$Q_(- #q)$\ $-$#fmt(age-ms, digits: 1)~ms]
        }
        content((x, 8.58), anchor: "south", align(center)[
          #text(
            size: 8.5pt,
            weight: if is-now { "bold" } else { "regular" },
            fill: if is-now { rgb("#0F172A") } else { rgb("#475569") },
          )[#q-lbl]
        ])
      }

      let seg-back(age-start, dur-ms, y, fill-col, stroke-col, dashed, lbl) = {
        let x-right = tx(age-start)
        let x-left = tx(age-start + dur-ms)
        rect(
          (x-left, y),
          (x-right, y + bh),
          fill: fill-col,
          stroke: (
            paint: stroke-col,
            thickness: 0.75pt,
            dash: if dashed { "dashed" } else { "solid" },
          ),
          radius: 0.04,
        )
        if lbl != "" {
          content(((x-left + x-right) / 2, y + bh / 2), text(
            size: 8.0pt,
            weight: "bold",
            fill: rgb("#1E293B"),
          )[#lbl])
        }
      }

      let bar-title(y, txt) = {
        rect((tx(max-age), y + bh + 0.08), (x-q0 - 0.04, y + bh + 0.50), fill: white, stroke: none)
        content((x-q0 - 0.08, y + bh + 0.28), anchor: "east", text(size: 8.5pt)[#txt])
      }

      let uart-resp-ms = leg.uart_resp_wire.mean / 1000.0

      bar-title(
        y1,
        [*1. HC-05 Espaçado (#c.f_legado~Hz):* *$-$#fmt(der.aoi_mem_ub_spaced_ms, digits: 1)~ms* s/ interp. ($approx$ #fmt(der.aoi_mem_ub_spaced_frames, digits: 1) quadros) ou *$-$#fmt(der.aoi_mem_ub_spaced_interp_ms, digits: 1)~ms* c/ interp.],
      )
      seg-back(0.0, der.t_legado_ret_ms, y1, rgb("#FFE4E6"), rgb("#E11D48"), true, [#fmt(der.t_legado_ret_ms)~ms])
      seg-back(der.t_legado_ret_ms, der.leg_bt_spaced_ms, y1, rgb("#FECDD3"), rgb("#BE123C"), false, [#fmt(der.leg_bt_spaced_ms)~ms (HC-05)])
      seg-back(der.t_legado_ret_ms + der.leg_bt_spaced_ms, uart-resp-ms, y1, rgb("#FDE68A"), rgb("#B45309"), false, [])
      seg-back(der.aoi_mem_ub_spaced_ms, der.t_legado_ms, y1, rgb("#F1F5F9"), rgb("#64748B"), true, [$+$#fmt(der.t_legado_ms)~ms (interp.)])

      bar-title(
        y2,
        [*2. HC-05 Contínuo (#c.f_legado~Hz):* *$-$#fmt(der.aoi_mem_ub_cont_ms, digits: 1)~ms* s/ interp. ($approx$ #fmt(der.aoi_mem_ub_cont_frames, digits: 1) quadros) ou *$-$#fmt(der.aoi_mem_ub_cont_interp_ms, digits: 1)~ms* c/ interp.],
      )
      seg-back(0.0, der.t_legado_ret_ms, y2, rgb("#FFE4E6"), rgb("#E11D48"), true, [#fmt(der.t_legado_ret_ms)~ms])
      seg-back(der.t_legado_ret_ms, der.leg_bt_cont_est_ms, y2, rgb("#FECDD3"), rgb("#BE123C"), true, [#fmt(der.leg_bt_cont_est_ms)~ms (est.)])
      seg-back(der.t_legado_ret_ms + der.leg_bt_cont_est_ms, uart-resp-ms, y2, rgb("#FEF3C7"), rgb("#B45309"), true, [])
      seg-back(der.aoi_mem_ub_cont_ms, der.t_legado_ms, y2, rgb("#F1F5F9"), rgb("#64748B"), true, [$+$#fmt(der.t_legado_ms)~ms (interp.)])

      bar-title(
        y3,
        [*3. Ponte nRF52840 (HID #fmt(c.f_hid, digits: 0)~Hz, ref.):* *$-$#fmt(der.ponte_aoi_17b_ms, digits: 1)~ms* até o SO ($<$ 1/3 de quadro, s/ interp.)],
      )
      seg-back(0.0, der.t_hid_ret_ms, y3, rgb("#D1FAE5"), rgb("#059669"), true, [])
      seg-back(der.t_hid_ret_ms, der.ponte_hw_ms, y3, rgb("#6EE7B7"), rgb("#047857"), false, [])
      seg-back(der.t_hid_ret_ms + der.ponte_hw_ms, der.ponte_uart_17b_ms, y3, rgb("#FEF3C7"), rgb("#D97706"), true, [])

      line((tx(5.2), y3 + bh / 2), (tx(der.ponte_aoi_17b_ms + 0.25), y3 + bh / 2), stroke: 0.7pt + rgb("#047857"), mark: (end: ">", scale: 0.45))
      content((tx(5.5), y3 + bh / 2), anchor: "east", align(right)[
        #set text(size: 8.0pt, fill: rgb("#065F46"))
        #set par(leading: 0.55em, first-line-indent: 0pt, justify: false)
        *Total até o SO: $-$#fmt(der.ponte_aoi_17b_ms)~ms* (mais $Delta t_"HID, Win"$)\
        (#fmt(der.ponte_uart_17b_ms)~ms UART5 + *#fmt(der.ponte_hw_ms)~ms Ponte* + #fmt(der.t_hid_ret_ms)~ms ret.)
      ])

      let lx = tx(max-age)
      let leg-row(y, fill-col, stroke-col, dashed, txt) = {
        rect(
          (lx, y),
          (lx + 0.48, y + 0.26),
          fill: fill-col,
          stroke: (paint: stroke-col, thickness: 0.7pt, dash: if dashed { "dashed" } else { "solid" }),
          radius: 0.03,
        )
        content((lx + 0.65, y + 0.13), anchor: "west", text(size: 8.0pt)[#txt])
      }

      leg-row(2.35, rgb("#FDE68A"), rgb("#B45309"), false, [*UART5 (STM32F765):* #fmt(leg.uart_resp_wire.mean)~µs (`FC 0x04`, #der.mb_resp_3reg_b~B) a #fmt(der.ponte_uart_17b_ms)~ms (`FC 0x10`, #c.mb_fc16_bytes_17~B)])
      leg-row(1.88, rgb("#FECDD3"), rgb("#BE123C"), false, [*HC-05 + Pilha BT (lim. sup.):* #fmt(der.leg_bt_spaced_ms)~ms (medido espaçado) ou #fmt(der.leg_bt_cont_est_ms)~ms (est. a #c.f_legado~Hz)])
      leg-row(1.41, rgb("#6EE7B7"), rgb("#047857"), false, [*Ponte nRF52840 (ESB #c.esb_rate_mbps~Mbps + USB HID):* #fmt(der.ponte_hw_ms)~ms medidos em hardware (`hw_total_us`)])
      leg-row(0.94, rgb("#FFE4E6"), rgb("#E11D48"), true, [*Retenção média ($T_s / 2$):* #fmt(der.t_legado_ret_ms)~ms a #c.f_legado~Hz (0 a #fmt(der.t_legado_ms)~ms) ou #fmt(der.t_hid_ret_ms)~ms a #fmt(c.f_hid, digits: 0)~Hz (0 a #fmt(der.t_hid_ms)~ms)])
      leg-row(0.47, rgb("#F1F5F9"), rgb("#64748B"), true, [*Interpolação ($T_"interp"$):* $+$#fmt(der.t_legado_ms)~ms ao interpolar duas amostras consecutivas de #c.f_legado~Hz])
      leg-row(0.00, white, rgb("#0F172A"), false, [*Bordas:* traço sólido = etapa medida (FX2LP/QPC); tracejado = janela analítica ou estimativa])
    })
    #fonte(
      [Elaborado pelo autor (2026), com base nos limites superiores médios de chegada e janelas de retenção das Tabelas @tab-legado[], @tab-sweep-legado[] e @tab-ponte-completa[] (excluindo $Delta t_"STM32"$ e $Delta t_"UE5+HMD"$, comuns às duas arquiteturas).],
    )
  ],
) <fig-timeline-comparativa>

A @tab-comparativo-zonas sintetiza o confronto por zona. Apenas a Zona B, no regime espaçado e na ponte exploratória, provém de medições diretamente comparáveis; os intervalos da Zona C constituem limites e estimativas derivados dessas medições.

#figure(
  kind: table,
  caption: [Síntese comparativa por zona entre o enlace operacional atual (HC-05 SPP a #c.f_legado~Hz) e a ponte exploratória de referência (nRF52840 HID a #fmt(c.f_hid, digits: 0)~Hz)],
  [
    #set text(size: 8.8pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (3.8cm, 1fr, 1fr),
      align: (left, left, left),
      stroke: 0.5pt,
      inset: 5pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else { none },
      [*Critério*],
      [*Sistema Atual (HC-05 SPP a #c.f_legado~Hz)*],
      [*Ponte Exploratória (nRF52840 HID a #fmt(c.f_hid, digits: 0)~Hz)*],

      [Integração com a _Unreal Engine_],
      [Temporizador solicita leitura a cada #fmt(der.t_legado_ms)~ms sobre porta COM (`Windows.h`) e aguarda resposta serial],
      [_Driver_ HID recebe relatórios a cada #fmt(der.t_hid_ms, digits: 0)~ms; jogo consome o último estado (HID padrão ou _Vendor-Defined_) sem porta COM],

      [Sincronização na _thread_ principal],
      [Original: disputava _mutex_ com a _thread_ serial. Com _patch_: retorno assíncrono sem bloqueio],
      [Consumo desacoplado no fluxo de entrada do host, sem filas de tarefas seriais],

      [Zona A: placa e `UART5` (#fmt(c.uart_baud, digits: 0)~baud)],
      [#fmt(der.leg_bike_ms)~ms medidos (`bike_total_us`: #fmt(leg.uart_req_wire.mean)~µs pergunta + #fmt(leg.stm32_turnaround.mean)~µs `STM32F765` + #fmt(leg.uart_resp_wire.mean)~µs resposta `FC 0x04`)],
      [#fmt(ponte.host_usb_tx_rx_irq.mean)~µs (resíduo CDC) em bancada; #fmt(der.ponte_uart_15b_ms) a #fmt(der.ponte_uart_17b_ms)~ms em escrita `FC 0x10` (#c.mb_fc16_bytes_15 a #c.mb_fc16_bytes_17~B) ou #fmt(der.leg_bike_ms)~ms via `FC 0x04`],

      [Zona B: transporte sem fio até o computador],
      [$#fmt(der.leg_bt_spaced_ms) plus.minus #fmt(ic95(leg.bt_total) / 1000.0)$~ms medidos (espaçado, #fmt(der.leg_2b_pct, digits: 0)% fragmentados); \~#fmt(der.leg_bt_cont_est_ms)~ms estimados a #c.f_legado~Hz (sem FX2LP)],
      [$#fmt(der.ponte_hw_ms) plus.minus #fmt(ic95(ponte.hw_total) / 1000.0)$~ms medidos em hardware (`hw_total_us`: #fmt(der.ponte_determ_us)~µs determinísticos + #fmt(der.ponte_esperas_1khz_us / 1000.0)~ms de esperas de 1~kHz)],

      [Zona C: idade do dado até o quadro (#c.f_hmd_90~Hz, sem $Delta t_"STM32"$)],
      [Limite superior sem interpolação: #fmt(der.aoi_mem_ub_cont_ms, digits: 1) a #fmt(der.aoi_mem_ub_spaced_ms, digits: 1)~ms (simétrico: \~#fmt(der.aoi_mem_sym_cont_ms, digits: 1) a #fmt(der.aoi_mem_sym_spaced_ms, digits: 1)~ms); +#fmt(der.t_legado_ms)~ms com interpolação],
      [Acoplado à `UART5`: \~#fmt(der.ponte_aoi_min_ms, digits: 1) a #fmt(der.ponte_aoi_max_ms, digits: 1)~ms médios até o _driver_ USB, mais $Delta t_"HID, Win"$ e renderização],

      [Limite de taxa de atualização],
      [Satura em $#fmt(der.sw_sat_mean) plus.minus #fmt(der.sw_sat_std)$~Hz (faixa de #fmt(der.sw_sat_rate_min) a #fmt(der.sw_sat_rate_max)~Hz; RTT ativo de #fmt(der.sw_sat_rtt_min) a #fmt(der.sw_sat_rtt_max)~ms)],
      [#fmt(c.f_hid, digits: 0)~Hz no enlace RF/HID (0 perdas nos #fmt(ponte.total_e2e.n, digits: 0) ensaios pareados); teto na `UART5` a #fmt(c.uart_baud, digits: 0)~baud de \~#fmt(der.uart_fc04_max_hz, digits: 0) a #fmt(der.uart_fc16_15b_max_hz, digits: 0)~Hz],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-comparativo-zonas>

Os dados obtidos até aqui permitem estruturar uma estratégia incremental de melhorias orientada por medições, sem impor alterações prematuras ao _hardware_ da plataforma V-FES-Cycling:

- *Nível 1 (intervenções exclusivamente em _software_ e _firmware_, sem alteração de _hardware_):* consolidar as correções de concorrência na _Unreal Engine_ 5.4.4, quantificar o impacto real em `FrameTime` e na suavidade da animação (comparando interpolação e predição circular a \~#c.f_legado~Hz), investigar o desvio de $#fmt-signed(der.pb13_baud_err_pct)%$ no _clock_ HSI da `UART5` e implementar o supervisor _deadman_ local no `STM32F765`.
- *Nível 2 (desacoplamento de plataforma e portabilidade):* isolar o protocolo de comunicação de `Windows.h` e da seleção manual de porta COM por meio de uma interface abstrata de transporte no motor gráfico, viabilizando a avaliação de portabilidade para sistemas operacionais alternativos e capacetes autônomos (como o Meta Quest 3, previsto como trabalho futuro por #citeonline(<sousa2026>)).
- *Nível 3 (alteração do enlace sem fio, condicionada a evidências e aprovação técnica):* caso os ensaios pendentes no motor gráfico, os requisitos de segurança de dados (autenticação e proteção _anti-replay_) ou a portabilidade para dispositivos _standalone_ demonstrem que os limites físicos do `HC-05` (saturação em \~#fmt(der.sw_sat_mean, digits: 1)~Hz, fragmentação bimodal de #fmt(leg.rx_frame_span_2b.med / 1000.0)~ms e dependência de SPP) comprometem a operação pretendida, a ponte exploratória `nRF52840` medida no Experimento II fornece um ponto de referência quantitativo já caracterizado para decisão conjunta com a coordenação técnica do projeto.

== Limitações Atuais, Próximos Passos e Considerações Parciais <sec-limitacoes-tcc1>

Os segmentos com borda tracejada na @fig-timeline-comparativa assinalam as parcelas ainda não medidas até o momento. Cinco frentes permanecem planejadas para a continuidade deste trabalho, listadas por ordem de prioridade:

1. *Segurança clínica local no `STM32F765`:* a interrupção segura dos #c.fes_canais_fisicos canais de eletroestimulação diante de queda do enlace ou travamento do computador deve ocorrer fisicamente no microcontrolador da placa HCFES, em consonância com requisitos de segurança sob falha única e ciclo de vida de _software_ médico #cites(<iec60601_1>, <iec60601_2_10>, <iec62304>). Essa etapa demanda implementar no `STM32F765` a máquina de estados segura especificada na @sec-frente-stm32, refinar o limiar $T_"deadman"$ conforme a taxa efetiva medida na _Unreal Engine_ e validar o corte físico em bancada com carga resistiva, sem paciente.
2. *Medição quantitativa dentro da _Unreal Engine_ 5.4.4:* o Experimento I executou em Python/`pyserial` fora do motor gráfico, enquanto a validação do _patch_ em `ModbusRTUMasterComponent.cpp` foi qualitativa. Resta comparar três cenários (cliente Modbus isolado, _Unreal Engine_ original e _Unreal Engine_ corrigida), registrando `FrameTime` (`csvprofile`), a distribuição dos intervalos entre quadros `FC 0x04` em `PD2` durante a execução do jogo, o impacto de escritas pontuais `FC 0x10` de configuração FES (até #der.fes_cfg_payload_b~B de _payload_), a taxa efetivamente consumida pelo avatar e o comportamento de interpolação frente à predição de curto prazo a \~#c.f_legado~Hz.
3. *Pilha HID no Windows e atraso interno do `STM32F765`:* o Experimento II mediu a entrega no _kernel_ Linux (`os_rx_sched_us` $= #fmt(ponte.os_rx_sched.mean) thin mu"s"$ via `evdev`) com relatório HID padrão de #c.esb_payload_b~B. Falta aferir o equivalente no Windows ($Delta t_"HID, Win"$) com descritor HID _Vendor-Defined_ e canal CDC-ACM paralelo, bem como instrumentar o atraso interno de amostragem e filtragem do `STM32F765` ($Delta t_"STM32"$), que engloba o período do laço principal e a média móvel de 10 amostras do ADC do guidão.
4. *Controles adicionais no Experimento I:* para descartar eventual efeito do observador causado pelos \~24~MB/s do FX2LP sobre o controlador USB compartilhado com o adaptador Bluetooth interno e explicar a diferença entre os #fmt(leg.total_rtt.mean / 1000.0)~ms do regime espaçado e os #fmt(sweep-at(45).rtt_ms)~ms do regime contínuo, é necessário repetir a coleta com `--no-sigrok` e realizar decomposição com FX2LP em ritmo contínuo de #c.f_legado~Hz, utilizando _timeout_ de #c.resp_timeout_rec_ms~ms (eliminando o risco de censura à direita em #c.resp_timeout_ms~ms), registrando o tamanho de cada fragmento `ser.read` e executando múltiplas repetições na varredura para cálculo de intervalos de confiança.
5. *Ensaios prolongados, interferência de RF e portabilidade:* o Experimento II durou #fmt(der.ponte_dur_s)~s em linha de visada curta no canal #c.esb_canal, sem contabilizar a razão global `D5`/`D2` nem exercitar retransmissões ou quedas de sinal. Caso o Nível 3 venha a ser adotado ou avaliado em maior profundidade, serão necessários ensaios prolongados em distância clínica realista sob interferência controlada em 2,4~GHz, validação do pareamento por correlação de intervalos inter-disparo e testes de coexistência ou _fallback_ BLE HID voltados a dispositivos autônomos.

Em síntese, os resultados preliminares já obtidos demonstram que os travamentos e saltos mais perceptíveis da plataforma V-FES-Cycling decorriam de defeitos de concorrência no componente serial C++ da _Unreal Engine_, já identificados e mitigados, enquanto a caracterização física a 24~MHz isolou os limites estruturais do enlace `HC-05` (93,88% do RTT no enlace Bluetooth, 77% de fragmentação bimodal e saturação em $#fmt(der.sw_sat_mean) plus.minus #fmt(der.sw_sat_std)$~Hz, média $plus.minus s$ entre faixas). Esses dados fornecem uma linha de base reproduzível para orientar as medições no motor gráfico e a priorização das melhorias de robustez, segurança clínica, portabilidade e desempenho previstas para a continuidade do trabalho.
