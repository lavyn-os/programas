// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Calculadora do Lavyn 2.0 em QML + C++ (nova: a ISO não tinha calculadora).
// Ensaio: LAVYN_CALCULADORA_PRINTS=pasta  fotografa (básica, resultado, científica, histórico) e sai
#include "conta.h"
#include "programa.h"
#include <QDir>
#include <QGuiApplication>
#include <QQmlContext>

int main(int argc, char **argv)
{
    // ensaio de fotos: NUNCA no histórico de verdade (10/12/2026: o roteiro apagou o histórico real do criador);
    // a configuração vai para uma pasta só do ensaio, antes de a Conta ler o arquivo
    if (qEnvironmentVariableIsSet("LAVYN_CALCULADORA_PRINTS")) {
        const QByteArray pasta = QDir::tempPath().toUtf8() + "/lavyn-calculadora-ensaio";
        QDir().mkpath(QString::fromUtf8(pasta) + "/lavyn");
        qputenv("XDG_CONFIG_HOME", pasta);
    }
    QGuiApplication app(argc, argv);
    Conta conta;
    Programa p("org.lavyn.Calculadora", "Calculadora");
    p.ponte.reserva = "accessories-calculator-symbolic"; // símbolo reserva caso o SVG próprio não esteja disponível
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;
    p.motor.rootContext()->setContextProperty("Conta", &conta);
    if (!p.carregar("Lavyn.Calculadora", args)) return 2;
    return app.exec();
}
