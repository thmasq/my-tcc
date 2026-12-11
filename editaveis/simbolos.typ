#import "../fixos/template.typ": *

#simbolos((
  ([$Delta(t)$], [Idade da informação (_Age of Information_) no instante $t$]),
  ([$Delta t_"STM32"$], [Atraso interno de amostragem e filtragem no microcontrolador STM32F765]),
  ([$Delta t_"HID, Win"$], [Atraso de entrega da pilha USB HID no sistema operacional Windows]),
  ([$Delta t_"UE5 + HMD"$], [Atraso do _pipeline_ de renderização da _Unreal Engine_ 5 até a exibição no HMD]),
  ([$"RTT"_"SPP"$], [Tempo total de ida e volta no enlace Bluetooth Clássico SPP]),
  ([$T_a$], [Período de amostragem do analisador lógico]),
  ([$T_"deadman"$], [Limite temporal de inatividade do supervisor _deadman_ local no STM32F765]),
  ([$T_"interp"$], [Janela adicional de atraso introduzida por interpolação entre amostras]),
  ([$T_s$], [Período de consulta ou de atualização da telemetria]),
  ([$t_"ida"$], [Tempo de propagação e transporte no trajeto do computador até a placa do triciclo]),
  ([$t_"volta"$], [Tempo de propagação e transporte no trajeto de retorno da placa ao computador]),
  ([$t_"UART, req"$], [Tempo nominal de transmissão da requisição Modbus na linha UART5]),
  ([$t_"UART, resp"$], [Tempo nominal de transmissão da resposta Modbus na linha UART5]),
  ([$t_"turnaround"$], [Intervalo de resposta interna no STM32F765 entre recepção e transmissão UART]),
  ([$u(t)$], [Instante de geração da última atualização recebida até o instante $t$]),
  ([$n$], [Tamanho da amostra experimental]),
  ([$s$], [Desvio padrão amostral]),
))
