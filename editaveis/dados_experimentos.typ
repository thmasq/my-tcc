// ============================================================================
// editaveis/dados_experimentos.typ
// Fonte única de verdade: constantes, dados brutos medidos, estatísticas e
// valores derivados dos Experimentos I e II (extraídos de report.typ).
// ============================================================================
#import "../fixos/config.typ": fonte-roman-10, leading-single-10, tam-footnotesize

// ============================================================================
// FUNÇÕES AUXILIARES DE FORMATAÇÃO, ESTATÍSTICA E TABELAS ABNT/IBGE
// ============================================================================

// Formata números no padrão PT-BR (vírgula decimal e espaço inseparável opcional)
#let fmt(val, digits: 2, sep: true) = {
  let rounded = calc.round(calc.abs(val), digits: digits)
  let neg = val < 0 and rounded != 0
  let s = str(rounded)
  let parts = s.split(".")
  let int-part = parts.at(0)
  let frac-part = if parts.len() > 1 { parts.at(1) } else { "" }
  while frac-part.len() < digits {
    frac-part += "0"
  }
  let formatted-int = if sep and int-part.len() > 3 {
    let chars = int-part.clusters()
    let n = chars.len()
    let out = ()
    for (i, ch) in chars.enumerate() {
      if i > 0 and calc.rem(n - i, 3) == 0 {
        out.push("\u{00A0}")
      }
      out.push(ch)
    }
    out.join()
  } else {
    int-part
  }
  let res = if digits > 0 { formatted-int + "," + frac-part } else {
    formatted-int
  }
  if neg { "-" + res } else { res }
}

#let fmt-opt(val, digits: 2, sep: false) = {
  if val == none { [--] } else { fmt(val, digits: digits, sep: sep) }
}

#let fmt-signed(val, digits: 2, sep: true) = {
  if val >= 0 { "+" + fmt(val, digits: digits, sep: sep) } else {
    fmt(val, digits: digits, sep: sep)
  }
}

#let mean(arr) = arr.sum() / arr.len()

#let stdev-sample(arr) = {
  let m = mean(arr)
  let sq = arr.map(x => calc.pow(x - m, 2)).sum()
  calc.sqrt(sq / (arr.len() - 1))
}

#let ic95-val(std, n) = 1.96 * std / calc.sqrt(n)
#let ic95(row) = if row.n > 0 and row.std != none {
  ic95-val(row.std, row.n)
} else { none }
#let ic95-arr(arr) = ic95-val(stdev-sample(arr), arr.len())

#let fmt-ic(row, digits: 2, sep: false) = {
  let v = ic95(row)
  if v == none { [--] } else { [$plus.minus$#fmt(v, digits: digits, sep: sep)] }
}

// Traçado de tabelas no padrão IBGE/ABNT (laterais abertas)
#let stroke-ibge(ultima-linha) = (x, y) => (
  top: if y == 0 { 0.96pt } else if y == 1 { 0.60pt } else {
    0.4pt + rgb("#CBD5E1")
  },
  bottom: if y == ultima-linha { 0.96pt } else { none },
  left: none,
  right: none,
)

// Fonte abaixo de figuras e tabelas no padrão do template FCTE/UnB
#let fonte(txt) = {
  v(4pt)
  set text(font: fonte-roman-10, size: tam-footnotesize)
  set par(
    first-line-indent: 0pt,
    leading: leading-single-10,
    spacing: 4pt,
    justify: false,
  )
  align(left)[Fonte: #txt]
}

// ============================================================================
// CONSTANTES DE HARDWARE, PROTOCOLOS E BANCADAS
// ============================================================================

#let c = (
  // Taxas de atualização, amostragem e referência cinemática
  f_hmd_90: 90,
  f_hmd_120: 120,
  f_legado: 45,
  f_hid: 1000,
  f_la_mhz: 24.0,
  rpm_ref: 55,

  // Arquitetura FES da placa HCFES (STM32F765)
  fes_canais_fisicos: 4,
  fes_saidas: 8,
  fes_regs_por_canal: 12,

  // UART5 / Modbus RTU (8N1)
  uart_baud: 115200,
  uart_bits_per_byte: 10,
  mb_req_bytes: 8,
  mb_hdr_crc_bytes: 5, // 3 bytes cabeçalho + 2 bytes CRC16
  mb_regs_min: 2,
  mb_regs_prat: 3,
  mb_regs_all: 13,
  mb_fc16_bytes_17: 17,
  mb_fc16_bytes_15: 15,
  mb_fc16_ack_bytes: 8,
  mb_fc16_payload_bytes: 8,

  // Composição do quadro ESB no ar (crates/nrf-common/src/radio.rs + crates/esb-proto/src/lib.rs)
  esb_canal: 78,
  esb_freq_mhz: 2478,
  esb_rate_mbps: 2,
  esb_preamble_b: 2, // PLEN = 1 (16 bits para 2 Mbps)
  esb_addr_b: 4, // BALEN = 3 (3 B base + 1 B prefixo)
  esb_len_b: 1, // LFLEN = 8 bits
  esb_hdr_b: 12, // RadioHeader (AAD em claro)
  esb_payload_b: 8, // Carga útil cifrada (AES-128-CTR)
  esb_mic_b: 8, // AES-128-CBC-MAC truncado (64 bits)
  esb_crc_b: 2, // CRC-16-CCITT em hardware

  // Parâmetros de ensaio e firmware
  n_ensaios: 1000,
  n_sweep: 200,
  pausa_min_ms: 15.0,
  pausa_max_ms: 35.0,
  timeslot_us: 700,
  interbyte_timeout_ms: 5,
  interbyte_timeout_sweep_ms: 25,
  resp_timeout_ms: 50,
  resp_timeout_rec_ms: 200,
  dongle_tx_ramp_us: 40.0,
  dongle_preamble_addr_us: 24.0,
  dongle_turnaround_est_us: 74.0,
  hsi_mhz: 16,
  hsi_tol_pct: 1,
  uart_margin_pct: 4.5,
)

// ============================================================================
// DADOS BRUTOS MEDIDOS (FONTES ÚNICAS DE VERDADE)
// ============================================================================

#let captura = (
  leg_amostras: 1348558848,
  leg_gt_40ms: 12,
  leg_le_43ms_n: 999,
  leg_le_43ms_val: 43.03,
  leg_trunc_prelim: 240,
  ponte_amostras: 659871744,
  ponte_d4_pulsos: 54976,
  ponte_d5_isrs: 27488,
)

// Experimento I (legacy.npz, em µs)
#let leg = (
  total_rtt: (
    label: [`total_rtt_us` (Todos)],
    n: 1000,
    min: 16400.30,
    med: 31333.10,
    mean: 30354.80,
    std: 4912.77,
    p95: 37957.05,
    p99: 40152.48,
    max: 49766.60,
  ),
  total_rtt_1b: (
    label: [`total_rtt_us` (1 bloco, $< 1$~ms)],
    n: 230,
    min: 16400.30,
    med: 22618.60,
    mean: 23688.53,
    std: 4542.13,
    p95: 31242.74,
    p99: 34358.14,
    max: 40846.00,
  ),
  total_rtt_2b: (
    label: [`total_rtt_us` ($>= 2$ blocos, $>= 1$~ms)],
    n: 770,
    min: 26115.90,
    med: 32051.65,
    mean: 32346.02,
    std: 2819.38,
    p95: 38128.88,
    p99: 40228.22,
    max: 49766.60,
  ),
  bt_total: (
    label: [`bt_total_us` (`total_rtt` $-$ `bike`)],
    n: 1000,
    min: 14537.45,
    med: 29482.26,
    mean: 28496.31,
    std: 4913.34,
    p95: 36087.46,
    p99: 38310.06,
    max: 47887.34,
  ),
  bt_spp_air: (
    label: [`bt_spp_air_us` (Aux. até 1º~B)],
    n: 1000,
    min: 13109.64,
    med: 18288.98,
    mean: 19396.01,
    std: 4030.50,
    p95: 27122.43,
    p99: 30148.04,
    max: 45896.24,
  ),
  rx_frame_span: (
    label: [`rx_frame_span_us` (Todos, `1º` $->$ `11ºB`)],
    n: 1000,
    min: 13.30,
    med: 11579.80,
    mean: 9100.30,
    std: 5358.90,
    p95: 15016.44,
    p99: 16013.76,
    max: 19587.30,
  ),
  rx_frame_span_1b: (
    label: none,
    n: 230,
    min: 13.30,
    med: 21.20,
    mean: 33.39,
    std: 110.58,
    p95: 30.38,
    p99: 718.00,
    max: 995.80,
  ),
  rx_frame_span_2b: (
    label: none,
    n: 770,
    min: 1004.40,
    med: 12006.55,
    mean: 11808.60,
    std: 2317.56,
    p95: 15033.16,
    p99: 16020.69,
    max: 19587.30,
  ),
  uart_req_wire: (
    label: [`uart_req_wire_us` (8~B em `PD2`)],
    n: 1000,
    min: 694.31,
    med: 694.35,
    mean: 694.35,
    std: 0.03,
    p95: 694.39,
    p99: 694.43,
    max: 694.43,
  ),
  stm32_turnaround: (
    label: [`stm32_turnaround_us` (`CH0` $->$ `CH1`)],
    n: 1000,
    min: 205.57,
    med: 222.05,
    mean: 229.91,
    std: 27.10,
    p95: 257.60,
    p99: 373.68,
    max: 403.40,
  ),
  uart_resp_wire: (
    label: [`uart_resp_wire_us` (3 reg / 11~B)],
    n: 1000,
    min: 933.01,
    med: 934.18,
    mean: 934.23,
    std: 0.43,
    p95: 935.01,
    p99: 935.26,
    max: 935.56,
  ),
  bike_total: (
    label: [`bike_total_us` (`CH0 start` $->$ `CH1 stop`)],
    n: 1000,
    min: 1833.97,
    med: 1850.64,
    mean: 1858.49,
    std: 27.10,
    p95: 1886.23,
    p99: 2002.78,
    max: 2031.93,
  ),
  pd2_byte_period: (
    label: [`pd2_byte_period_us` (HC-05, 10~bits)],
    n: 1000,
    min: 86.79,
    med: 86.79,
    mean: 86.79,
    std: 0.00,
    p95: 86.80,
    p99: 86.80,
    max: 86.80,
  ),
  pb13_byte_period: (
    label: [`pb13_byte_period_us` (STM32, 10~bits)],
    n: 1000,
    min: 84.62,
    med: 84.74,
    mean: 84.74,
    std: 0.04,
    p95: 84.82,
    p99: 84.85,
    max: 84.87,
  ),
  aoi_arrival_ub: (
    label: [`aoi_arrival_ub_us` (Lim. sup. chegada)],
    n: 1000,
    min: 15471.42,
    med: 30416.48,
    mean: 29430.54,
    std: 4913.37,
    p95: 37022.27,
    p99: 39244.78,
    max: 48821.56,
  ),
  aoi_arrival_sym: (
    label: [`aoi_arrival_sym_us` (Est. BT simétrico)],
    n: 1000,
    min: 8226.85,
    med: 21486.39,
    mean: 19732.54,
    std: 4729.53,
    p95: 24828.17,
    p99: 27347.53,
    max: 28844.04,
  ),
)

// Histogramas do Experimento I extraídos diretamente de legacy_3reg_fixed.npz (n = 1 000)
#let leg_hist = (
  // rx_frame_span_us (ms), 20 classes de 1 ms em [0, 20); classe 0 = Modo 1 (< 1 ms), classes 1..19 = Modo 2 (>= 1 ms)
  span_bin_w: 1.0,
  span_counts: (230, 11, 7, 7, 3, 0, 3, 5, 0, 9, 46, 245, 311, 20, 22, 62, 14, 2, 1, 2),
  span_ge_5ms: 742,
  // total_rtt_us (ms), 17 classes de 2 ms em [16, 50), separado em Modo 1 (< 1 ms) e Modo 2 (>= 1 ms)
  rtt_x0: 16.0,
  rtt_bin_w: 2.0,
  rtt_m1: (16, 45, 47, 20, 13, 47, 23, 12, 4, 2, 0, 0, 1, 0, 0, 0, 0),
  rtt_m2: (0, 0, 0, 0, 0, 35, 82, 260, 266, 40, 42, 34, 7, 3, 0, 0, 1),
)

// Varredura de frequência no sistema atual (sessão única, n = 200)
#let sweep = (
  (f_alvo: 25, label: [25~Hz], f_med: 25.04, timeouts: 0.00, rtt_ms: 24.54, sat: false),
  (f_alvo: 45, label: [45~Hz (Atual)], f_med: 44.49, timeouts: 0.00, rtt_ms: 22.33, sat: true),
  (f_alvo: 60, label: [60~Hz], f_med: 46.86, timeouts: 0.00, rtt_ms: 21.33, sat: true),
  (f_alvo: 90, label: [90~Hz (RV)], f_med: 45.98, timeouts: 0.00, rtt_ms: 21.74, sat: true),
  (f_alvo: 120, label: [120~Hz (RV)], f_med: 44.74, timeouts: 0.00, rtt_ms: 22.34, sat: true),
  (f_alvo: 200, label: [200~Hz], f_med: 45.87, timeouts: 0.00, rtt_ms: 21.79, sat: true),
)

#let sweep-at(freq) = sweep.find(r => r.f_alvo == freq)

// Experimento II (ponte exploratória nRF52840, em µs)
#let ponte = (
  total_e2e: (
    label: [`total_e2e_us`],
    n: 1000,
    min: 776.55,
    med: 1894.50,
    mean: 1889.78,
    std: 386.87,
    p95: 2521.16,
    p99: 2841.67,
    max: 3122.38,
  ),
  os_rx_sched: (
    label: [`os_rx_sched_us`],
    n: 1000,
    min: 4.30,
    med: 5.99,
    mean: 8.42,
    std: 5.46,
    p95: 19.71,
    p99: 20.74,
    max: 52.40,
  ),
  host_usb_tx_rx_irq: (
    label: [`host_usb_tx_rx_irq_us`],
    n: 1000,
    min: -5.78,
    med: 331.32,
    mean: 331.79,
    std: 158.37,
    p95: 603.33,
    p99: 655.95,
    max: 728.96,
  ),
  bridge_fw: (
    label: [`bridge_fw_us`],
    n: 1000,
    min: 85.50,
    med: 90.21,
    mean: 104.22,
    std: 29.33,
    p95: 175.33,
    p99: 175.88,
    max: 209.21,
  ),
  mpsl_wait_all: (
    label: [`mpsl_wait_all_us`],
    n: 1000,
    min: 24.58,
    med: 553.42,
    mean: 516.69,
    std: 271.08,
    p95: 896.53,
    p99: 938.89,
    max: 955.83,
  ),
  mpsl_wait_unblocked: (
    label: [`mpsl_wait_unblocked_us`],
    n: 1000,
    min: 24.58,
    med: 553.42,
    mean: 516.69,
    std: 271.08,
    p95: 896.53,
    p99: 938.89,
    max: 955.83,
  ),
  mpsl_wait_blocked: (
    label: [`mpsl_wait_blocked_us`],
    n: 0,
    min: none,
    med: none,
    mean: none,
    std: none,
    p95: none,
    p99: none,
    max: none,
  ),
  bridge_crypto: (
    label: [`bridge_crypto_us`],
    n: 1000,
    min: 55.46,
    med: 55.50,
    mean: 55.49,
    std: 0.02,
    p95: 55.50,
    p99: 55.50,
    max: 55.50,
  ),
  radio_ramp: (
    label: [`radio_ramp_us`],
    n: 1000,
    min: 40.58,
    med: 40.62,
    mean: 40.61,
    std: 0.02,
    p95: 40.62,
    p99: 40.62,
    max: 40.62,
  ),
  radio_air_tx: (
    label: [`radio_air_tx_us`],
    n: 1000,
    min: 148.25,
    med: 148.25,
    mean: 148.26,
    std: 0.02,
    p95: 148.29,
    p99: 148.29,
    max: 148.29,
  ),
  air_sync_err: (
    label: [`air_sync_err_us`],
    n: 1000,
    min: 5.00,
    med: 5.08,
    mean: 5.09,
    std: 0.03,
    p95: 5.12,
    p99: 5.12,
    max: 5.17,
  ),
  dongle_isr_entry: (
    label: [`dongle_isr_entry_us`],
    n: 1000,
    min: 12.75,
    med: 12.92,
    mean: 12.89,
    std: 0.07,
    p95: 13.00,
    p99: 13.00,
    max: 13.00,
  ),
  dongle_isr_work: (
    label: [`dongle_isr_work_us`],
    n: 1000,
    min: 78.08,
    med: 78.12,
    mean: 78.11,
    std: 0.02,
    p95: 78.12,
    p99: 78.12,
    max: 78.12,
  ),
  dongle_ack_turnaround: (
    label: [`dongle_ack_turnaround_us`],
    n: 1000,
    min: 150.38,
    med: 150.50,
    mean: 150.48,
    std: 0.07,
    p95: 150.58,
    p99: 150.58,
    max: 150.58,
  ),
  dongle_thread_wakeup: (
    label: [`dongle_thread_wakeup_us`],
    n: 1000,
    min: 16.62,
    med: 16.62,
    mean: 17.76,
    std: 2.45,
    p95: 23.00,
    p99: 23.62,
    max: 23.75,
  ),
  dongle_signal_handoff: (
    label: [`dongle_signal_handoff_us`],
    n: 1000,
    min: 27.25,
    med: 27.29,
    mean: 28.39,
    std: 3.31,
    p95: 32.54,
    p99: 32.96,
    max: 78.04,
  ),
  dongle_usb_hid_sof: (
    label: [`dongle_usb_hid_sof_us`],
    n: 1000,
    min: 23.08,
    med: 535.15,
    mean: 537.71,
    std: 289.85,
    p95: 985.81,
    p99: 1023.51,
    max: 1033.62,
  ),
  hw_total: (
    label: [`hw_total_us`],
    n: 1000,
    min: 581.62,
    med: 1514.92,
    mean: 1549.58,
    std: 351.68,
    p95: 2169.92,
    p99: 2480.46,
    max: 2521.96,
  ),
)

// ============================================================================
// VALORES DERIVADOS
// ============================================================================

#let uart-us(n-bytes) = (n-bytes * c.uart_bits_per_byte / c.uart_baud) * 1e6
#let mb-resp-bytes(n-regs) = c.mb_hdr_crc_bytes + 2 * n-regs

#let sweep-sat = sweep.filter(r => r.sat)
#let sweep-sat-rates = sweep-sat.map(r => r.f_med)
#let sweep-sat-rtts = sweep-sat.map(r => r.rtt_ms)

#let der = {
  let t_hmd_90_ms = 1000.0 / c.f_hmd_90
  let t_hmd_120_ms = 1000.0 / c.f_hmd_120
  let t_legado_ms = 1000.0 / c.f_legado
  let t_legado_ret_ms = t_legado_ms / 2.0
  let t_hid_ms = 1000.0 / c.f_hid
  let t_hid_ret_ms = t_hid_ms / 2.0
  let t_la_ns = 1000.0 / c.f_la_mhz
  let deg_per_s_ref = c.rpm_ref * 6.0
  let deg_step_40hz = deg_per_s_ref / 40.0
  let deg_step_45hz = deg_per_s_ref / c.f_legado

  let fes_cfg_payload_b = c.fes_canais_fisicos * c.fes_regs_por_canal * 2

  let esb_air_total_b = (
    c.esb_preamble_b
      + c.esb_addr_b
      + c.esb_len_b
      + c.esb_hdr_b
      + c.esb_payload_b
      + c.esb_mic_b
      + c.esb_crc_b
  )
  let esb_air_nom_us = (esb_air_total_b * 8.0) / c.esb_rate_mbps
  let esb_air_diff_us = ponte.radio_air_tx.mean - esb_air_nom_us

  let uart_byte_us = uart-us(1)
  let uart_req_us = uart-us(c.mb_req_bytes)
  let mb_resp_2reg_b = mb-resp-bytes(c.mb_regs_min)
  let mb_resp_3reg_b = mb-resp-bytes(c.mb_regs_prat)
  let mb_resp_13reg_b = mb-resp-bytes(c.mb_regs_all)
  let uart_resp_2reg_us = uart-us(mb_resp_2reg_b)
  let uart_resp_3reg_us = uart-us(mb_resp_3reg_b)
  let uart_resp_13reg_us = uart-us(mb_resp_13reg_b)
  let uart_ciclo_2reg_us = uart_req_us + uart_resp_2reg_us
  let uart_ciclo_3reg_us = uart_req_us + uart_resp_3reg_us
  let uart_ciclo_13reg_us = uart_req_us + uart_resp_13reg_us
  let uart_fc16_17b_us = uart-us(c.mb_fc16_bytes_17)
  let uart_fc16_15b_us = uart-us(c.mb_fc16_bytes_15)
  let uart_fc16_ack_us = uart-us(c.mb_fc16_ack_bytes)
  let uart_fc04_max_hz = 1e6 / leg.bike_total.mean
  let uart_fc16_15b_max_hz = 1e6 / uart_fc16_15b_us
  let uart_fc16_17b_max_hz = 1e6 / uart_fc16_17b_us
  let uart_fc16_17b_ack_max_hz = 1e6 / (uart_fc16_17b_us + uart_fc16_ack_us)

  let leg_dur_s = captura.leg_amostras / (c.f_la_mhz * 1e6)
  let ponte_dur_s = captura.ponte_amostras / (c.f_la_mhz * 1e6)
  let ponte_d5_hz = captura.ponte_d5_isrs / ponte_dur_s

  let leg_bike_soma_us = (
    leg.uart_req_wire.mean + leg.stm32_turnaround.mean + leg.uart_resp_wire.mean
  )
  let leg_rtt_soma_us = leg.bike_total.mean + leg.bt_total.mean
  let leg_stm32_pct = (leg.stm32_turnaround.mean / leg.total_rtt.mean) * 100.0
  let leg_stm32_loop_us = leg.stm32_turnaround.mean - uart_byte_us
  let leg_bike_pct = (leg.bike_total.mean / leg.total_rtt.mean) * 100.0
  let leg_bt_pct = (leg.bt_total.mean / leg.total_rtt.mean) * 100.0
  let leg_subest_1b_nom_ms = (
    ((mb_resp_3reg_b - 1) / mb_resp_3reg_b) * (uart_resp_3reg_us / 1000.0)
  )
  let leg_subest_1b_ms = (
    ((mb_resp_3reg_b - 1) / mb_resp_3reg_b) * (leg.uart_resp_wire.mean / 1000.0)
  )

  let leg_1b_pct = (leg.rx_frame_span_1b.n / leg.rx_frame_span.n) * 100.0
  let leg_2b_pct = (leg.rx_frame_span_2b.n / leg.rx_frame_span.n) * 100.0
  let pd2_baud = (c.uart_bits_per_byte / leg.pd2_byte_period.mean) * 1e6
  let pd2_baud_err_pct = ((pd2_baud - c.uart_baud) / c.uart_baud) * 100.0
  let pb13_baud = (c.uart_bits_per_byte / leg.pb13_byte_period.mean) * 1e6
  let pb13_baud_err_pct = ((pb13_baud - c.uart_baud) / c.uart_baud) * 100.0
  let leg_gt_40ms_pct = (captura.leg_gt_40ms / leg.total_rtt.n) * 100.0
  let leg_le_43ms_pct = (captura.leg_le_43ms_n / leg.total_rtt.n) * 100.0

  let sw_25 = sweep-at(25)
  let sw_45 = sweep-at(45)
  let sw_60 = sweep-at(60)
  let sw_90 = sweep-at(90)
  let sw_200 = sweep-at(200)
  let sw_25_folga_ms = (1000.0 / sw_25.f_alvo) - sw_25.rtt_ms
  let sw_sat_mean = mean(sweep-sat-rates)
  let sw_sat_std = stdev-sample(sweep-sat-rates)
  let sw_sat_ic95 = ic95-arr(sweep-sat-rates)
  let sw_sat_rate_min = calc.min(..sweep-sat-rates)
  let sw_sat_rate_max = calc.max(..sweep-sat-rates)
  let sw_sat_rtt_min = calc.min(..sweep-sat-rtts)
  let sw_sat_rtt_max = calc.max(..sweep-sat-rtts)
  let sw_diff_spaced_ms = (leg.total_rtt.mean / 1000.0) - sw_45.rtt_ms
  let sw_excesso_60 = calc.max(0.0, sw_60.f_alvo - sw_60.f_med)
  let sw_excesso_90 = calc.max(0.0, sw_90.f_alvo - sw_90.f_med)
  let sw_excesso_200 = calc.max(0.0, sw_200.f_alvo - sw_200.f_med)

  let ponte_top_soma_us = (
    ponte.host_usb_tx_rx_irq.mean + ponte.hw_total.mean + ponte.os_rx_sched.mean
  )
  let ponte_hw_sub_soma_us = (
    ponte.bridge_fw.mean
      + ponte.mpsl_wait_all.mean
      + ponte.bridge_crypto.mean
      + ponte.radio_ramp.mean
      + ponte.radio_air_tx.mean
      + ponte.air_sync_err.mean
      + ponte.dongle_isr_entry.mean
      + ponte.dongle_isr_work.mean
      + ponte.dongle_thread_wakeup.mean
      + ponte.dongle_signal_handoff.mean
      + ponte.dongle_usb_hid_sof.mean
  )
  let ponte_hw_gap_us = ponte.hw_total.mean - ponte_hw_sub_soma_us
  let ponte_esperas_1khz_us = (
    ponte.mpsl_wait_all.mean + ponte.dongle_usb_hid_sof.mean
  )
  let ponte_esperas_1khz_pct = (
    (ponte_esperas_1khz_us / ponte.total_e2e.mean) * 100.0
  )
  let ponte_determ_us = ponte.hw_total.mean - ponte_esperas_1khz_us
  let ponte_mpsl_pct = (ponte.mpsl_wait_all.mean / ponte.total_e2e.mean) * 100.0
  let ponte_usb_sof_pct = (
    (ponte.dongle_usb_hid_sof.mean / ponte.total_e2e.mean) * 100.0
  )
  let ponte_determ_pct = (ponte_determ_us / ponte.total_e2e.mean) * 100.0
  let ponte_host_res_pct = (
    (ponte.host_usb_tx_rx_irq.mean / ponte.total_e2e.mean) * 100.0
  )
  let ponte_os_rx_pct = (ponte.os_rx_sched.mean / ponte.total_e2e.mean) * 100.0
  let unif_1ms_mean_us = 1000.0 / 2.0
  let unif_1ms_std_us = 1000.0 / calc.sqrt(12.0)
  let dongle_rx_to_ack_us = (
    ponte.dongle_ack_turnaround.mean
      - c.dongle_tx_ramp_us
      - c.dongle_preamble_addr_us
  )
  let dongle_rx_to_ack_excess_us = (
    dongle_rx_to_ack_us - c.dongle_turnaround_est_us
  )

  let leg_bike_ms = leg.bike_total.mean / 1000.0
  let leg_bt_spaced_ms = leg.bt_total.mean / 1000.0
  let leg_bt_1b_med_ms = (leg.total_rtt_1b.med - leg.bike_total.med) / 1000.0
  let leg_bt_2b_med_ms = (leg.total_rtt_2b.med - leg.bike_total.med) / 1000.0
  let leg_bt_cont_est_ms = sw_45.rtt_ms - leg_bike_ms
  let ponte_hw_ms = ponte.hw_total.mean / 1000.0
  let ponte_e2e_ms = ponte.total_e2e.mean / 1000.0
  let reducao_min_x = leg_bt_cont_est_ms / ponte_hw_ms
  let reducao_max_x = leg_bt_spaced_ms / ponte_hw_ms

  let aoi_ub_spaced_ms = leg.aoi_arrival_ub.mean / 1000.0
  let aoi_ub_cont_ms = (
    sw_45.rtt_ms - (leg.uart_req_wire.mean + leg.stm32_turnaround.mean) / 1000.0
  )
  let aoi_sym_spaced_ms = leg.aoi_arrival_sym.mean / 1000.0
  let aoi_sym_cont_ms = (
    (leg.uart_resp_wire.mean / 1000.0) + (leg_bt_cont_est_ms / 2.0)
  )

  let aoi_mem_ub_spaced_ms = aoi_ub_spaced_ms + t_legado_ret_ms
  let aoi_mem_ub_spaced_interp_ms = aoi_mem_ub_spaced_ms + t_legado_ms
  let aoi_mem_ub_spaced_frames = aoi_mem_ub_spaced_ms / t_hmd_90_ms

  let aoi_mem_ub_cont_ms = aoi_ub_cont_ms + t_legado_ret_ms
  let aoi_mem_ub_cont_interp_ms = aoi_mem_ub_cont_ms + t_legado_ms
  let aoi_mem_ub_cont_frames = aoi_mem_ub_cont_ms / t_hmd_90_ms

  let aoi_mem_sym_spaced_ms = aoi_sym_spaced_ms + t_legado_ret_ms
  let aoi_mem_sym_cont_ms = aoi_sym_cont_ms + t_legado_ret_ms

  let ponte_uart_15b_ms = uart_fc16_15b_us / 1000.0
  let ponte_uart_17b_ms = uart_fc16_17b_us / 1000.0
  let ponte_aoi_min_ms = ponte_uart_15b_ms + ponte_hw_ms + t_hid_ret_ms
  let ponte_aoi_17b_ms = ponte_uart_17b_ms + ponte_hw_ms + t_hid_ret_ms
  let ponte_aoi_max_ms = leg_bike_ms + ponte_hw_ms + t_hid_ret_ms

  (
    t_hmd_90_ms: t_hmd_90_ms,
    t_hmd_120_ms: t_hmd_120_ms,
    t_legado_ms: t_legado_ms,
    t_legado_ret_ms: t_legado_ret_ms,
    t_hid_ms: t_hid_ms,
    t_hid_ret_ms: t_hid_ret_ms,
    t_la_ns: t_la_ns,
    deg_per_s_ref: deg_per_s_ref,
    deg_step_40hz: deg_step_40hz,
    deg_step_45hz: deg_step_45hz,
    fes_cfg_payload_b: fes_cfg_payload_b,
    esb_air_total_b: esb_air_total_b,
    esb_air_nom_us: esb_air_nom_us,
    esb_air_diff_us: esb_air_diff_us,
    uart_byte_us: uart_byte_us,
    uart_req_us: uart_req_us,
    mb_resp_2reg_b: mb_resp_2reg_b,
    mb_resp_3reg_b: mb_resp_3reg_b,
    mb_resp_13reg_b: mb_resp_13reg_b,
    uart_resp_2reg_us: uart_resp_2reg_us,
    uart_resp_3reg_us: uart_resp_3reg_us,
    uart_resp_13reg_us: uart_resp_13reg_us,
    uart_ciclo_2reg_us: uart_ciclo_2reg_us,
    uart_ciclo_3reg_us: uart_ciclo_3reg_us,
    uart_ciclo_13reg_us: uart_ciclo_13reg_us,
    uart_fc16_17b_us: uart_fc16_17b_us,
    uart_fc16_15b_us: uart_fc16_15b_us,
    uart_fc16_ack_us: uart_fc16_ack_us,
    uart_fc04_max_hz: uart_fc04_max_hz,
    uart_fc16_15b_max_hz: uart_fc16_15b_max_hz,
    uart_fc16_17b_max_hz: uart_fc16_17b_max_hz,
    uart_fc16_17b_ack_max_hz: uart_fc16_17b_ack_max_hz,
    leg_dur_s: leg_dur_s,
    ponte_dur_s: ponte_dur_s,
    ponte_d5_hz: ponte_d5_hz,
    leg_bike_soma_us: leg_bike_soma_us,
    leg_rtt_soma_us: leg_rtt_soma_us,
    leg_stm32_pct: leg_stm32_pct,
    leg_stm32_loop_us: leg_stm32_loop_us,
    leg_bike_pct: leg_bike_pct,
    leg_bt_pct: leg_bt_pct,
    leg_subest_1b_nom_ms: leg_subest_1b_nom_ms,
    leg_subest_1b_ms: leg_subest_1b_ms,
    leg_1b_pct: leg_1b_pct,
    leg_2b_pct: leg_2b_pct,
    pd2_baud: pd2_baud,
    pd2_baud_err_pct: pd2_baud_err_pct,
    pb13_baud: pb13_baud,
    pb13_baud_err_pct: pb13_baud_err_pct,
    leg_gt_40ms_pct: leg_gt_40ms_pct,
    leg_le_43ms_pct: leg_le_43ms_pct,
    sw_25_folga_ms: sw_25_folga_ms,
    sw_sat_mean: sw_sat_mean,
    sw_sat_std: sw_sat_std,
    sw_sat_ic95: sw_sat_ic95,
    sw_sat_rate_min: sw_sat_rate_min,
    sw_sat_rate_max: sw_sat_rate_max,
    sw_sat_rtt_min: sw_sat_rtt_min,
    sw_sat_rtt_max: sw_sat_rtt_max,
    sw_diff_spaced_ms: sw_diff_spaced_ms,
    sw_excesso_60: sw_excesso_60,
    sw_excesso_90: sw_excesso_90,
    sw_excesso_200: sw_excesso_200,
    ponte_top_soma_us: ponte_top_soma_us,
    ponte_hw_sub_soma_us: ponte_hw_sub_soma_us,
    ponte_hw_gap_us: ponte_hw_gap_us,
    ponte_esperas_1khz_us: ponte_esperas_1khz_us,
    ponte_esperas_1khz_pct: ponte_esperas_1khz_pct,
    ponte_determ_us: ponte_determ_us,
    ponte_mpsl_pct: ponte_mpsl_pct,
    ponte_usb_sof_pct: ponte_usb_sof_pct,
    ponte_determ_pct: ponte_determ_pct,
    ponte_host_res_pct: ponte_host_res_pct,
    ponte_os_rx_pct: ponte_os_rx_pct,
    unif_1ms_mean_us: unif_1ms_mean_us,
    unif_1ms_std_us: unif_1ms_std_us,
    dongle_rx_to_ack_us: dongle_rx_to_ack_us,
    dongle_rx_to_ack_excess_us: dongle_rx_to_ack_excess_us,
    leg_bike_ms: leg_bike_ms,
    leg_bt_spaced_ms: leg_bt_spaced_ms,
    leg_bt_1b_med_ms: leg_bt_1b_med_ms,
    leg_bt_2b_med_ms: leg_bt_2b_med_ms,
    leg_bt_cont_est_ms: leg_bt_cont_est_ms,
    ponte_hw_ms: ponte_hw_ms,
    ponte_e2e_ms: ponte_e2e_ms,
    reducao_min_x: reducao_min_x,
    reducao_max_x: reducao_max_x,
    aoi_ub_spaced_ms: aoi_ub_spaced_ms,
    aoi_ub_cont_ms: aoi_ub_cont_ms,
    aoi_sym_spaced_ms: aoi_sym_spaced_ms,
    aoi_sym_cont_ms: aoi_sym_cont_ms,
    aoi_mem_ub_spaced_ms: aoi_mem_ub_spaced_ms,
    aoi_mem_ub_spaced_interp_ms: aoi_mem_ub_spaced_interp_ms,
    aoi_mem_ub_spaced_frames: aoi_mem_ub_spaced_frames,
    aoi_mem_ub_cont_ms: aoi_mem_ub_cont_ms,
    aoi_mem_ub_cont_interp_ms: aoi_mem_ub_cont_interp_ms,
    aoi_mem_ub_cont_frames: aoi_mem_ub_cont_frames,
    aoi_mem_sym_spaced_ms: aoi_mem_sym_spaced_ms,
    aoi_mem_sym_cont_ms: aoi_mem_sym_cont_ms,
    ponte_uart_15b_ms: ponte_uart_15b_ms,
    ponte_uart_17b_ms: ponte_uart_17b_ms,
    ponte_aoi_min_ms: ponte_aoi_min_ms,
    ponte_aoi_17b_ms: ponte_aoi_17b_ms,
    ponte_aoi_max_ms: ponte_aoi_max_ms,
  )
}
