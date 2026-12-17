// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "traducao.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>

QString Traducao::lingua(const QString &escolhida)
{
    QString l = escolhida.isEmpty() ? qEnvironmentVariable("LAVYN2_LINGUA") : escolhida;
    // a escolha da conta vale antes do sistema (criador, 08/12/2026): quem escolheu português nunca vê o inglês,
    // mesmo se o LANG do computador ficou em outro idioma
    if (l.isEmpty()) {
        QFile f(QDir::homePath() + QStringLiteral("/.config/lavyn2/lingua"));
        if (f.open(QIODevice::ReadOnly)) l = QString::fromUtf8(f.readAll()).trimmed();
    }
    if (l.isEmpty()) {
        for (const char *v : {"LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"}) {
            l = qEnvironmentVariable(v).section(':', 0, 0);
            if (!l.isEmpty() && l != "C" && l != "POSIX" && !l.startsWith("C.")) break;
            l.clear();
        }
    }
    l = l.section('.', 0, 0).section('@', 0, 0);
    if (l.startsWith("en")) return QStringLiteral("en");
    if (l.startsWith("es")) return QStringLiteral("es");
    if (l.startsWith("it")) return QStringLiteral("it");
    if (l.startsWith("zh")) return QStringLiteral("zh_CN");
    return {};
}

QString Traducao::localidade()
{
    const QString l = lingua();
    if (l == "en") return QStringLiteral("en_US");
    if (l == "es") return QStringLiteral("es_ES");
    if (l == "it") return QStringLiteral("it_IT");
    if (l == "zh_CN") return QStringLiteral("zh_CN");
    return QStringLiteral("pt_BR");
}

bool Traducao::carregar(const QString &escolhida)
{
    m_frases.clear();
    const QString l = lingua(escolhida);
    if (l.isEmpty()) return false;
    QFile f(qEnvironmentVariable("LAVYN2_TRADUCOES", QStringLiteral("/usr/share/lavyn2/traducoes")) + '/' + l + ".json");
    if (!f.open(QIODevice::ReadOnly) || f.size() > 8 * 1024 * 1024) return false;
    const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
    for (auto i = o.begin(); i != o.end(); ++i)
        if (i.value().isString() && !i.value().toString().isEmpty()) m_frases.insert(i.key(), i.value().toString());
    return !m_frases.isEmpty();
}

QString Traducao::translate(const char *, const char *fonte, const char *, int) const
{
    return fonte ? m_frases.value(QString::fromUtf8(fonte)) : QString();
}

void ligarTraducao(const QString &escolhida)
{
    static Traducao t;
    QCoreApplication::removeTranslator(&t);
    if (t.carregar(escolhida)) QCoreApplication::installTranslator(&t);
}
