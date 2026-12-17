// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As regras do Calendário em C++, no mesmo formato da conferência em Python (teste-regras.sh compara linha a linha):
//   teste-regras-calendario iryn AAAA-MM-DD < pedidos   → "pedido → frase | inicio | dia_todo"
//   teste-regras-calendario feriados ANO_INICIAL ANO_FINAL → "UF AAAA-MM-DD nome (tipo)" para cada estado e sem estado
//   teste-regras-calendario uf < cidades                 → "cidade → UF"
#include "regras.h"
#include <QTextStream>
#include <cstdio>

int main(int argc, char **argv)
{
    if (argc < 2) return 2;
    const QString modo = QString::fromUtf8(argv[1]);
    QTextStream entrada(stdin), saida(stdout);
    if (modo == "iryn") {
        const QDate hoje = QDate::fromString(QString::fromUtf8(argv[2]), Qt::ISODate);
        QString linha;
        while (entrada.readLineInto(&linha)) {
            if (linha.isEmpty()) continue;
            const IrynCal::Pedido r = IrynCal::entender(linha, hoje);
            if (!r.entendeu) saida << linha << " → None\n";
            else saida << linha << " → " << r.frase << " | " << r.inicio.toString("yyyy-MM-ddTHH:mm:ss") << " | "
                       << (r.diaTodo ? "True" : "False") << "\n";
        }
    } else if (modo == "feriados") {
        QStringList ufs = Feriados::siglas();
        ufs << "-";
        for (int ano = atoi(argv[2]); ano <= atoi(argv[3]); ++ano)
            for (const QString &uf : ufs) {
                const auto tudo = Feriados::doAno(ano, uf);
                for (auto it = tudo.cbegin(); it != tudo.cend(); ++it)
                    for (const auto &f : it.value())
                        saida << uf << " " << it.key().toString(Qt::ISODate) << " " << f.nome << " (" << f.tipo << ")\n";
            }
    } else if (modo == "uf") {
        QString linha;
        while (entrada.readLineInto(&linha)) saida << linha << " → " << Feriados::ufPadrao(linha) << "\n";
    }
    return 0;
}
