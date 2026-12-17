#!/bin/sh
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Instala os programas já compilados (pasta obra/). Uso: sudo sh instalar.sh
set -e
AQUI=$(cd "$(dirname "$0")" && pwd); OBRA="$AQUI/obra"
[ -x "$OBRA/lavyn2-calculadora" ] || { echo "Compile antes: cmake -S lavyn2/programas -B obra -G Ninja && ninja -C obra"; exit 1; }
for e in "$OBRA"/lavyn2-*; do [ -f "$e" ] && [ -x "$e" ] && install -m 755 "$e" /usr/bin/; done
# as pontes em Python (Tempo, Relógio e Calendário) e as partes que elas usam
for n in tempo calendario; do install -D -m 644 "$AQUI/lavyn2/programas/$n/$n-ponte.py" "/usr/lib/lavyn2/$n/$n-ponte.py"; done
install -D -m 644 "$AQUI/lavyn/lavyn_ajustes.py" /usr/lib/lavyn/lavyn_ajustes.py
for f in "$AQUI"/lavyn/calendario/*.py; do install -D -m 644 "$f" "/usr/lib/lavyn/calendario/$(basename "$f")"; done
# acordar o computador para o alarme (opcional, pede a senha na hora)
install -D -m 755 "$AQUI/lavyn2/programas/relogio/sistema/lavyn-acordar-pc" /usr/lib/lavyn/relogio/lavyn-acordar-pc
install -D -m 644 "$AQUI/lavyn2/programas/relogio/sistema/org.lavyn.relogio.acordar.policy" /usr/share/polkit-1/actions/org.lavyn.relogio.acordar.policy
# ícones e atalhos do menu
for s in "$AQUI"/lavyn2/icones/*.svg; do
  install -D -m 644 "$s" "/usr/lib/lavyn2/icones/$(basename "$s")"
  install -D -m 644 "$s" "/usr/share/icons/hicolor/scalable/apps/$(basename "$s")"
done
for d in "$AQUI"/dados/*.desktop; do install -m 644 "$d" /usr/share/applications/; done
gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true
echo "Pronto: os programas estão no menu."
