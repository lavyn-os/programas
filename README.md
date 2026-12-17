<p align="center"><img src="https://raw.githubusercontent.com/lavyn-os/.github/main/imagens/logomarca.png" width="96" alt="Lavyn OS"></p>

# Programas do Lavyn OS

Os primeiros programas do [Lavyn OS](https://github.com/lavyn-os), um sistema operacional brasileiro sobre Debian.
Feitos em **QML + C++** (Qt 6), em português, **sem anúncios e sem coleta de dados**: nada do que você faz sai do seu
computador.

| Programa | O que faz | Situação |
|---|---|---|
| Calculadora | contas simples, científica e conversões | pronto, falta testar em outros computadores |
| Investimentos | simulações de juros e investimentos | pronto, falta testar em outros computadores |
| Viagens | roteiros, gastos e lugares | pronto, falta testar em outros computadores |
| Relógio | alarmes, cronômetro e timer | pronto, falta testar em outros computadores |
| Tempo | previsão do tempo da sua cidade | pronto, falta testar em outros computadores |
| Calendário | agenda, feriados por estado e lembretes | pronto, falta testar em outros computadores |

Os outros programas do Lavyn chegam aqui aos poucos, conforme ficarem independentes do sistema.

## Como compilar (Debian 13 ou mais novo)

```bash
sudo apt install cmake ninja-build g++ qt6-base-dev qt6-declarative-dev qt6-svg-dev libkf6windowsystem-dev \
  qml6-module-qtquick-shapes qml6-module-qtquick-effects librsvg2-2 libcairo2 python3
cmake -S lavyn2/programas -B obra -G Ninja
ninja -C obra
sudo sh instalar.sh
```

Para testar sem instalar: `LAVYN2_PROGRAMAS=$PWD/lavyn2/programas LAVYN_APPS=$PWD/lavyn ./obra/lavyn2-calculadora`

## Instalar pelo repositório (recebe as atualizações)

No Lavyn OS as atualizações chegam pela Vitryn. Em outro Debian 13, veja o [repositório de pacotes](https://github.com/lavyn-os/apt).
O que mudou em cada versão fica em [mudancas.json](mudancas.json).

## Encontrou um defeito?

Abra um [aviso (issue)](../../issues) com o nome do programa no título, o seu sistema e o que aconteceu. Um print ajuda muito.

## Apoie

O Lavyn é feito por uma pessoa só. Se ele foi útil para você, [apoie com Pix ou cartão](https://github.com/lavyn-os/.github/blob/main/APOIE.md).

## Licença

GPL-3.0 ou posterior ([LICENSE](LICENSE)).
