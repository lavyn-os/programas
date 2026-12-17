#!/bin/bash
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Faz os pacotes .deb dos programas a partir da pasta obra/ já compilada. Uso: ./empacotar.sh VERSÃO [SAÍDA]
set -e
AQUI=$(cd "$(dirname "$0")" && pwd); OBRA="$AQUI/obra"; VER="${1:?versão}"; SAIDA="${2:-$OBRA/pacotes}"
ARQ=$(dpkg --print-architecture); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$SAIDA"
declare -A ICONE=([calculadora]=Calculadora [investimentos]=Investimentos [viagens]=Viagens [relogio]=Relogio [tempo]=Tempo [calendario]=Calendario)
declare -A RESUMO=([calculadora]="contas simples, científica e conversões" [investimentos]="simulações de juros e investimentos"
  [viagens]="roteiros, gastos e lugares" [relogio]="alarmes, cronômetro e timer" [tempo]="previsão do tempo da sua cidade"
  [calendario]="agenda, feriados por estado e lembretes")
declare -A EXTRA=([tempo]="lavyn2-programas-comum (= $VER), python3" [calendario]="lavyn2-programas-comum (= $VER), python3"
  [relogio]="lavyn2-tempo (= $VER)")
QML="qml6-module-qtquick, qml6-module-qtquick-shapes, qml6-module-qtquick-effects, qml6-module-qtquick-window, qml6-module-qtqml-workerscript"

controle() {   # pasta, nome, arquitetura, dependências, resumo
  mkdir -p "$1/DEBIAN"
  cat > "$1/DEBIAN/control" <<C
Package: $2
Version: $VER
Architecture: $3
Maintainer: Lavyn OS <362526140+lavyn-web@users.noreply.github.com>
Depends: $4
Section: utils
Priority: optional
Homepage: https://github.com/lavyn-os/programas
Description: $5
 Programa do Lavyn OS, feito em QML + C++, sem anúncios e sem coleta de dados.
C
  find "$1" -path "$1/DEBIAN" -prune -o -type f -print0 | xargs -0 chmod go-w
  dpkg-deb --root-owner-group -Zxz --build "$1" "$SAIDA/${2}_${VER}_$3.deb" > /dev/null
}

# as partes em Python que o Tempo, o Relógio e o Calendário usam (fora do Lavyn OS)
D="$T/comum"; mkdir -p "$D/usr/lib/lavyn2/py"; cp -r "$AQUI/lavyn/." "$D/usr/lib/lavyn2/py/"
find "$D" -name __pycache__ -prune -exec rm -rf {} +
controle "$D" lavyn2-programas-comum all "python3" "partes comuns dos programas do Lavyn OS"

for n in calculadora investimentos viagens relogio tempo calendario; do
  D="$T/$n"; I=${ICONE[$n]}
  install -D -m 755 "$OBRA/lavyn2-$n" "$D/usr/bin/lavyn2-$n"; strip --strip-unneeded "$D/usr/bin/lavyn2-$n"
  install -D -m 644 "$AQUI/lavyn2/icones/org.lavyn.$I.svg" "$D/usr/lib/lavyn2/icones/org.lavyn.$I.svg"
  install -D -m 644 "$AQUI/lavyn2/icones/org.lavyn.$I.svg" "$D/usr/share/icons/hicolor/scalable/apps/org.lavyn.$I.svg"
  install -D -m 644 "$AQUI/dados/org.lavyn.$I.desktop" "$D/usr/share/applications/org.lavyn.$I.desktop"
  [ -f "$AQUI/lavyn2/programas/$n/$n-ponte.py" ] && install -D -m 644 "$AQUI/lavyn2/programas/$n/$n-ponte.py" "$D/usr/lib/lavyn2/$n/$n-ponte.py"
  if [ "$n" = relogio ]; then
    install -D -m 755 "$AQUI/lavyn2/programas/relogio/sistema/lavyn-acordar-pc" "$D/usr/lib/lavyn/relogio/lavyn-acordar-pc"
    install -D -m 644 "$AQUI/lavyn2/programas/relogio/sistema/org.lavyn.relogio.acordar.policy" "$D/usr/share/polkit-1/actions/org.lavyn.relogio.acordar.policy"
  fi
  mkdir -p "$T/shl/debian"; echo "Source: x" > "$T/shl/debian/control"
  libs=$(cd "$T/shl" && dpkg-shlibdeps -O "$D/usr/bin/lavyn2-$n" 2>/dev/null | sed 's/^shlibs:Depends=//')
  controle "$D" "lavyn2-$n" "$ARQ" "$libs, $QML${EXTRA[$n]:+, ${EXTRA[$n]}}" "${RESUMO[$n]}"
done
ls "$SAIDA"
