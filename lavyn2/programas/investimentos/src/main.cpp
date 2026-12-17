// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Investimentos do Lavyn 2.0 (programa novo): indicadores do Banco Central, simuladores e a carteira anotada.
// SÓ INFORMA: não recomenda e não opera nada (regra da CVM).
// Ensaio: LAVYN_INVESTIMENTOS_PRINTS=pasta  fotografa as telas e sai
//         LAVYN_INVESTIMENTOS_SEM_REDE=1    finge que está sem internet
#include "dados.h"
#include "programa.h"
#include <QGuiApplication>
#include <QQmlContext>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    Dados dados;                                      // antes do motor: o QML some primeiro ao fechar
    Programa p("org.lavyn.Investimentos", "Investimentos");
    p.ponte.reserva = "lavyn-carteira-receita-symbolic"; // símbolo reserva no tema Lavyn2, se faltar o ícone do 2.0
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;
    p.motor.rootContext()->setContextProperty("Dados", &dados);
    if (!p.carregar("Lavyn.Investimentos", args)) return 2;
    return app.exec();
}
