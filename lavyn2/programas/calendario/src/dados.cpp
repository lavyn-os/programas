// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "dados.h"
#include "regras.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>

namespace {
// os mesmos caminhos do 1.0 (GLib.get_user_config_dir / get_user_data_dir: seguem XDG_CONFIG_HOME e XDG_DATA_HOME)
QString arqCfg()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/lavyn/calendario.json";
}
QString arqNotas()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/lavyn/calendario/anotacoes.json";
}
QVariantMap lerObjeto(const QString &arq)
{
    QFile f(arq);
    if (!f.open(QIODevice::ReadOnly)) return {};
    return QJsonDocument::fromJson(f.readAll()).object().toVariantMap();
}
// um valor JSON sozinho, sem os colchetes da lista em que ele vai
QByteArray valorJson(const QVariant &v)
{
    QByteArray b = QJsonDocument(QJsonArray{QJsonValue::fromVariant(v)}).toJson(QJsonDocument::Compact);
    return b.mid(1, b.size() - 2);
}
}

bool gravarJsonComoPython(const QString &arquivo, const QVariantMap &dados, bool atomico)
{
    QByteArray b = "{";
    bool primeiro = true;
    for (auto it = dados.cbegin(); it != dados.cend(); ++it) {
        b += primeiro ? "\n " : ",\n ";
        primeiro = false;
        b += valorJson(it.key()) + ": " + valorJson(it.value());
    }
    b += dados.isEmpty() ? "}" : "\n}";
    QDir().mkpath(QFileInfo(arquivo).absolutePath());
    if (atomico) {
        QSaveFile f(arquivo);
        if (!f.open(QIODevice::WriteOnly)) return false;
        f.write(b);
        return f.commit();
    }
    QFile f(arquivo);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) return false;
    return f.write(b) == b.size();
}

Dados::Dados(QObject *pai) : QObject(pai)
{
    m_cfg = lerObjeto(arqCfg());
    const QString uf = m_cfg.value("uf").toString();
    if (Feriados::siglas().contains(uf)) m_uf = uf;
    lerNotas();
}

void Dados::gravarCfg()
{
    gravarJsonComoPython(arqCfg(), m_cfg, false);
}

void Dados::setUf(const QString &uf)
{
    if (!Feriados::siglas().contains(uf) || uf == m_uf) return;
    m_uf = uf;
    m_cfg["uf"] = uf;
    gravarCfg();
    Q_EMIT ufMudou();
}

void Dados::escolherUfPelaCidade(const QString &nome)
{
    if (!m_uf.isEmpty()) return;
    m_cfg = lerObjeto(arqCfg());                     // outra janela pode ter gravado antes
    if (Feriados::siglas().contains(m_cfg.value("uf").toString())) {
        m_uf = m_cfg.value("uf").toString();
        Q_EMIT ufMudou();
        return;
    }
    setUf(Feriados::ufPadrao(nome));
}

QVariantList Dados::estados() const
{
    QStringList ufs = Feriados::siglas();
    std::sort(ufs.begin(), ufs.end(), [](const QString &a, const QString &b) {
        return Feriados::nomeDoEstado(a) < Feriados::nomeDoEstado(b);    // a mesma ordem do sorted() do 1.0
    });
    QVariantList r;
    for (const QString &u : ufs) r << QVariantMap{{"uf", u}, {"nome", Feriados::nomeDoEstado(u)}};
    return r;
}

QString Dados::nomeDoEstado(const QString &uf) const
{
    return Feriados::nomeDoEstado(uf);
}

QVariantMap Dados::feriadosEntre(const QString &ini, const QString &fim) const
{
    const QDate a = QDate::fromString(ini, Qt::ISODate), b = QDate::fromString(fim, Qt::ISODate);
    QVariantMap r;
    if (!a.isValid() || !b.isValid()) return r;
    for (int ano = a.year(); ano <= b.year(); ++ano) {
        const auto tudo = Feriados::doAno(ano, uf());
        for (auto it = tudo.cbegin(); it != tudo.cend(); ++it) {
            if (it.key() < a || it.key() > b) continue;
            QVariantList l;
            for (const auto &f : it.value()) l << QVariantMap{{"nome", f.nome}, {"tipo", f.tipo}};
            r[it.key().toString(Qt::ISODate)] = l;
        }
    }
    return r;
}

QVariantList Dados::feriadosDoAno(int ano) const
{
    QVariantList r;
    const auto tudo = Feriados::doAno(ano, uf());
    for (auto it = tudo.cbegin(); it != tudo.cend(); ++it)
        for (const auto &f : it.value())
            r << QVariantMap{{"data", it.key().toString(Qt::ISODate)}, {"nome", f.nome}, {"tipo", f.tipo}};
    return r;
}

void Dados::lerNotas()
{
    const QVariantMap n = lerObjeto(arqNotas());
    if (n == m_notas) return;
    m_notas = n;
    Q_EMIT notasMudaram();
}

void Dados::gravarNota(const QString &dia, const QString &texto)
{
    // como o 1.0: relê o arquivo, troca só o dia e grava por troca atômica; vazio apaga o dia
    QVariantMap n = lerObjeto(arqNotas());
    if (texto.trimmed().isEmpty()) n.remove(dia);
    else n[dia] = texto;
    gravarJsonComoPython(arqNotas(), n, true);
    if (n != m_notas) {
        m_notas = n;
        Q_EMIT notasMudaram();
    }
}

QVariantMap Dados::entender(const QString &texto) const
{
    const IrynCal::Pedido p = IrynCal::entender(texto);
    if (!p.entendeu) return {};
    return {{"titulo", p.titulo}, {"inicio", p.inicio.toString("yyyy-MM-ddTHH:mm:ss")}, {"diaTodo", p.diaTodo}, {"frase", p.frase}};
}
