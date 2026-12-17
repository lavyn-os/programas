// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include <QCoreApplication>
#include "iryn.h"
#include <QHash>
#include <QRegularExpression>

static QRegularExpression re(const QString &p, bool semCaixa = false)
{
    QRegularExpression::PatternOptions o = QRegularExpression::UseUnicodePropertiesOption;
    if (semCaixa) o |= QRegularExpression::CaseInsensitiveOption;
    return QRegularExpression(p, o);
}

QString semAcento(const QString &t)
{
    QString r;
    for (const QChar c : t.normalized(QString::NormalizationForm_D))
        if (c.category() != QChar::Mark_NonSpacing) r += c;
    return r;
}

static QString hora(const QString &t)
{
    // "6h30", "às 7:15", "18 horas" e também "às 6 da manhã", "às 3 da tarde", "às 9 da noite"
    static const QRegularExpression e = re(R"(\b(?:as|a|para as)?\s*(\d{1,2})\s*(?:h|:|horas?)\s*(\d{2})?\b)");
    static const QRegularExpression ePeriodo = re(R"(\b(?:as|a|para as)\s+(\d{1,2})(?:\s*(?:e\s+(\d{1,2})|:(\d{2})))?\s+(?:horas?\s+)?da\s+(manha|tarde|noite|madrugada)\b)");
    static const QRegularExpression eSo = re(R"(\b(?:as|para as)\s+(\d{1,2})\b)");
    int hh = -1, mm = 0;
    if (const auto p = ePeriodo.match(t); p.hasMatch()) {
        hh = p.captured(1).toInt();
        mm = (p.captured(2).isEmpty() ? p.captured(3) : p.captured(2)).toInt();
        const QString per = p.captured(4);
        if ((per == "tarde" || per == "noite") && hh < 12) hh += 12;
        if (per == "manha" && hh == 12) hh = 0;
    } else if (const auto m = e.match(t); m.hasMatch()) {
        hh = m.captured(1).toInt(); mm = m.captured(2).toInt();
    } else if (const auto s = eSo.match(t); s.hasMatch()) {
        hh = s.captured(1).toInt();
    }
    if (hh < 0 || hh > 23 || mm > 59) return {};
    return QStringLiteral("%1:%2").arg(hh, 2, 10, QChar('0')).arg(mm, 2, 10, QChar('0'));
}

static int duracao(const QString &t)
{
    static const QHash<QString, int> unidades{{"s", 1}, {"seg", 1}, {"segundo", 1}, {"segundos", 1}, {"min", 60},
        {"minuto", 60}, {"minutos", 60}, {"h", 3600}, {"hora", 3600}, {"horas", 3600}};
    static const QRegularExpression e = re(R"((\d+(?:[.,]\d+)?)\s*(segundos?|seg|s\b|minutos?|min|horas?|h\b))");
    double total = 0;
    for (auto it = e.globalMatch(t); it.hasNext();) {
        const auto m = it.next();
        total += m.captured(1).replace(',', '.').toDouble() * unidades.value(m.captured(2), 60);
    }
    if (t.contains("meia hora")) total += 1800;
    return int(total);
}

static QVariantList dias(const QString &t)
{
    if (t.contains("dias uteis") || t.contains("dia util")) return {0, 1, 2, 3, 4};
    if (t.contains("todo dia") || t.contains("todos os dias")) return {0, 1, 2, 3, 4, 5, 6};
    if (t.contains("fim de semana")) return {5, 6};
    return {};
}

static QVariant ouNada(int n) { return n ? QVariant(n) : QVariant(); }
static QVariant ouNada(const QString &s) { return s.isEmpty() ? QVariant() : QVariant(s); }

QVariantMap irynEntender(const QString &texto, const QList<QPair<QString, QString>> &apps)
{
    const QString t = semAcento(texto.toLower()).trimmed();
    static const QRegularExpression eEm = re(R"(\bem\s+(.+)$)");
    const auto em = eEm.match(t);
    const int dur = em.hasMatch() ? duracao(em.captured(1)) : 0;
    const QString h = dur ? QString() : hora(t);
    const QVariantList ds = dias(t);
    const QString quando = dur >= 3600 ? QCoreApplication::translate("Lavyn", "em %1h%2").arg(dur / 3600).arg((dur % 3600) / 60, 2, 10, QChar('0'))
        : dur >= 60 ? QCoreApplication::translate("Lavyn", "em %1 min").arg(dur / 60)
        : dur ? QCoreApplication::translate("Lavyn", "em %1 s").arg(dur)
        : !h.isEmpty() ? QCoreApplication::translate("Lavyn", "às ") + h : QString();
    const bool temQuando = dur || !h.isEmpty();
    // timer
    static const QRegularExpression eTimer = re(R"(\b(timer|temporizador|contagem|cronometra)\b)"), eNum = re(R"(^\d)");
    if (eTimer.match(t).hasMatch() || (eNum.match(t).hasMatch() && duracao(t))) {
        if (const int d = duracao(t))
            return {{"tipo", "timer"}, {"segundos", d},
                    {"frase", d >= 60 ? QCoreApplication::translate("Lavyn", "Timer de %1 min").arg(d / 60) : QCoreApplication::translate("Lavyn", "Timer de %1 s").arg(d)}};
    }
    // ações do computador
    const QList<QPair<QString, QString>> energia{{"deslig", "desligar"}, {"reinici", "reiniciar"}, {"suspend", "suspender"}, {"hibern", "suspender"}};
    for (const auto &[chave, tipo] : energia)
        if (t.contains(chave) && temQuando) {
            const QString verbo = tipo == "desligar" ? "Desligar" : tipo == "reiniciar" ? "Reiniciar" : "Suspender";
            return {{"tipo", "acao"}, {"acao", tipo}, {"alvo", ""}, {"segundos", ouNada(dur)}, {"hora", ouNada(h)},
                    {"dias", ds}, {"frase", verbo + " o computador " + quando}};
        }
    static const QRegularExpression eAbre = re(R"(\b(?:abre|abrir|abra|inicia|liga)\s+(?:o|a)?\s*([\w ]+?)\s+(?:em|as|a)\b)");
    if (const auto m = eAbre.match(t); m.hasMatch() && temQuando) {
        const QString nome = m.captured(1).trimmed();
        for (const auto &[n, id] : apps) {
            const QString n2 = semAcento(n.toLower());
            if (n2 == nome || n2.contains(nome)) {
                QString frase = nome;
                frase[0] = frase[0].toUpper();
                return {{"tipo", "acao"}, {"acao", "abrir"}, {"alvo", id}, {"segundos", ouNada(dur)}, {"hora", ouNada(h)},
                        {"dias", ds}, {"frase", "Abrir " + frase + ' ' + quando}};
            }
        }
    }
    static const QRegularExpression eAvisa = re(R"(\b(?:me\s+)?(?:avisa|avise|lembra|lembre)(?:\s+de|\s+que)?\s+(.+?)\s+(?:em|as|a)\s+(?:\d|meia))");
    static const QRegularExpression eOrig = re(R"((?:avisa|avise|lembra|lembre)(?:\s+de|\s+que)?\s+(.+?)\s+(?:em|às|as|a)\s+(?:\d|meia))", true);
    if (const auto m = eAvisa.match(t); m.hasMatch() && temQuando) {
        const auto o = eOrig.match(texto.trimmed());
        QString msg = (o.hasMatch() ? o.captured(1) : m.captured(1)).trimmed();
        if (!msg.isEmpty()) msg[0] = msg[0].toUpper();
        return {{"tipo", "acao"}, {"acao", "avisar"}, {"alvo", msg}, {"segundos", ouNada(dur)}, {"hora", ouNada(h)},
                {"dias", ds}, {"frase", QCoreApplication::translate("Lavyn", "Avisar “%1” %2").arg(msg, quando)}};
    }
    // alarme
    static const QRegularExpression eAlarme = re(R"(\b(acorda|desperta|alarme|despertador)\b)");
    if (eAlarme.match(t).hasMatch() && !h.isEmpty()) {
        QString frase = "Alarme às " + h;
        if (!ds.isEmpty())
            frase += QStringLiteral(" · ") + (ds.size() == 5 ? "dias úteis" : ds.size() == 7 ? "todos os dias" : "fim de semana");
        return {{"tipo", "alarme"}, {"hora", h}, {"dias", ds}, {"nome", t.contains("acorda") ? "Acordar" : "Alarme"}, {"frase", frase}};
    }
    return {};
}
