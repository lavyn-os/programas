// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Tempo do Lavyn 2.0 em QML + C++ (o nosso, no lugar do gnome-weather), com o motor do 1.0 (calendario/tempo.py).
// Ensaio: LAVYN_TEMPO_PRINTS=pasta  fotografa e sai
#include "motorpy.h"
#include "programa.h"
#include <QGuiApplication>
#include <QDir>
#include <QFile>
#include <cstdio>
#include <cstdlib>
#include <QQmlContext>

// ensaio de fotos: o programa usa uma casa própria em /tmp (configurações, dados e cache) e NUNCA grava nem apaga
// os dados de verdade (o roteiro de fotos favorita, cria, apaga e troca a cidade). A pasta some ao fechar.
static QString casaDeEnsaio(const char *variavel, const char *nome)
{
    if (qEnvironmentVariableIsEmpty(variavel)) return {};
    QByteArray molde = QByteArray("/tmp/lavyn-ensaio-") + nome + "-XXXXXX";
    if (!mkdtemp(molde.data())) { std::fprintf(stderr, "ensaio: sem pasta em /tmp\n"); std::exit(3); }
    const QString casa = QString::fromLocal8Bit(molde);
    for (const char *sub : {"config", "data", "cache", "state"}) QDir().mkpath(casa + '/' + sub);
    qputenv("XDG_CONFIG_HOME", (casa + "/config").toLocal8Bit());
    qputenv("XDG_DATA_HOME", (casa + "/data").toLocal8Bit());
    qputenv("XDG_CACHE_HOME", (casa + "/cache").toLocal8Bit());
    qputenv("XDG_STATE_HOME", (casa + "/state").toLocal8Bit());
    return casa;
}

int main(int argc, char **argv)
{
    // lida ANTES de trocar a casa: a cidade de verdade só é copiada (nunca escrita)
    const QString cidadeReal = (qEnvironmentVariableIsEmpty("XDG_CONFIG_HOME") ? QDir::homePath() + "/.config"
                                : qEnvironmentVariable("XDG_CONFIG_HOME")) + "/lavyn-tempo/cidade.json";
    const QString casaEnsaio = casaDeEnsaio("LAVYN_TEMPO_PRINTS", "tempo");
    if (!casaEnsaio.isEmpty() && QFile::exists(cidadeReal)) {
        QDir().mkpath(casaEnsaio + "/config/lavyn-tempo");
        QFile::copy(cidadeReal, casaEnsaio + "/config/lavyn-tempo/cidade.json");
    }
    QGuiApplication app(argc, argv);
    MotorPy motor("/usr/lib/lavyn2/tempo/tempo-ponte.py", "LAVYN2_TEMPO_PONTE");
    Programa p("org.lavyn.Tempo", "Tempo");
    p.ponte.reserva = "weather-few-clouds-symbolic";  // símbolo reserva caso o SVG próprio não esteja disponível
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;
    motor.motor = &p.motor;
    p.motor.rootContext()->setContextProperty("Motor", &motor);
    if (!p.carregar("Lavyn.Tempo", args)) return 2;
    const int r = app.exec();
    if (!casaEnsaio.isEmpty()) QDir(casaEnsaio).removeRecursively();
    return r;
}
