#import "../fixos/template.typ": *
#import "@preview/zap:0.6.0"
#import "dados_experimentos.typ": c, der, fmt, fonte, stroke-ibge

= Fundamentação Teórica <cap:fundamentacao>

== Ciclismo Assistido por FES e a Plataforma V-FES-Cycling <sec-fund-vfes>

O ciclismo assistido por eletroestimulação funcional (_Functional Electrical Stimulation Cycling_, FES-Cycling) aplica trens de pulsos elétricos sincronizados ao ângulo da manivela para recrutar grupos musculares dos membros inferiores em pessoas com lesão medular espinhal (LME). A revisão sistemática de #citeonline(<vanderscheer2021fes>) consolida benefícios cardiovasculares, metabólicos e musculoesqueléticos dessa modalidade, e experiências de engenharia de reabilitação demonstram sua aplicação prática em triciclos instrumentados @bo2017cycling. Dois fatores limitam a continuidade dessas sessões: a fadiga muscular precoce provocada pelo recrutamento não fisiológico de fibras musculares na estimulação elétrica @ibitoye2016fatigue e a baixa adesão associada à repetitividade do exercício em ambiente clínico @sousa2026.

A base eletrônica do triciclo utilizado neste estudo provém do estimulador de código aberto HCFES (_High-Capacity Functional Electrical Stimulation_), proposto e validado por #citeonline(<coelho_magalhaes2022hcfes>). A placa é gerenciada por um microcontrolador ARM Cortex-M7 `STM32F765VGTx` @stm32f765_ds11532 e gera pulsos bifásicos simétricos de corrente constante em #c.fes_canais_fisicos canais físicos de potência multiplexados em #c.fes_saidas saídas independentes (`1L`/`1R` a `4L`/`4R`), compatíveis com a defasagem de 180° do ciclo de pedalada @sousa2026.

Sobre essa base, #citeonline(<sousa2026>) desenvolveu a plataforma V-FES-Cycling, integrando o triciclo reclinado a um _exergame_ em Realidade Virtual (RV) implementado na _Unreal Engine_ 5.4.4 (modos imersivo, com capacete HTC Vive Pro 2 a #c.f_hmd_90~Hz, e não imersivo). O sensoriamento físico emprega um _encoder_ incremental de 360~PPR acoplado ao eixo do pedal (operado em quadratura $times 4$ no temporizador do `STM32F765`, resultando em 1~440~CPR) e um sensor magnético Hall `49E` com filtro de média móvel de 10 amostras por DMA para a direção do guidão. O `STM32F765` executa localmente a geração e a temporização dos pulsos FES e expõe os sensores e parâmetros de estimulação como escravo Modbus RTU via `UART5` (`PB13` e `PD2`, a #fmt(c.uart_baud, digits: 0)~baud, formato `8N1`) conectada a um módulo Bluetooth Clássico `HC-05`.

No _firmware_ operacional, o mapa de registradores de entrada (código de função, _Function Code_, `FC 0x04`) declara #c.mb_regs_all posições (`0x0000` a `0x000C`): versão, estado, ângulo do pedal (`0x0002`), cadência (`0x0003`), guidão (`0x0004`, realocado para formar bloco contíguo com pedal e cadência) e oito leituras de corrente (atualmente desativadas). Os parâmetros de estimulação residem em registradores de retenção (_Holding Registers_, escritos via `FC 0x10`) em blocos de #c.fes_regs_por_canal registradores por canal físico (#c.fes_canais_fisicos canais $times$ #c.fes_regs_por_canal registradores $times$ 2~bytes $=$ #der.fes_cfg_payload_b~bytes de _payload_ na reconfiguração completa), transmitidos apenas sob alteração pelo operador. Para leituras periódicas `FC 0x04` (3~bytes de cabeçalho, $2 times N$ bytes de dados e 2~bytes de `CRC16`, a #c.uart_bits_per_byte~bits por byte em `8N1`), os tempos nominais na linha `UART5` são dados pelas Equações @eq-uart-req[], @eq-uart-resp-prat[] e @eq-uart-resp-13[]:

$
  t_"UART, req" = (#c.mb_req_bytes times #c.uart_bits_per_byte) / #fmt(c.uart_baud, digits: 0) = #fmt(der.uart_req_us) thin mu"s"
$ <eq-uart-req>

$
  t_"UART, resp (2 a 3 reg)" = (#(der.mb_resp_2reg_b * c.uart_bits_per_byte) " a " #(der.mb_resp_3reg_b * c.uart_bits_per_byte)) / #fmt(c.uart_baud, digits: 0) = #fmt(der.uart_resp_2reg_us) thin mu"s a " #fmt(der.uart_resp_3reg_us) thin mu"s"
$ <eq-uart-resp-prat>

$
  t_"UART, resp (13 reg)" = (#der.mb_resp_13reg_b times #c.uart_bits_per_byte) / #fmt(c.uart_baud, digits: 0) = #fmt(der.uart_resp_13reg_us / 1000.0) " ms"
$ <eq-uart-resp-13>

Na operação prática de 2 a 3 registradores, a passagem física dos bytes entre `HC-05` e `STM32F765` consome de #fmt(der.uart_ciclo_2reg_us / 1000.0)~ms a #fmt(der.uart_ciclo_3reg_us / 1000.0)~ms por ciclo (ou #fmt(der.uart_ciclo_13reg_us / 1000.0)~ms para os #c.mb_regs_all registradores).

== Realidade Virtual, Latência e _Age of Information_ <sec-fund-rv-aoi>

Capacetes de Realidade Virtual modernos operam tipicamente a #c.f_hmd_90~Hz ou #c.f_hmd_120~Hz, dispondo de janelas de #fmt(der.t_hmd_90_ms)~ms ou #fmt(der.t_hmd_120_ms)~ms para renderizar e apresentar cada quadro. Conforme revisado por #citeonline(<laviola2000cybersickness>) e #citeonline(<stauffert2020latency>), atrasos excessivos e variabilidade temporal (_jitter_) entre a ação motora do usuário e a resposta visual no ambiente virtual agravam conflitos sensoriais associados ao _cybersickness_ e reduzem a sensação de presença. Em um _exergame_ de ciclismo em primeira pessoa, a dessincronização entre a pedalada física, o esterçamento do guidão e o deslocamento do avatar constitui fonte direta de desconforto.

Para quantificar quão atualizada é a telemetria consumida pelo motor gráfico no instante em que um quadro é montado, o conceito de idade da informação (_Age of Information_, AoI), formalizado por #citeonline(<kaul2012realtime>) e consolidado por #citeonline(<yates2021aoi_survey>), oferece uma métrica mais adequada do que o atraso isolado de um pacote na rede. Se a última atualização de sensores recebida pelo consumidor foi gerada no instante $u(t)$, a idade da informação no instante $t$ é definida por $Delta(t) = t - u(t)$. Conforme ilustrado na @fig-aoi-conceito, cada amostra gerada em $u_k$ chega ao receptor no instante $t_k = u_k + t_"volta"$, fazendo a curva cair ao piso imposto pelo transporte ($t_"volta"$). Entre chegadas sucessivas separadas pelo período $T_s$, $Delta(t)$ cresce linearmente com inclinação unitária até o pico $t_"volta" + T_s$, resultando em idade média $t_"volta" + T_s / 2$ na ausência de enfileiramento. Esse perfil em dente de serra evidencia dois efeitos diretos sobre a telemetria em RV:

1. *Retenção entre atualizações:* mesmo que o transporte fosse instantâneo, uma fonte consultada a período $T_s$ impõe retenção média $T_s / 2$ em memória até o quadro seguinte.
2. *Degradação por enfileiramento:* políticas de fila _First-In, First-Out_ (FIFO) sob saturação aumentam a AoI ao entregar estados obsoletos, ao passo que a semântica de estado (sobrescrever o _buffer_ com o dado mais recente, descartando pacotes atrasados) minimiza a idade efetiva da informação @yates2021aoi_survey.

#figure(
  kind: image,
  caption: [Evolução temporal em dente de serra da idade da informação ($Delta(t)$) sob consulta periódica (com efeito de atraso/enfileiramento em $t_3$) comparada a uma atualização de alta taxa],
  [
    #set par(leading: 0.65em, spacing: 0.65em, first-line-indent: 0pt, justify: false)
    #zap.cetz.canvas(length: 0.92cm, {
      import zap.cetz.draw: circle, content, line

      let w = 7.6
      let h = 5.15
      let tv = 1.2
      let ts = 2.0
      let dq = 0.85 // atraso extra por fila/fragmentacao em t3
      let peak = tv + ts
      let mean = tv + ts / 2.0
      let peak_q = peak + dq

      // Eixos principais
      line((0, 0), (w + 0.35, 0), stroke: 0.8pt, mark: (end: ">", scale: 0.5))
      line((0, 0), (0, h), stroke: 0.8pt, mark: (end: ">", scale: 0.5))

      content((4.4, -0.95), text(size: 8.8pt, weight: "bold")[Tempo $t$])
      content((-1.95, 2.45), angle: 90deg, text(size: 8.8pt, weight: "bold")[Idade da informação $Delta(t)$])

      // Linhas horizontais de referencia da curva periodica nominal
      line((0, tv), (w, tv), stroke: (paint: rgb("#CBD5E1"), thickness: 0.6pt, dash: "dashed"))
      line((0, mean), (w, mean), stroke: (paint: rgb("#EA580C"), thickness: 0.65pt, dash: "dashed"))
      line((0, peak), (w, peak), stroke: (paint: rgb("#CBD5E1"), thickness: 0.6pt, dash: "dashed"))

      // Marcacoes no eixo Y
      line((-0.10, tv), (0.05, tv), stroke: 0.7pt)
      content((-0.18, tv), anchor: "east", text(size: 8.2pt)[$t_"volta"$])

      line((-0.10, mean), (0.05, mean), stroke: 0.7pt + rgb("#EA580C"))
      content((-0.18, mean), anchor: "east", text(size: 8.2pt, fill: rgb("#C2410C"))[$t_"volta" + T_s / 2$])

      line((-0.10, peak), (0.05, peak), stroke: 0.7pt)
      content((-0.18, peak), anchor: "east", text(size: 8.2pt)[$t_"volta" + T_s$])

      // Instantes de geracao u_k e chegada t_k
      let u1 = 0.4
      let u2 = u1 + ts
      let u3 = u2 + ts
      let t1 = u1 + tv
      let t2 = u2 + tv
      let t3 = u3 + tv + dq // chegada atrasada por fila/fragmentacao

      // Curva verde (fundo): alta taxa de atualizacao (menor piso e menor periodo)
      let g_tv = 0.22
      let g_ts = 0.42
      let g_peak = g_tv + g_ts
      for i in range(18) {
        let x0 = i * g_ts
        let x1 = x0 + g_ts
        if x1 <= w {
          line((x0, g_tv), (x1, g_peak), stroke: 0.85pt + rgb("#10B981"))
          line((x1, g_peak), (x1, g_tv), stroke: 0.7pt + rgb("#10B981"))
        }
      }
      let x_last = 18 * g_ts
      line((x_last, g_tv), (w, g_tv + (w - x_last)), stroke: 0.85pt + rgb("#10B981"))

      // Projecoes 45 graus u_k -> chegada e linhas verticais
      line((u1, 0), (t1, tv), stroke: (paint: rgb("#64748B"), thickness: 0.6pt, dash: "dotted"))
      line((t1, 0), (t1, tv), stroke: (paint: rgb("#94A3B8"), thickness: 0.55pt, dash: "dotted"))

      line((u2, 0), (t2, tv), stroke: (paint: rgb("#64748B"), thickness: 0.6pt, dash: "dotted"))
      line((t2, 0), (t2, tv), stroke: (paint: rgb("#94A3B8"), thickness: 0.55pt, dash: "dotted"))

      line((u3, 0), (t3, tv + dq), stroke: (paint: rgb("#B45309"), thickness: 0.65pt, dash: "dotted"))
      line((t3, 0), (t3, tv + dq), stroke: (paint: rgb("#D97706"), thickness: 0.6pt, dash: "dotted"))

      // Ticks no eixo X
      for (xv, lbl, col) in (
        (u1, [$u_1$], rgb("#475569")),
        (t1, [$t_1$], rgb("#B91C1C")),
        (u2, [$u_2$], rgb("#475569")),
        (t2, [$t_2$], rgb("#B91C1C")),
        (u3, [$u_3$], rgb("#475569")),
        (t3, [$t_3$], rgb("#B45309")),
      ) {
        line((xv, -0.09), (xv, 0.06), stroke: 0.7pt + col)
        content((xv, -0.22), anchor: "north", text(size: 8.0pt, fill: col)[#lbl])
      }

      // Destaque horizontal t_volta = t1 - u1 abaixo do eixo X
      line(
        (u1 + 0.04, -0.68),
        (t1 - 0.04, -0.68),
        stroke: 0.65pt + rgb("#475569"),
        mark: (start: ">", end: ">", scale: 0.35),
      )
      content(((u1 + t1) / 2.0, -0.92), text(size: 7.8pt, fill: rgb("#334155"))[$t_"volta"$])

      // Curva vermelha: consulta periodica (nominal ate t2, atrasada em t3)
      line((0, peak - t1), (t1, peak), stroke: 1.25pt + rgb("#DC2626"))
      line((t1, peak), (t1, tv), stroke: 1.0pt + rgb("#DC2626"))
      line((t1, tv), (t2, peak), stroke: 1.25pt + rgb("#DC2626"))
      line((t2, peak), (t2, tv), stroke: 1.0pt + rgb("#DC2626"))
      // Segmento com atraso extra (+dq) ate t3
      line((t2, tv), (t3, peak_q), stroke: 1.25pt + rgb("#DC2626"))
      line((t3, peak_q), (t3, tv + dq), stroke: 1.0pt + rgb("#DC2626"))
      line((t3, tv + dq), (w, tv + dq + (w - t3)), stroke: 1.25pt + rgb("#DC2626"))

      // Pontos de chegada t1, t2 (nominais) e t3 (atrasado)
      for tx in (t1, t2) {
        circle((tx, tv), radius: 0.06, fill: rgb("#DC2626"), stroke: 0.5pt + white)
      }
      circle((t3, tv + dq), radius: 0.065, fill: rgb("#D97706"), stroke: 0.5pt + white)

      // Cotagem do periodo nominal Ts acima dos picos t1 e t2
      line((t1, peak + 0.08), (t1, peak + 0.48), stroke: (paint: rgb("#94A3B8"), thickness: 0.55pt, dash: "dotted"))
      line((t2, peak + 0.08), (t2, peak + 0.48), stroke: (paint: rgb("#94A3B8"), thickness: 0.55pt, dash: "dotted"))
      line(
        (t1 + 0.04, peak + 0.34),
        (t2 - 0.04, peak + 0.34),
        stroke: 0.7pt + rgb("#334155"),
        mark: (start: ">", end: ">", scale: 0.38),
      )
      content(((t1 + t2) / 2.0, peak + 0.58), text(size: 8.0pt, fill: rgb("#1E293B"))[Período $T_s$])

      // Anotacao do pico extra e da chegada obsoleta por fila/atraso em t3
      line(
        (t3 + 0.12, peak + 0.03),
        (t3 + 0.12, peak_q - 0.03),
        stroke: 0.7pt + rgb("#B45309"),
        mark: (start: ">", end: ">", scale: 0.35),
      )
      content(
        (t3 + 0.22, (peak + peak_q) / 2.0),
        anchor: "west",
        text(size: 7.3pt, fill: rgb("#92400E"))[Atraso de fila\ / _jitter_ ($+delta$)],
      )

      // Cotagens verticais a direita: piso de transporte e retencao nominal
      let bx = w + 0.25
      line((bx, 0.05), (bx, tv - 0.05), stroke: 0.7pt + rgb("#475569"), mark: (start: ">", end: ">", scale: 0.38))
      content((bx + 0.16, tv / 2.0), anchor: "west", text(size: 7.6pt, fill: rgb("#334155"))[Piso de\ transporte])

      line((bx, tv + 0.05), (bx, peak - 0.05), stroke: 0.7pt + rgb("#DC2626"), mark: (start: ">", end: ">", scale: 0.38))
      content((bx + 0.16, mean), anchor: "west", text(size: 7.6pt, fill: rgb("#B91C1C"))[Retenção\ ($T_s$)])

      // Legenda autoajustavel no canto superior direito (sem vazamento de texto)
      content(
        (w + 1.55, h + 0.05),
        anchor: "north-east",
        box(
          fill: rgb("#FFFFFF"),
          stroke: 0.55pt + rgb("#CBD5E1"),
          radius: 2.5pt,
          inset: (x: 6pt, y: 4.5pt),
          grid(
            columns: (auto, auto),
            column-gutter: 5pt,
            row-gutter: 4pt,
            align: horizon,
            box(width: 13pt, height: 1.4pt, fill: rgb("#DC2626")),
            text(size: 7.4pt)[Consulta periódica (maior $t_"volta"$ e $T_s$)],
            box(width: 13pt, height: 1.1pt, fill: rgb("#10B981")),
            text(size: 7.4pt)[Alta taxa de atualização (menor $t_"volta"$ e $T_s$)],
          ),
        ),
      )
    })
    #fonte([Elaborado pelo autor (2026), com base em #citeonline(<kaul2012realtime>) e #citeonline(<yates2021aoi_survey>).])
  ],
) <fig-aoi-conceito>

Quando a taxa de atualização dos sensores é inferior à taxa de quadros do HMD (como #c.f_legado~Hz frente a #c.f_hmd_90~Hz), motores gráficos recorrem a interpolação entre amostras passadas ou a predição de curto prazo. A interpolação produz movimento visualmente suave, mas impõe uma janela fixa adicional de atraso ($T_"interp" = T_s$); a predição linear com tratamento circular (`359°` $arrow.r$ `0°`) evita essa janela extra, mas amplifica erros sob acelerações rápidas ou mudanças bruscas no guidão e não elimina o atraso físico nem o _jitter_ do transporte.

== Comunicação e Protocolos em Sistemas Ciberfísicos <sec-fund-comunicacao>

A comunicação entre o microcontrolador do triciclo e o sistema de RV atravessa diferentes camadas físicas e lógicas, cujas propriedades determinam o teto de desempenho e a previsibilidade temporal da plataforma.

Na interface serial local (`UART5`), o `STM32F765` combina recepção por DMA com interrupção de linha ociosa (`IDLE`), liberando a CPU durante a transferência de bytes e sinalizando o término do quadro após um caractere de silêncio @stm32f76x_rm0410. A precisão do _baud rate_ depende da estabilidade do relógio de referência: o oscilador RC interno (`HSI`, #c.hsi_mhz~MHz) possui tolerância de fábrica especificada em $plus.minus #c.hsi_tol_pct%$ a 25~°C @stm32f765_ds11532, ao passo que a recepção UART com superamostragem de 16 vezes tolera desvios combinados de relógio em torno de #fmt(c.uart_margin_pct, digits: 1)% antes de apresentar erros de enquadramento @stm32f76x_rm0410.

Sobre essa interface serial, a plataforma emprega o protocolo Modbus RTU #cites(<modbus_app_v11b3>, <modbus_serial_v102>). Trata-se de um protocolo mestre-escravo _half-duplex_ síncrono em transação: cada ciclo de leitura exige o envio de uma requisição (`FC 0x04`) e a espera integral pela resposta protegida por `CRC16`, o que limita a taxa efetiva a $1 / "RTT"$ quando as consultas são serializadas. A especificação serial delimita quadros por intervalos de silêncio na linha @modbus_serial_v102, premissa violada quando os bytes atravessam túneis sem fio que reagrupam ou fragmentam o fluxo.

No enlace sem fio atual, o módulo `HC-05` opera sobre Bluetooth Clássico com perfil _Serial Port Profile_ (SPP) sobre RFCOMM, expondo uma porta serial virtual (COM) no sistema operacional. Por tratar o tráfego como fluxo contínuo de bytes e não como datagramas delimitados por aplicação, o _buffer_ do módulo e o escalonamento do controlador Bluetooth podem dividir uma resposta curta de 11~bytes em múltiplos pacotes RFCOMM, introduzindo _jitter_ bimodal e exigindo configuração cuidadosa de _timeouts_ inter-byte no computador.

Em contraste, alternativas de comunicação baseadas em pacotes ou relatórios de estado apresentam características distintas. O _Bluetooth Low Energy_ (BLE) oferece suporte nativo em computadores e capacetes autônomos sem receptor externo, porém vincula a cadência aos intervalos de conexão negociados pela pilha do sistema operacional. Já o protocolo proprietário _Enhanced ShockBurst_ (ESB) em 2,4~GHz dos microcontroladores Nordic `nRF52840` @nordic2023 transmite pacotes curtos a 2~Mbps com reconhecimento em hardware, podendo entregar o estado mais recente ao computador por meio de um _endpoint_ de interrupção _USB Human Interface Device_ (HID) _Full-Speed_. Pela especificação USB 2.0 (Tabelas 5-7, 9-13 e 11-2), esse tipo de _endpoint_ admite intervalo mínimo de consulta de 1 quadro (1~ms, equivalente a 1~000~Hz) #cite(<usb2000>, supplement: [p. 50, 269, 301]), dispensando _drivers_ proprietários e configuração manual de porta COM.

== Qualidade de Software, Concorrência e Portabilidade <sec-fund-qualidade>

Para estruturar a avaliação e a melhoria da plataforma sob a perspectiva de Engenharia de Software sem vincular o projeto a uma troca específica de _hardware_, adota-se como referência o modelo de qualidade de produto da norma ISO/IEC 25010:2023 @iso25010_2023. Em sua segunda edição, o modelo define nove características de qualidade de produto, contemplando explicitamente eficiência de desempenho (_performance efficiency_), confiabilidade (_reliability_), segurança da informação (_security_), segurança operacional (_safety_), manutenibilidade (_maintainability_) e flexibilidade (_flexibility_, que engloba adaptabilidade e portabilidade). Essa separação entre _security_ e _safety_ reflete diretamente as duas frentes de proteção necessárias em um sistema ciberfísico de reabilitação.

Na camada de aplicação em motores gráficos como a _Unreal Engine_ 5, a renderização e a lógica de cena concentram-se na _thread_ principal (`GameThread`). Operações bloqueantes de entrada e saída serial precisam executar em _threads_ auxiliares, mas o compartilhamento inadequado de primitivas de sincronização (_mutexes_) entre o laço de E/S e a `GameThread` provoca inversão de bloqueio e picos de `FrameTime`. De modo análogo, o disparo de tarefas assíncronas por temporizador fixo sem controle de concorrência acumula trabalho pendente sempre que o tempo de resposta do enlace excede o período configurado.

Quanto à portabilidade e à manutenibilidade, o acoplamento direto entre componentes de jogo e chamadas específicas de sistema operacional (como `CreateFile`, `ReadFile` e `COMMTIMEOUTS` de `Windows.h`) impede a compilação multiplataforma e bloqueia a migração da interface de controle para capacetes autônomos baseados em Android, como o Meta Quest 3, apontado como evolução desejável por #citeonline(<sousa2026>). O isolamento da comunicação por meio de interfaces abstratas de transporte restringe dependências de plataforma a adaptadores substituíveis.

== Segurança Clínica Operacional e Segurança de Dados <sec-fund-seguranca>

Por atuar com correntes elétricas aplicadas à superfície corporal, a plataforma V-FES-Cycling enquadra-se no domínio conceitual de equipamentos eletromédicos e estimuladores neuromusculares tratados pelas normas IEC 60601-1 @iec60601_1 e IEC 60601-2-10 @iec60601_2_10, bem como dos processos de ciclo de vida de _software_ médico da IEC 62304 @iec62304. Dois princípios dessas normas incidem diretamente sobre a arquitetura de _software_ e os procedimentos de bancada:

1. *Segurança sob falha única (_single fault condition_) e supervisor local:* uma falha na camada de comunicação sem fio ou o travamento do computador de RV não pode manter a estimulação elétrica ativa indefinidamente. O desligamento físico seguro precisa residir no controlador embarcado (`STM32F765`), apoiado por temporizador _deadman_ de aplicação, _watchdog_ independente em hardware (`IWDG`) @stm32f76x_rm0410 e proibição de religamento automático sem intervenção explícita do operador.
2. *Isolação elétrica em bancada:* em medições com estágio de potência ativo, a ligação de terras entre extremidades sem fio por meio de instrumentos alimentados pelo computador viola a barreira de isolação galvânica, exigindo instrumentação isolada e validação inicial exclusivamente sobre cargas resistivas equivalentes, sem paciente.

No plano da segurança de dados (_security_), o `CRC16` do Modbus RTU detecta erros aleatórios de transmissão, mas não provê confidencialidade, autenticação de origem nem proteção contra repetição de pacotes (_replay_). Em arquiteturas sem fio dedicadas avaliadas como alternativa, a proteção de quadros curtos de telemetria e comando pode empregar cifra autenticada baseada em cifra de bloco AES-128 (combinando cifragem em modo contador CTR e código de integridade CBC-MAC, princípio padronizado no modo CCM por #citeonline(<nist_sp800_38c>)), executável com baixa sobrecarga nos aceleradores `ECB` em hardware de microcontroladores como o `nRF52840` @nordic2023. Adicionalmente, o desenvolvimento de _firmware_ embarcado em Rust (`no_std`) com o ecossistema assíncrono Embassy #cites(<embassy_nrf2026>, <embassy_usb2026>, <nordic_mpsl2026>, <nordic_sdc2026>) elimina em tempo de compilação classes comuns de falhas de memória e condições de corrida sem introduzir coletor de lixo, preservando previsibilidade temporal para rotinas críticas de rádio e USB.

== Trabalhos Relacionados <sec-trabalhos-relacionados>

A literatura recente apresenta iniciativas distintas que combinam ciclismo terapêutico, eletroestimulação funcional e Realidade Virtual, mas poucos estudos analisam quantitativamente os gargalos da camada de integração de _software_, comunicação e segurança operacional.

No eixo de sistemas de FES-Cycling sem imersão em RV, #citeonline(<bo2017cycling>) apresentaram o desenvolvimento de um triciclo instrumentado para paraplégicos voltado ao _Cybathlon_, enquanto #citeonline(<coelho_magalhaes2022hcfes>) validaram a placa aberta HCFES, estabelecendo o _hardware_ de estimulação posteriormente herdado pela plataforma V-FES-Cycling.

Integrando FES-Cycling a ambientes virtuais, o sistema _iCycle_ avaliado por #citeonline(<duffell2019icycle>) combinou estimulação elétrica e _biofeedback_ de corrida em RV não imersiva para indivíduos com LME incompleta, observando ganhos na função voluntária, mas sem detalhar métricas de latência de comunicação ou arquiteturas portáteis para HMD. Em direção complementar, #citeonline(<demongeot2023hybrid>) combinaram FES e exoesqueleto em um sistema háptico híbrido voltado a enriquecer a experiência em RV imersiva, com foco na percepção háptica e não no diagnóstico de enlace sem fio ou de concorrência em motor gráfico.

Quanto à portabilidade para capacetes autônomos, o sistema _PedaleoVR_ @rojo2023pedaleovr demonstrou a usabilidade de uma aplicação de ciclismo em RV executada diretamente em um Oculus Quest 2 acoplado a sensor inercial via Bluetooth. Contudo, o _PedaleoVR_ não integra eletroestimulação funcional nem os requisitos de segurança clínica e comunicação bidirecional de parâmetros exigidos por um estimulador multicanal.

Por fim, #citeonline(<sousa2026>) reuniu a placa HCFES e um _exergame_ autoral na _Unreal Engine_ 5.4.4 com suporte a modos imersivo e não imersivo. A validação da comunicação nessa dissertação, porém, limitou-se à latência local na interface UART em bancada, sem isolar o atraso do enlace Bluetooth/Windows, sem diagnosticar defeitos de concorrência na `GameThread`, sem implementar supervisor _deadman_ local no `STM32F765` e mantendo dependência de `Windows.h` e porta COM manual. A @tab-trabalhos-relacionados sintetiza essa comparação e evidencia a lacuna endereçada por este trabalho.

#figure(
  kind: table,
  caption: [Comparação entre trabalhos relacionados de FES-Cycling/ciclismo em RV e o foco de Engenharia de Software deste trabalho],
  [
    #set text(size: 8.3pt)
    #set par(
      first-line-indent: 0pt,
      leading: 0.65em,
      spacing: 0.65em,
      justify: false,
    )
    #table(
      columns: (2.7cm, 1.4cm, 2.1cm, 2.5cm, 2.2cm, 1fr),
      align: (left, center, left, left, left, left),
      stroke: stroke-ibge(7),
      inset: 4pt,
      fill: (x, y) => if y == 0 { rgb("#E2E8F0") } else if y == 7 {
        rgb("#F8FAFC")
      } else { none },
      [*Trabalho*], [*FES*], [*Modalidade RV*], [*Comunicação / Análise Temporal*], [*Segurança Operacional / Dados*], [*Portabilidade / Enfoque*],

      [#citeonline(<bo2017cycling>)], [Sim (comercial)], [Não aplicável], [Controle embarcado local], [Protocolo de supervisão em prova], [Foco em triciclo FES-Cycling para _Cybathlon_.],
      [#citeonline(<coelho_magalhaes2022hcfes>)], [Sim (HCFES)], [Não aplicável], [Local / Bluetooth (app Android 10~Hz)], [Controle local de corrente], [Foco no _hardware_ aberto HCFES e validação FES-Cycling.],
      [#citeonline(<duffell2019icycle>) (_iCycle_)], [Sim], [Não imersiva (monitor)], [Não detalhada em nível de enlace/AoI], [Protocolo clínico de laboratório], [Jogo de corrida adaptado; foco em desfecho clínico.],
      [#citeonline(<demongeot2023hybrid>)], [Sim (+ exoesq.)], [Imersiva (PC)], [Integração háptica local], [Limites de atuador/FES], [Foco em realimentação háptica em RV.],
      [#citeonline(<rojo2023pedaleovr>) (_PedaleoVR_)], [Não], [Imersiva _standalone_ (Quest 2)], [Sensor inercial via Bluetooth], [Não aplicável (sem FES)], [Alta portabilidade sem PC; foco em usabilidade.],
      [#citeonline(<sousa2026>) (V-FES-Cycling)], [Sim (HCFES)], [Imersiva (PC) e não imersiva], [Modbus RTU / HC-05 (45~Hz); latência UART local], [`CRC16`; sem _deadman_ local na placa], [Acoplado a `Windows.h`/COM; foco em _exergame_ e gamificação.],
      [*Este trabalho*], [*Sim (HCFES)*], [*Imersiva (PC) + preparo _standalone_*], [*Decomposição a 24~MHz (AoI, saturação, UE5) e alternativa exploratória*], [*_Deadman_ local no `STM32` + análise de segurança de dados*], [*Diagnóstico quantitativo, concorrência na UE5 e desacoplamento (`IFesTransport`).*],
    )
    #fonte([Elaborado pelo autor (2026).])
  ],
) <tab-trabalhos-relacionados>
