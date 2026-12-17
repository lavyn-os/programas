// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// as contas da Calculadora, conferidas: "conta → esperado"; sai com 1 se alguma der diferente
#include "conta.h"
#include <QGuiApplication>
#include <cstdio>

int main(int argc, char **argv)
{
    qputenv("XDG_CONFIG_HOME", "/nao/existe");
    QGuiApplication app(argc, argv);
    Conta c;
    const QList<QPair<QString, QString>> casos{
        {"2+2", "4"}, {"1.250,5 × 3 + 10%", "4.126,65"}, {"200 + 10%", "220"}, {"50 × 10%", "5"}, {"7 ÷ 2", "3,5"},
        {"(3 + 4)²", "49"}, {"2^3^2", "512"}, {"−3 + 5", "2"}, {"2(3+1)", "8"}, {"2π", "6,28318530718"},
        {"sen(30)", "0,5"}, {"cos(90)", "0"}, {"√(16) × 2²", "16"}, {"5!", "120"}, {"log(1000)", "3"}, {"ln(e)", "1"},
        {"0,1 + 0,2", "0,3"}, {"10 ÷ 3", "3,33333333333"}, {"1 ÷ 0", "Não dá para dividir por zero"},
        {"(2 + 3", "5"}, {"1000000 × 1000000", "1.000.000.000.000"}, {"1e", "2,71828182846"}};
    int ruins = 0;
    for (const auto &[conta, esperado] : casos) {
        const QVariantMap r = c.calcular(conta);
        const QString obtido = r["ok"].toBool() ? r["valor"].toString() : r["erro"].toString();
        const bool ok = obtido == esperado;
        ruins += !ok;
        std::printf("%s %s → %s%s\n", ok ? "SIM" : "NAO", qPrintable(conta), qPrintable(obtido), ok ? "" : qPrintable("  (esperado " + esperado + ")"));
    }
    return ruins ? 1 : 0;
}
