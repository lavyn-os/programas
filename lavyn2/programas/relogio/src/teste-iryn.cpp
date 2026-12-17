// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Os mesmos pedidos do teste de iryn_rel.py, no mesmo formato: "pedido → frase | tipo" (para comparar linha a linha)
#include "iryn.h"
#include <cstdio>

int main(int argc, char **argv)
{
    const QList<QPair<QString, QString>> apps{{"Melyn", "org.lavyn.Melyn.desktop"}, {"Firefox ESR", "firefox-esr.desktop"}};
    QStringList pedidos{"me acorda às 6h", "alarme 7h30 dias úteis", "timer de 10 minutos", "desliga o PC em 1 hora",
                        "suspende o computador às 23h", "abre o Melyn às 7h", "me avisa de tomar remédio às 20h",
                        "reinicia em 30 minutos", "abre o firefox em 5 minutos", "me lembra de ligar pra mãe em meia hora"};
    for (int i = 1; i < argc; ++i) pedidos << QString::fromUtf8(argv[i]);
    for (const QString &p : pedidos) {
        const QVariantMap r = irynEntender(p, apps);
        std::printf("%s → %s | %s\n", qPrintable(p), r.isEmpty() ? "None" : qPrintable(r["frase"].toString()),
                    r.isEmpty() ? "None" : qPrintable(r["tipo"].toString()));
    }
}
