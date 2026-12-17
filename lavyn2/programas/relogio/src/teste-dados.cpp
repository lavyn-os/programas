// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Ensaio dos dados: o Relógio novo grava em $XDG_CONFIG_HOME/lavyn/relogio.json (o mesmo do 1.0) e o vigia do 1.0
// tem de ler e disparar (ensaio/teste-relogio.sh confere com o vigia.py de verdade).
#include "dados.h"
#include <QCoreApplication>
#include <cstdio>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    Dados d;
    // um alarme para o minuto seguinte, um timer quase no fim, uma ação de aviso em contagem, foco e sono
    const QString daquiA1 = QTime::currentTime().addSecs(60).toString("HH:mm");
    if (d.novoAlarme(daquiA1, "Teste", {}).isEmpty()) return 1;
    if (!d.novoAlarme("25:00", "", {}).isEmpty()) return 2;                  // hora que não vale
    d.novoTimer("Ovo", 1);
    if (d.novaAcao({{"tipo", "avisar"}, {"alvo", "Beber água"}, {"modo", "contagem"}, {"minutos", 1}}).isEmpty()) return 3;
    if (!d.novaAcao({{"tipo", "desligar"}, {"modo", "horario"}, {"hora", "99:99"}}).isEmpty()) return 4;
    d.focoAjuste("foco_min", 30);
    if (!d.sono(true, "23:30", "6h45")) return 5;
    d.cronometro("alternar");
    d.cronometro("volta");
    d.fazer(d.entender("timer de 10 minutos"));
    d.addCidade(4);
    d.addCidade(4);                                                          // repetida: não entra de novo
    std::printf("%s\n", qPrintable(daquiA1));
    return 0;
}
