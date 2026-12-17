// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Tamanho da interface (08/12/2026): a tela fica em 100% (sem tremor ao arrastar a borda, que vinha da escala
// fracionada com wp_viewport) e o Lavyn aumenta a interface sozinho, por processo, com QT_SCALE_FACTOR. Com a
// saída em escala 1 o Qt desenha direto nos pixels da tela (buffer scale 1, sem viewport): continua nítido.
// Valor: ~/.config/lavyn/tamanho = "auto" ou um número de 0.9 a 1.5. Automático = pelo DPI físico do monitor (EDID).
// Usado pela barra e por todos os programas; precisa rodar antes do QGuiApplication.
#pragma once
#include <QByteArray>
#include <QDir>
#include <QFile>
#include <QtGlobal>
#include <cmath>

namespace LavynTamanho {

// O mesmo tamanho real em qualquer monitor: fator = DPI / 98 (o monitor do criador, 2560 px em 55 cm = 118 dpi,
// dá 1,20, o tamanho que ele aprovou em escala 120%). Notebook fica mais perto dos olhos: × 0,85. Passos de 0,05.
inline double fator(int px, int cm, int cmAlt, bool embutida)
{
    const double dpi = px / (cm / 2.54);
    const double pol = std::sqrt(double(cm) * cm + double(cmAlt) * cmAlt) / 2.54;
    double f = dpi / 98.0 * ((embutida || pol < 18) ? 0.85 : 1.0);
    return qBound(0.9, std::round(f * 20) / 20, 1.5);
}

// DPI do primeiro monitor ligado: largura em cm do EDID (byte 21) e resolução do primeiro modo
inline double automatico()
{
    // a tela já em escala fracionada (instalação antiga): não somar por cima
    QFile kw(QDir::homePath() + QStringLiteral("/.config/kwinoutputconfig.json"));
    if (kw.open(QIODevice::ReadOnly)) {
        const QByteArray j = kw.readAll();
        for (int i = j.indexOf("\"scale\""); i >= 0; i = j.indexOf("\"scale\"", i + 1)) {
            const int dp = j.indexOf(':', i);
            const double s = j.mid(dp + 1, 12).trimmed().split(',').value(0).split('\n').value(0).toDouble();
            if (s > 1.001) return 1.0;
        }
    }
    const QDir drm(QStringLiteral("/sys/class/drm"));
    for (const QString &saida : drm.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString base = drm.filePath(saida) + QLatin1Char('/');
        QFile st(base + QStringLiteral("status"));
        if (!st.open(QIODevice::ReadOnly) || !st.readAll().startsWith("connected")) continue;
        QFile ed(base + QStringLiteral("edid")), mo(base + QStringLiteral("modes"));
        if (!ed.open(QIODevice::ReadOnly) || !mo.open(QIODevice::ReadOnly)) continue;
        const QByteArray e = ed.readAll();
        const QByteArray modo = mo.readLine().trimmed();      // ex.: 1920x1080
        if (e.size() < 23 || modo.isEmpty()) continue;
        const int cm = quint8(e[21]), cmAlt = quint8(e[22]);
        const int px = modo.split('x').value(0).toInt();
        if (cm <= 0 || px <= 0) continue;                      // projetor/TV sem tamanho: fica 1
        return fator(px, cm, cmAlt, saida.contains(QLatin1String("eDP")) || saida.contains(QLatin1String("LVDS")));
    }
    return 1.0;
}

inline double valor()
{
    QFile f(QDir::homePath() + QStringLiteral("/.config/lavyn/tamanho"));
    if (qEnvironmentVariableIsSet("XDG_CONFIG_HOME"))
        f.setFileName(qEnvironmentVariable("XDG_CONFIG_HOME") + QStringLiteral("/lavyn/tamanho"));
    if (f.open(QIODevice::ReadOnly)) {
        bool ok = false;
        const double v = f.readAll().trimmed().toDouble(&ok);
        if (ok) return qBound(0.9, v, 1.5);
    }
    return automatico();
}

inline void aplicar()
{
    if (qEnvironmentVariableIsSet("QT_SCALE_FACTOR")) return;  // quem chamou já escolheu
    const double v = std::round(valor() * 100) / 100;
    if (std::abs(v - 1.0) > 0.001) qputenv("QT_SCALE_FACTOR", QByteArray::number(v));
}

}
