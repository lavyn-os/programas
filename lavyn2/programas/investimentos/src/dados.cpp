// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
#include "dados.h"
#include <algorithm>
#include <QRegularExpression>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>
#include <cmath>

namespace {
// as séries do SGS do Banco Central (api.bcb.gov.br, aberta, só leitura)
struct Serie { const char *chave; int codigo; const char *nome; const char *unidade; int diasHistorico; double exemplo; };
const Serie SERIES[] = {
    { "selic", 432, "Selic", "% ao ano", 730, 13.75 },          // meta da Selic definida pelo Copom
    { "cdi", 4389, "CDI", "% ao ano", 365, 13.65 },             // CDI anualizado (base 252)
    { "ipca", 13522, "IPCA", "% em 12 meses", 1095, 4.6 },      // inflação oficial acumulada em 12 meses
    { "dolar", 1, "Dólar", "R$ (PTAX venda)", 365, 5.6 },       // dólar comercial, PTAX de venda
    { "euro", 21619, "Euro", "R$ (PTAX venda)", 365, 6.1 },     // euro, PTAX de venda
};
const Serie *serie(const QString &chave)
{
    for (const auto &s : SERIES) if (chave == QLatin1String(s.chave)) return &s;
    return nullptr;
}
}

namespace Contas {
double aliquotaIR(int dias)
{
    if (dias <= 180) return 0.225;
    if (dias <= 360) return 0.20;
    if (dias <= 720) return 0.175;
    return 0.15;
}
double mensal(double taxaAnual) { return std::pow(1.0 + taxaAnual / 100.0, 1.0 / 12.0) - 1.0; }
double poupancaAnual(double selic)
{
    if (selic > 8.5) return (std::pow(1.005, 12) - 1.0) * 100.0;
    return selic * 0.7;
}
QList<double> serie(double inicial, double aporte, double taxaAnual, int meses)
{
    const double i = mensal(taxaAnual);
    QList<double> s{inicial};
    double saldo = inicial;
    for (int m = 1; m <= meses; ++m) { saldo = saldo * (1.0 + i) + aporte; s << saldo; }
    return s;
}
static bool ler(const QString &texto, double *v)
{
    QString t = texto.trimmed();
    t.remove(QLatin1String("R$")).remove(QLatin1Char('%')).remove(QLatin1Char(' '));
    if (t.contains(QLatin1Char(','))) { t.remove(QLatin1Char('.')); t.replace(QLatin1Char(','), QLatin1Char('.')); }
    // só dígitos, um separador e o sinal: "200,00abc", "1e400" e "inf" não passam
    static const QRegularExpression formato(QStringLiteral("^-?\\d{1,16}(\\.\\d{0,8})?$"));
    if (!formato.match(t).hasMatch()) return false;
    bool ok = false;
    *v = t.toDouble(&ok);
    return ok && std::isfinite(*v);
}
double numero(const QString &texto)
{
    double v = 0;
    if (!ler(texto, &v)) return 0.0;
    return std::clamp(v, -MAXIMO_VALOR, MAXIMO_VALOR);
}
QString erro(const QString &texto, double maximo)
{
    if (texto.trimmed().isEmpty()) return QString();
    double v = 0;
    if (!ler(texto, &v)) return QStringLiteral("Use só números, como 1.500,00");
    if (v < 0) return QStringLiteral("Não pode ser negativo");
    if (v > maximo) return maximo >= MAXIMO_VALOR ? QStringLiteral("Valor alto demais (até R$ 1 trilhão)")
                                                  : QStringLiteral("Alto demais (até %1)").arg(maximo);
    return QString();
}
QString dinheiro(double v)
{
    if (!std::isfinite(v)) return QStringLiteral("—");
    static const QLocale br(QLocale::Portuguese, QLocale::Brazil);
    return QStringLiteral("R$ ") + br.toString(v, 'f', 2);
}
}

Dados::Dados(QObject *pai) : QObject(pai), m_rede(new QNetworkAccessManager(this))
{
    m_semRede = qEnvironmentVariableIntValue("LAVYN_INVESTIMENTOS_SEM_REDE") == 1;
    m_rede->setTransferTimeout(15000);
    lerTudo();
}

QString Dados::pasta() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/lavyn/investimentos");
}

void Dados::gravar(const QString &arquivo, const QByteArray &dados) const
{
    QDir().mkpath(pasta());
    QFile::setPermissions(pasta(), QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner);
    QSaveFile f(pasta() + QLatin1Char('/') + arquivo);
    if (!f.open(QIODevice::WriteOnly)) return;
    f.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);   // só a pessoa lê
    f.write(dados);
    f.commit();
}

void Dados::lerTudo()
{
    QFile c(pasta() + QStringLiteral("/carteira.json"));
    if (c.open(QIODevice::ReadOnly)) m_carteira = QJsonDocument::fromJson(c.readAll()).object().value("itens").toArray().toVariantList();
    QFile i(pasta() + QStringLiteral("/indicadores.json"));
    if (i.open(QIODevice::ReadOnly)) {
        const QJsonObject o = QJsonDocument::fromJson(i.readAll()).object();
        m_ind = o.value("ind").toObject().toVariantMap();
        m_hist = o.value("historico").toObject().toVariantMap();
        m_atualizado = o.value("atualizado").toString();
    }
}

void Dados::gravarCarteira() const
{
    QJsonObject o{{"versao", 1}, {"itens", QJsonArray::fromVariantList(m_carteira)}};
    gravar(QStringLiteral("carteira.json"), QJsonDocument(o).toJson());
}

void Dados::gravarIndicadores() const
{
    QJsonObject o{{"ind", QJsonObject::fromVariantMap(m_ind)}, {"historico", QJsonObject::fromVariantMap(m_hist)},
                  {"atualizado", m_atualizado}};
    gravar(QStringLiteral("indicadores.json"), QJsonDocument(o).toJson(QJsonDocument::Compact));
}

void Dados::pedir(const QString &url, std::function<void(const QList<QPair<QDate, double>> &)> pronto)
{
    QNetworkRequest r{QUrl(url)};
    r.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("Lavyn-Investimentos/2.0"));
    r.setRawHeader("Accept", "application/json");
    r.setTransferTimeout(20000);
    QNetworkReply *resp = m_rede->get(r);
    connect(resp, &QNetworkReply::downloadProgress, resp, [resp](qint64 recebido, qint64) {   // resposta grande demais: corta
        if (recebido > 4 * 1024 * 1024) resp->abort(); });
    connect(resp, &QNetworkReply::finished, this, [resp, pronto] {
        resp->deleteLater();
        QList<QPair<QDate, double>> pontos;
        if (resp->error() == QNetworkReply::NoError) {
            const QJsonArray a = QJsonDocument::fromJson(resp->read(4 * 1024 * 1024)).array();
            for (const auto &v : a) {
                const QJsonObject p = v.toObject();
                const QDate d = QDate::fromString(p.value("data").toString(), QStringLiteral("dd/MM/yyyy"));
                bool ok = false;
                const double x = p.value("valor").toString().toDouble(&ok);
                if (d.isValid() && ok) pontos << qMakePair(d, x);
            }
        }
        pronto(pontos);
    });
}

void Dados::atualizar()
{
    if (m_estado == QLatin1String("buscando")) return;
    if (m_semRede) { m_estado = QStringLiteral("sem-internet"); emit indMudou(); return; }
    m_estado = QStringLiteral("buscando");
    m_faltam = int(std::size(SERIES));
    m_falhou = false;
    emit indMudou();
    for (const auto &s : SERIES) {
        const QString chave = QLatin1String(s.chave);
        pedir(QStringLiteral("https://api.bcb.gov.br/dados/serie/bcdata.sgs.%1/dados/ultimos/2?formato=json").arg(s.codigo),
              [this, chave, s](const QList<QPair<QDate, double>> &p) {
            if (p.isEmpty()) m_falhou = true;
            else {
                const auto &ult = p.last();
                QVariantMap m{{"nome", QString::fromUtf8(s.nome)}, {"unidade", QString::fromUtf8(s.unidade)}, {"valor", ult.second},
                              {"data", ult.first.toString(QStringLiteral("dd/MM/yyyy"))}};
                if (p.size() > 1) m.insert("antes", p.first().second);
                m_ind.insert(chave, m);
            }
            if (--m_faltam > 0) return;
            // com falha, os valores guardados da última vez continuam na tela (com a data de cada um)
            if (!m_falhou) {
                m_atualizado = QLocale(QLocale::Portuguese, QLocale::Brazil).toString(QDateTime::currentDateTime(), QStringLiteral("dd/MM 'às' HH:mm"));
                gravarIndicadores();
            }
            m_estado = m_falhou ? QStringLiteral("sem-internet") : QString();
            emit indMudou();
        });
    }
}

void Dados::buscarHistorico(const QString &chave)
{
    const Serie *s = serie(chave);
    if (!s || m_semRede) return;
    const QDate hoje = QDate::currentDate();
    const QString url = QStringLiteral("https://api.bcb.gov.br/dados/serie/bcdata.sgs.%1/dados?formato=json&dataInicial=%2&dataFinal=%3")
        .arg(s->codigo).arg(hoje.addDays(-s->diasHistorico).toString(QStringLiteral("dd/MM/yyyy")), hoje.toString(QStringLiteral("dd/MM/yyyy")));
    pedir(url, [this, chave](const QList<QPair<QDate, double>> &p) {
        if (p.isEmpty()) return;
        // no máximo ~120 pontos (o gráfico não precisa de mais): pega de tantos em tantos, sempre com o último
        const int passo = std::max<int>(1, int(p.size()) / 120);
        QVariantList l;
        for (int k = 0; k < p.size(); k += passo) l << QVariantMap{{"d", p[k].first.toString(QStringLiteral("dd/MM/yy"))}, {"v", p[k].second}};
        if ((p.size() - 1) % passo) l << QVariantMap{{"d", p.last().first.toString(QStringLiteral("dd/MM/yy"))}, {"v", p.last().second}};
        m_hist.insert(chave, l);
        gravarIndicadores();
        emit historicoMudou();
    });
}

double Dados::taxa(const QString &chave) const
{
    const QVariant v = m_ind.value(chave).toMap().value("valor");
    if (v.isValid()) return v.toDouble();
    const Serie *s = serie(chave);
    return s ? s->exemplo : 0.0;
}

QString Dados::porcento(double v) const
{
    return QLocale(QLocale::Portuguese, QLocale::Brazil).toString(v, 'f', 2) + QStringLiteral(" %");
}

QVariantMap Dados::juros(double inicial, double aporte, double taxaAnual, int meses) const
{
    meses = std::clamp(meses, 1, 600);
    taxaAnual = std::clamp(taxaAnual, 0.0, 1000.0);
    const QList<double> s = Contas::serie(std::max(0.0, inicial), std::max(0.0, aporte), taxaAnual, meses);
    const double investido = std::max(0.0, inicial) + std::max(0.0, aporte) * meses;
    QVariantList pontos;
    const int passo = std::max(1, meses / 60);
    for (int m = 0; m <= meses; m += passo) pontos << QVariantMap{{"d", QStringLiteral("mês %1").arg(m)}, {"v", s[m]}};
    if (meses % passo) pontos << QVariantMap{{"d", QStringLiteral("mês %1").arg(meses)}, {"v", s.last()}};
    return {{"final", s.last()}, {"investido", investido}, {"juros", s.last() - investido}, {"serie", pontos}};
}

QVariantList Dados::comparar(double valor, int meses, double pctCdi) const
{
    meses = std::clamp(meses, 1, 600);
    valor = std::clamp(valor, 0.0, Contas::MAXIMO_VALOR);
    pctCdi = std::clamp(pctCdi, 0.0, 1000.0);
    const int dias = meses * 30;
    const double ir = Contas::aliquotaIR(dias);
    auto bruto = [&](double taxaAnual) { return valor * std::pow(1.0 + Contas::mensal(taxaAnual), meses); };
    const double selic = taxa("selic"), cdi = taxa("cdi");
    QVariantList r;
    const double poup = bruto(Contas::poupancaAnual(selic));
    r << QVariantMap{{"nome", "Poupança"}, {"final", poup}, {"ganho", poup - valor},
                     {"detalhe", QStringLiteral("Isenta de IR. Rende %1 ao ano.").arg(porcento(Contas::poupancaAnual(selic)))}};
    const double cdbB = bruto(cdi * pctCdi / 100.0);
    const double cdb = valor + (cdbB - valor) * (1.0 - ir);
    r << QVariantMap{{"nome", QStringLiteral("CDB a %1 % do CDI").arg(QLocale(QLocale::Portuguese, QLocale::Brazil).toString(pctCdi, 'f', 0))},
                     {"final", cdb}, {"ganho", cdb - valor},
                     {"detalhe", QStringLiteral("IR de %1 sobre o ganho. Garantido pelo FGC até o limite.").arg(porcento(ir * 100))}};
    // Tesouro Selic: a Selic menos a taxa de custódia da B3 (0,20 % ao ano), com IR
    const double tsB = bruto(selic - 0.20);
    const double ts = valor + (tsB - valor) * (1.0 - ir);
    r << QVariantMap{{"nome", "Tesouro Selic"}, {"final", ts}, {"ganho", ts - valor},
                     {"detalhe", QStringLiteral("IR de %1 e taxa da B3 de 0,20 % ao ano.").arg(porcento(ir * 100))}};
    return r;
}

QVariantMap Dados::reserva(double gasto, int meses, double guardado) const
{
    const double meta = std::max(0.0, gasto) * std::clamp(meses, 1, 24);
    const double falta = std::max(0.0, meta - std::max(0.0, guardado));
    return {{"meta", meta}, {"falta", falta}, {"progresso", meta > 0 ? std::min(1.0, std::max(0.0, guardado) / meta) : 0.0}};
}

double Dados::totalCarteira() const
{
    double t = 0;
    for (const auto &i : m_carteira) t += i.toMap().value("valor").toDouble();
    return t;
}

bool Dados::adicionar(const QString &nome, const QString &tipo, double valor, const QString &nota)
{
    const QString n = nome.trimmed().left(80);
    if (n.isEmpty() || valor < 0 || !std::isfinite(valor) || valor > Contas::MAXIMO_VALOR) return false;
    m_carteira << QVariantMap{{"id", QUuid::createUuid().toString(QUuid::WithoutBraces).left(8)}, {"nome", n},
                              {"tipo", tipo.left(40)}, {"valor", valor}, {"nota", nota.trimmed().left(200)},
                              {"data", QDate::currentDate().toString(Qt::ISODate)}};
    gravarCarteira();
    emit carteiraMudou();
    return true;
}

bool Dados::mudarValor(const QString &id, double valor)
{
    if (valor < 0 || !std::isfinite(valor) || valor > Contas::MAXIMO_VALOR) return false;
    for (auto &i : m_carteira) {
        QVariantMap m = i.toMap();
        if (m.value("id").toString() != id) continue;
        m.insert("valor", valor);
        m.insert("data", QDate::currentDate().toString(Qt::ISODate));
        i = m;
        gravarCarteira();
        emit carteiraMudou();
        return true;
    }
    return false;
}

void Dados::apagar(const QString &id)
{
    for (int k = 0; k < m_carteira.size(); ++k)
        if (m_carteira[k].toMap().value("id").toString() == id) { m_carteira.removeAt(k); gravarCarteira(); emit carteiraMudou(); return; }
}

bool Dados::registrarProvento(const QString &id, double valor)
{
    if (valor <= 0 || !std::isfinite(valor) || valor > Contas::MAXIMO_VALOR) return false;
    for (auto &i : m_carteira) {
        QVariantMap m = i.toMap();
        if (m.value("id").toString() != id) continue;
        QVariantList l = m.value("proventos").toList();
        l << QVariantMap{{"data", QDate::currentDate().toString(Qt::ISODate)}, {"valor", valor}};
        while (l.size() > 500) l.removeFirst();
        m.insert("proventos", l);
        m.insert("proventosTotal", m.value("proventosTotal").toDouble() + valor);
        i = m;
        gravarCarteira();
        emit carteiraMudou();
        return true;
    }
    return false;
}
