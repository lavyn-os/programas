// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Calendário do Lavyn 2.0 em QML + C++ (o do 1.0, calendario/calendario.py, passado para a tecnologia da barra).
// Os eventos, as contas, os contatos, o tempo e os alertas vêm do motor do 1.0 pela ponte calendario-ponte.py; os
// feriados, a Iryn, o estado escolhido e as anotações do dia ficam em C++ (dados.cpp, regras.cpp), nos mesmos arquivos.
// Uso:  lavyn2-calendario [--pagina calendario|agenda|contatos|anotacoes|feriados|tempo|ajustes]
// Ensaio: LAVYN_CALENDARIO_PRINTS=pasta  fotografa as páginas e sai
#include "dados.h"
#include "motorpy.h"
#include "programa.h"
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlContext>

// Modo foto (LAVYN_*_PRINTS): o programa roda numa CASA DE ENSAIO em /tmp, nunca nos dados reais de quem roda.
// HOME e as pastas XDG apontam para lá; os ajustes leves (arquivos soltos de ~/.config e as pastas lavyn*) e, se
// pedido, algumas imagens são COPIADAS para a aparência ficar igual. Nada é gravado fora dessa pasta.
static void casaDeEnsaio(const char *var, const QString &nome, int imagens)
{
    if (qEnvironmentVariableIsEmpty(var)) return;
    const QString real = QDir::homePath();
    const QString casa = QDir::tempPath() + "/lavyn-ensaio-" + nome;
    QDir(casa).removeRecursively();
    for (const char *p : {".config", ".local/share", ".local/state", ".cache", "Imagens", "Documentos", "Vídeos", "Músicas"})
        QDir().mkpath(casa + "/" + p);
    const QDir cfg(real + "/.config");
    for (const QFileInfo &f : cfg.entryInfoList(QDir::Files | QDir::NoDotAndDotDot))
        if (f.fileName() != "user-dirs.dirs") QFile::copy(f.filePath(), casa + "/.config/" + f.fileName());
    for (const QFileInfo &d : cfg.entryInfoList({"lavyn*"}, QDir::Dirs | QDir::NoDotAndDotDot)) {
        QDirIterator it(d.filePath(), QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString f = it.next();
            const QString alvo = casa + "/.config/" + cfg.relativeFilePath(f);
            QDir().mkpath(QFileInfo(alvo).path());
            QFile::copy(f, alvo);
        }
    }
    QFile ud(casa + "/.config/user-dirs.dirs");
    if (ud.open(QIODevice::WriteOnly))
        ud.write("XDG_PICTURES_DIR=\"$HOME/Imagens\"\nXDG_DOCUMENTS_DIR=\"$HOME/Documentos\"\n"
                 "XDG_VIDEOS_DIR=\"$HOME/Vídeos\"\nXDG_MUSIC_DIR=\"$HOME/Músicas\"\n");
    if (imagens > 0) {
        QDirIterator it(real + "/Imagens", {"*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG"}, QDir::Files,
                        QDirIterator::Subdirectories);
        for (int n = 0; it.hasNext() && n < imagens; ++n) {
            const QString f = it.next();
            const QString alvo = casa + "/Imagens/" + QDir(real + "/Imagens").relativeFilePath(f);
            QDir().mkpath(QFileInfo(alvo).path());
            QFile::copy(f, alvo);
        }
    }
    qputenv("HOME", QFile::encodeName(casa));
    qputenv("XDG_CONFIG_HOME", QFile::encodeName(casa + "/.config"));
    qputenv("XDG_DATA_HOME", QFile::encodeName(casa + "/.local/share"));
    qputenv("XDG_STATE_HOME", QFile::encodeName(casa + "/.local/state"));
    qputenv("XDG_CACHE_HOME", QFile::encodeName(casa + "/.cache"));
}

int main(int argc, char **argv)
{
    casaDeEnsaio("LAVYN_CALENDARIO_PRINTS", "calendario", 0);
    // a agenda é do sistema (Evolution, pelo D-Bus): trocar o HOME não basta, então os comandos que gravam ficam de fora
    if (!qEnvironmentVariableIsEmpty("LAVYN_CALENDARIO_PRINTS")) qputenv("LAVYN2_ENSAIO_SEM_GRAVAR", "criar,apagar,editar");
    QGuiApplication app(argc, argv);
    Dados dados;                                      // antes do motor: o QML some primeiro ao fechar
    MotorPy motor("/usr/lib/lavyn2/calendario/calendario-ponte.py", "LAVYN2_CALENDARIO_PONTE");
    Programa p("org.lavyn.Calendario", "Calendário");
    p.ponte.reserva = "x-office-calendar-symbolic";  // ícone simbólico padrão de reserva
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;                     // já estava aberto: ele abre a página pedida
    motor.motor = &p.motor;
    p.motor.rootContext()->setContextProperty("Dados", &dados);
    p.motor.rootContext()->setContextProperty("Motor", &motor);
    if (!p.carregar("Lavyn.Calendario", args)) return 2;
    return app.exec();
}
