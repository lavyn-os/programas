// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Relógio do Lavyn 2.0 em QML + C++ (o do 1.0, relogio/relogio.py, passado para a tecnologia da barra).
// Uso:  lavyn2-relogio [--pagina agora|alarmes|mundo|timer|cronometro|acoes|foco|sono]   lavyn2-relogio --tocar ID
// Ensaio: LAVYN_RELOGIO_PRINTS=pasta  fotografa as páginas e sai
#include "dados.h"
#include "tipos-relogio.h"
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
    casaDeEnsaio("LAVYN_RELOGIO_PRINTS", "relogio", 0);
    QGuiApplication app(argc, argv);
    Dados dados;                                      // antes do motor: o QML some primeiro ao fechar
    // a previsão do tempo no "Agora", como no 1.0: o mesmo motor do Tempo e do Calendário (calendario/tempo.py)
    MotorPy previsao("/usr/lib/lavyn2/tempo/tempo-ponte.py", "LAVYN2_TEMPO_PONTE");
    Programa p("org.lavyn.Relogio", "Relógio");
    p.ponte.reserva = "lavyn-relogio-symbolic";
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;                     // o Relógio já estava aberto: ele mostra o que foi pedido
    previsao.motor = &p.motor;
    g_dadosRelogio = &dados;                          // singletons com tipo (tipos-relogio.h), não contexto
    g_previsaoRelogio = &previsao;
    if (!p.carregar("Lavyn.Relogio", args)) return 2;
    return app.exec();
}
