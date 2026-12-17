// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "viagens.h"
#include <QCoreApplication>
#include <QDate>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QLocale>
#include <QSaveFile>
#include <QStandardPaths>
#include <QRegularExpression>
#include <QTime>
#include <QUrl>
#include <QUrlQuery>
#include <QUuid>
#include <QTimer>
#include <cmath>
#include <algorithm>

namespace {
const QLocale BR(QLocale::Portuguese, QLocale::Brazil);
QString novoId() { return QUuid::createUuid().toString(QUuid::Id128).left(12); }
// os códigos de tempo da OMM que o open-meteo devolve, em palavras e no ícone do tema
QPair<QString, QString> tempo(int c)
{
    if (c == 0) return {"Céu limpo", "weather-clear-symbolic"};
    if (c <= 2) return {"Poucas nuvens", "weather-few-clouds-symbolic"};
    if (c == 3) return {"Nublado", "weather-overcast-symbolic"};
    if (c == 45 || c == 48) return {"Neblina", "weather-fog-symbolic"};
    if (c >= 51 && c <= 57) return {"Garoa", "weather-showers-scattered-symbolic"};
    if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) return {"Chuva", "weather-showers-symbolic"};
    if ((c >= 71 && c <= 77) || c == 85 || c == 86) return {"Neve", "weather-snow-symbolic"};
    if (c >= 95) return {"Tempestade", "weather-storm-symbolic"};
    return {"Variável", "weather-few-clouds-symbolic"};
}
const QStringList MALAS_INICIO = {"Documento com foto", "Carregador do celular", "Remédios de uso diário", "Roupas para os dias",
                                  "Escova e pasta de dente", "Roupa de dormir"};
}

Viagens::Viagens(QObject *pai, const QString &arquivo) : QObject(pai), m_arquivo(arquivo)
{
    if (m_arquivo.isEmpty())
        m_arquivo = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/lavyn/viagens/viagens.json";
    ler();
}

QStringList Viagens::categorias() const { return {"Transporte", "Hospedagem", "Alimentação", "Passeios", "Compras", "Outros"}; }
QStringList Viagens::tiposDoc() const { return {"Voo", "Hospedagem", "Ônibus ou trem", "Carro", "Ingresso", "Seguro", "Documento"}; }

void Viagens::ler()
{
    QFile f(m_arquivo);
    m_v = QJsonArray();
    if (f.open(QIODevice::ReadOnly)) {
        const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
        m_v = o.value("viagens").toArray();
    }
}

bool Viagens::gravar()
{
    QDir().mkpath(QFileInfo(m_arquivo).absolutePath());
    QSaveFile f(m_arquivo);
    if (!f.open(QIODevice::WriteOnly)) return false;
    f.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    f.write(QJsonDocument(QJsonObject{{"versao", 1}, {"viagens", m_v}}).toJson(QJsonDocument::Indented));
    const bool ok = f.commit();
    Q_EMIT mudou();
    return ok;
}

int Viagens::achar(const QString &id) const
{
    for (int i = 0; i < m_v.size(); ++i)
        if (m_v[i].toObject().value("id").toString() == id) return i;
    return -1;
}

void Viagens::mudar(const QString &id, const std::function<void(QJsonObject &)> &f)
{
    const int i = achar(id);
    if (i < 0) return;
    QJsonObject o = m_v[i].toObject();
    f(o);
    m_v[i] = o;
    gravar();
}

QVariantList Viagens::lista() const
{
    QVariantList l;
    for (const auto &v : m_v) l << v.toObject().toVariantMap();
    // as que ainda vão acontecer primeiro (da mais próxima), depois as que já passaram (da mais recente)
    const QDate hoje = QDate::currentDate();
    std::stable_sort(l.begin(), l.end(), [&](const QVariant &a, const QVariant &b) {
        const QDate fa = QDate::fromString(a.toMap()["fim"].toString(), Qt::ISODate), fb = QDate::fromString(b.toMap()["fim"].toString(), Qt::ISODate);
        const QDate ia = QDate::fromString(a.toMap()["inicio"].toString(), Qt::ISODate), ib = QDate::fromString(b.toMap()["inicio"].toString(), Qt::ISODate);
        const bool pa = fa < hoje, pb = fb < hoje;
        if (pa != pb) return !pa;
        return pa ? ia > ib : ia < ib;
    });
    return l;
}

QVariantMap Viagens::viagem(const QString &id) const
{
    const int i = achar(id);
    return i < 0 ? QVariantMap() : m_v[i].toObject().toVariantMap();
}

QString Viagens::dataOk(const QString &dma) const
{
    const QString t = dma.trimmed();
    QDate d = QDate::fromString(t, "d/M/yyyy");
    if (!d.isValid()) d = QDate::fromString(t, Qt::ISODate);
    if (!d.isValid()) {    // sem o ano: o próximo dia com essa data
        d = QDate::fromString(t + "/" + QString::number(QDate::currentDate().year()), "d/M/yyyy");
        if (d.isValid() && d < QDate::currentDate()) d = d.addYears(1);
    }
    return d.isValid() ? d.toString(Qt::ISODate) : QString();
}

QString Viagens::dataCurta(const QString &iso) const
{
    const QDate d = QDate::fromString(iso, Qt::ISODate);
    return d.isValid() ? BR.toString(d, "d 'de' MMM") : QString();
}

QString Viagens::periodo(const QString &id) const
{
    const QVariantMap v = viagem(id);
    const QDate a = QDate::fromString(v["inicio"].toString(), Qt::ISODate), b = QDate::fromString(v["fim"].toString(), Qt::ISODate);
    if (!a.isValid() || !b.isValid()) return QString();
    const qint64 n = a.daysTo(b) + 1;
    QString t;
    if (a.year() != b.year()) t = BR.toString(a, "d 'de' MMM 'de' yyyy") + " a " + BR.toString(b, "d 'de' MMM 'de' yyyy");
    else if (a.month() != b.month()) t = BR.toString(a, "d 'de' MMM") + " a " + BR.toString(b, "d 'de' MMM 'de' yyyy");
    else t = QString::number(a.day()) + " a " + BR.toString(b, "d 'de' MMM 'de' yyyy");
    return t + " · " + (n == 1 ? QStringLiteral("1 dia") : QString::number(n) + " dias");
}

QVariantMap Viagens::contagem(const QString &id) const
{
    const QVariantMap v = viagem(id);
    const QDate a = QDate::fromString(v["inicio"].toString(), Qt::ISODate), b = QDate::fromString(v["fim"].toString(), Qt::ISODate);
    const QDate hoje = QDate::currentDate();
    if (!a.isValid()) return {};
    if (hoje < a) {
        const qint64 n = hoje.daysTo(a);
        return {{"numero", QString::number(n)}, {"texto", n == 1 ? "dia para a viagem (é amanhã)" : "dias para a viagem"}, {"fase", "antes"}};
    }
    if (hoje <= b)
        return {{"numero", QString::number(a.daysTo(hoje) + 1)}, {"texto", "º dia da viagem, de " + QString::number(a.daysTo(b) + 1)}, {"fase", "durante"}};
    const qint64 n = b.daysTo(hoje);
    return {{"numero", QString::number(n)}, {"texto", n == 1 ? "dia desde a volta" : "dias desde a volta"}, {"fase", "depois"}};
}

QString Viagens::resumo(const QString &id) const
{
    const QVariantMap v = viagem(id);
    if (v.isEmpty()) return QString();
    QStringList l{QCoreApplication::translate("Lavyn", "Viagem para %1").arg(v["destino"].toString()), periodo(id)};
    const QVariantList roteiro = v["roteiro"].toList();
    for (const QVariant &d : dias(id)) {
        const QVariantMap dm = d.toMap();
        QList<QVariantMap> itens;
        for (const QVariant &r : roteiro)
            if (r.toMap()["dia"].toInt() == dm["n"].toInt()) itens << r.toMap();
        if (itens.isEmpty()) continue;
        std::stable_sort(itens.begin(), itens.end(), [](const QVariantMap &a, const QVariantMap &b) {
            return a["hora"].toString() < b["hora"].toString(); });
        l << QString() << dm["nome"].toString();
        for (const QVariantMap &r : itens) {
            const QString h = r["hora"].toString();
            l << (h.isEmpty() ? QStringLiteral("• ") : QStringLiteral("• %1 ").arg(h)) + r["texto"].toString();
        }
    }
    return l.join('\n');
}

QVariantList Viagens::dias(const QString &id) const
{
    const QVariantMap v = viagem(id);
    const QDate a = QDate::fromString(v["inicio"].toString(), Qt::ISODate), b = QDate::fromString(v["fim"].toString(), Qt::ISODate);
    QVariantList l;
    if (!a.isValid() || !b.isValid()) return l;
    int n = 1;
    for (QDate d = a; d <= b && n <= 120; d = d.addDays(1), ++n) {
        QString s = BR.toString(d, "dddd, d 'de' MMMM");
        s[0] = s[0].toUpper();
        l << QVariantMap{{"n", n}, {"iso", d.toString(Qt::ISODate)}, {"nome", s}};
    }
    return l;
}

QVariantList Viagens::totais(const QString &id) const
{
    QMap<QString, double> t;
    for (const auto &g : viagem(id)["gastos"].toList()) t[g.toMap()["categoria"].toString()] += g.toMap()["valor"].toDouble();
    QVariantList l;
    for (auto it = t.cbegin(); it != t.cend(); ++it) l << QVariantMap{{"categoria", it.key()}, {"total", it.value()}, {"texto", dinheiro(it.value())}};
    std::stable_sort(l.begin(), l.end(), [](const QVariant &a, const QVariant &b) { return a.toMap()["total"].toDouble() > b.toMap()["total"].toDouble(); });
    return l;
}

double Viagens::gasto(const QString &id) const
{
    double s = 0;
    for (const auto &g : viagem(id)["gastos"].toList()) s += g.toMap()["valor"].toDouble();
    return s;
}

QString Viagens::dinheiro(double v) const { return BR.toCurrencyString(v, "R$ "); }

double Viagens::valor(const QString &t) const
{
    QString s = t.trimmed();
    s.remove("R$").remove(' ');
    if (s.isEmpty()) return -1;
    if (s.contains(',')) s = s.remove('.').replace(',', '.');      // "1.234,56"
    else if (s.count('.') > 1 || (s.contains('.') && s.section('.', -1).size() == 3)) s.remove('.');   // "1.234"
    bool ok = false;
    const double v = s.toDouble(&ok);
    return ok && v >= 0 && v < 1e9 ? qRound64(v * 100) / 100.0 : -1;
}

QVariantMap Viagens::clima(const QString &id) const
{
    const QVariantMap v = viagem(id);
    const QVariantMap c = v["clima"].toMap();
    const QVariantList ds = c["dias"].toList();
    if (ds.isEmpty()) return {};
    const QString a = v["inicio"].toString(), b = v["fim"].toString();
    QVariantList naViagem, proximos;
    for (const auto &x : ds) {
        const QVariantMap d = x.toMap();
        const QString iso = d["data"].toString();
        if (iso < QDate::currentDate().toString(Qt::ISODate)) continue;
        const auto t = tempo(d["codigo"].toInt());
        QString nome = BR.toString(QDate::fromString(iso, Qt::ISODate), "ddd, d");
        nome[0] = nome[0].toUpper();
        const QVariantMap m{{"nome", nome}, {"max", qRound(d["max"].toDouble())}, {"min", qRound(d["min"].toDouble())},
                            {"texto", t.first}, {"icone", t.second}};
        if (iso >= a && iso <= b) naViagem << m;
        if (proximos.size() < 7) proximos << m;
    }
    const QString lugar = c["lugar"].toString();
    if (!naViagem.isEmpty()) return {{"titulo", "Previsão para os dias da viagem · " + lugar}, {"dias", naViagem.mid(0, 7)}};
    return {{"titulo", "Agora em " + lugar + " (a previsão dos dias da viagem aparece até 16 dias antes)"}, {"dias", proximos}};
}

QVariantMap Viagens::malasFeitas(const QString &id) const
{
    int f = 0, t = 0;
    for (const auto &m : viagem(id)["malas"].toList()) { ++t; if (m.toMap()["feito"].toBool()) ++f; }
    return {{"feitas", f}, {"total", t}};
}

QString Viagens::nova(const QString &destino, const QString &inicio, const QString &fim)
{
    const QString d = destino.simplified(), a = dataOk(inicio), b = dataOk(fim);
    if (d.isEmpty()) return "!Escreva o destino.";
    if (d.size() > 120) return "!O destino pode ter até 120 letras.";
    if (a.isEmpty() || b.isEmpty()) return "!Data inválida. Use o formato 12/01/2027.";
    if (b < a) return "!A volta é antes da ida.";
    if (QDate::fromString(a, Qt::ISODate).daysTo(QDate::fromString(b, Qt::ISODate)) > 365) return "!A viagem passa de um ano.";
    QJsonArray malas;
    for (const QString &m : MALAS_INICIO) malas << QJsonObject{{"id", novoId()}, {"texto", m}, {"feito", false}};
    const QString id = novoId();
    m_v << QJsonObject{{"id", id}, {"destino", d}, {"inicio", a}, {"fim", b}, {"orcamento", 0}, {"roteiro", QJsonArray()},
                       {"malas", malas}, {"docs", QJsonArray()}, {"gastos", QJsonArray()}};
    gravar();
    return id;
}

QString Viagens::editar(const QString &id, const QString &destino, const QString &inicio, const QString &fim)
{
    const QString d = destino.simplified(), a = dataOk(inicio), b = dataOk(fim);
    if (d.isEmpty()) return "!Escreva o destino.";
    if (d.size() > 120) return "!O destino pode ter até 120 letras.";
    if (a.isEmpty() || b.isEmpty()) return "!Data inválida. Use o formato 12/01/2027.";
    if (b < a) return "!A volta é antes da ida.";
    mudar(id, [&](QJsonObject &o) {
        if (o["destino"].toString() != d) o.remove("clima");     // outro lugar: o clima antigo não vale
        o["destino"] = d; o["inicio"] = a; o["fim"] = b;
    });
    return id;
}

void Viagens::apagar(const QString &id)
{
    const int i = achar(id);
    if (i < 0) return;
    m_v.removeAt(i);
    gravar();
}

bool Viagens::adicionar(const QString &id, const QString &lista, const QVariantMap &item)
{
    QJsonObject n{{"id", novoId()}};
    const auto txt = [&](const char *k, int max) { return item.value(k).toString().simplified().left(max); };
    if (lista == "roteiro") {
        const int i = achar(id);
        if (i < 0) return false;
        // o dia tem de estar dentro da viagem (1 até o número de dias da ida à volta)
        const QJsonObject v = m_v.at(i).toObject();
        const int dias = QDate::fromString(v["inicio"].toString(), Qt::ISODate).daysTo(QDate::fromString(v["fim"].toString(), Qt::ISODate)) + 1;
        const int dia = item.value("dia").toInt();
        if (dia < 1 || dia > dias) return false;
        n["dia"] = dia; n["texto"] = txt("texto", 200);
        const QString h = txt("hora", 5);
        if (!h.isEmpty() && !QTime::fromString(h, "H:mm").isValid()) return false;
        n["hora"] = h.isEmpty() ? QString() : QTime::fromString(h, "H:mm").toString("HH:mm");
        if (n["texto"].toString().isEmpty()) return false;
    } else if (lista == "malas") {
        n["texto"] = txt("texto", 120); n["feito"] = false;
        if (n["texto"].toString().isEmpty()) return false;
    } else if (lista == "docs") {
        n["tipo"] = txt("tipo", 30); n["titulo"] = txt("titulo", 120); n["codigo"] = txt("codigo", 60);
        n["quando"] = txt("quando", 60); n["notas"] = item.value("notas").toString().trimmed().left(500);
        if (n["titulo"].toString().isEmpty()) return false;
    } else if (lista == "gastos") {
        const double v = item.value("valor").typeId() == QMetaType::QString ? valor(item.value("valor").toString()) : item.value("valor").toDouble();
        if (v <= 0) return false;
        n["valor"] = v; n["descricao"] = txt("descricao", 120);
        n["pagou"] = txt("pagou", 40);                  // quem pagou (para dividir entre os viajantes); vazio = não divide
        n["categoria"] = categorias().contains(txt("categoria", 30)) ? txt("categoria", 30) : QStringLiteral("Outros");
    } else return false;
    if (achar(id) < 0) return false;
    mudar(id, [&](QJsonObject &o) { QJsonArray a = o[lista].toArray(); a << n; o[lista] = a; });
    return true;
}

void Viagens::tirar(const QString &id, const QString &lista, const QString &itemId)
{
    mudar(id, [&](QJsonObject &o) {
        QJsonArray a = o[lista].toArray();
        for (int i = 0; i < a.size(); ++i)
            if (a[i].toObject()["id"].toString() == itemId) { a.removeAt(i); break; }
        o[lista] = a;
    });
}

void Viagens::marcar(const QString &id, const QString &itemId, bool feito)
{
    mudar(id, [&](QJsonObject &o) {
        QJsonArray a = o["malas"].toArray();
        for (int i = 0; i < a.size(); ++i)
            if (a[i].toObject()["id"].toString() == itemId) { QJsonObject m = a[i].toObject(); m["feito"] = feito; a[i] = m; }
        o["malas"] = a;
    });
}

void Viagens::desmarcarMalas(const QString &id)
{
    mudar(id, [&](QJsonObject &o) {
        QJsonArray a = o["malas"].toArray();
        for (int i = 0; i < a.size(); ++i) { QJsonObject m = a[i].toObject(); m["feito"] = false; a[i] = m; }
        o["malas"] = a;
    });
}

bool Viagens::orcamento(const QString &id, const QString &texto)
{
    const double v = texto.trimmed().isEmpty() ? 0 : valor(texto);
    if (v < 0) return false;
    mudar(id, [&](QJsonObject &o) { o["orcamento"] = v; });
    return true;
}

// curl só para LER (GET), com prazo; o resultado chega em JSON
void Viagens::curl(const QString &url, const std::function<void(const QJsonObject &)> &pronto)
{
    auto *p = new QProcess(this);
    ++m_buscas;
    Q_EMIT buscandoMudou();
    connect(p, &QProcess::finished, this, [this, p, pronto](int codigo, QProcess::ExitStatus st) {
        const QByteArray saida = p->readAllStandardOutput();
        p->deleteLater();
        --m_buscas;
        Q_EMIT buscandoMudou();
        const QJsonObject o = QJsonDocument::fromJson(saida).object();
        if (codigo != 0 || st != QProcess::NormalExit || o.isEmpty()) { Q_EMIT climaFalhou("Sem internet agora: o clima fica para depois."); return; }
        pronto(o);
    });
    connect(p, &QProcess::errorOccurred, this, [this, p](QProcess::ProcessError e) {
        if (e != QProcess::FailedToStart) return;
        p->deleteLater();
        --m_buscas;
        Q_EMIT buscandoMudou();
        Q_EMIT climaFalhou("O curl não está instalado: sem clima.");
    });
    p->start("curl", {"-fsS", "--proto", "=https", "--max-time", "12", "--max-filesize", "2000000", url});
}

void Viagens::buscarClima(const QString &id, bool forcar)
{
    const QVariantMap v = viagem(id);
    if (v.isEmpty() || m_buscas > 0) return;
    const QVariantMap c = v["clima"].toMap();
    const qint64 idade = QDateTime::currentSecsSinceEpoch() - c["quando"].toLongLong();
    if (!forcar && !c.isEmpty() && idade < 3 * 3600) return;
    const QString destino = v["destino"].toString().section(',', 0, 0).remove(QRegularExpression("[&=#+%;]")).trimmed();
    QUrl g("https://geocoding-api.open-meteo.com/v1/search");
    g.setQuery(QUrlQuery{{"name", destino}, {"count", "1"}, {"language", "pt"}, {"format", "json"}});
    curl(g.toString(QUrl::FullyEncoded), [this, id](const QJsonObject &geo) {
        const QJsonObject r = geo["results"].toArray().first().toObject();
        if (r.isEmpty()) { Q_EMIT climaFalhou("Não achei esse destino no mapa do clima."); return; }
        const double lat = r["latitude"].toDouble(), lon = r["longitude"].toDouble();
        QString lugar = r["name"].toString();
        if (!r["country"].toString().isEmpty()) lugar += ", " + r["country"].toString();
        QUrl f("https://api.open-meteo.com/v1/forecast");
        f.setQuery(QUrlQuery{{"latitude", QString::number(lat, 'f', 4)}, {"longitude", QString::number(lon, 'f', 4)},
                             {"daily", "weather_code,temperature_2m_max,temperature_2m_min"}, {"timezone", "auto"}, {"forecast_days", "16"}});
        curl(f.toString(QUrl::FullyEncoded), [this, id, lugar](const QJsonObject &p) {
            const QJsonObject d = p["daily"].toObject();
            const QJsonArray t = d["time"].toArray(), cod = d["weather_code"].toArray(), mx = d["temperature_2m_max"].toArray(), mn = d["temperature_2m_min"].toArray();
            QJsonArray dias;
            for (int i = 0; i < t.size(); ++i)
                dias << QJsonObject{{"data", t[i].toString()}, {"codigo", cod[i].toInt()}, {"max", mx[i].toDouble()}, {"min", mn[i].toDouble()}};
            if (dias.isEmpty()) { Q_EMIT climaFalhou("A previsão veio vazia."); return; }
            mudar(id, [&](QJsonObject &o) { o["clima"] = QJsonObject{{"quando", QDateTime::currentSecsSinceEpoch()}, {"lugar", lugar}, {"dias", dias}}; });
        });
    });
}

// ───────── o mapa do roteiro ─────────
static QString pastaCacheViagens()
{
    const QString d = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/lavyn/viagens";
    QDir().mkpath(d + "/ladrilhos");
    return d;
}
static const char *AGENTE = "Lavyn-Viagens/2.0 (lavyn-os)";

void Viagens::geocodificar(const QStringList &pedidos, int i, const std::function<void()> &fim)
{
    while (i < pedidos.size() && m_geo.contains(pedidos[i])) ++i;
    if (i >= pedidos.size()) { fim(); return; }
    QUrl u("https://nominatim.openstreetmap.org/search");
    u.setQuery(QUrlQuery{{"q", pedidos[i]}, {"format", "jsonv2"}, {"limit", "1"}, {"accept-language", "pt-BR"}});
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p, pedidos, i, fim](int codigo, QProcess::ExitStatus st) {
        const QJsonArray a = QJsonDocument::fromJson(p->readAllStandardOutput()).array();
        p->deleteLater();
        if (codigo != 0 || st != QProcess::NormalExit) { fim(); return; }   // sem internet: fica com o que já tem
        const QJsonObject r = a.first().toObject();
        m_geo[pedidos[i]] = r.isEmpty() ? QJsonValue() : QJsonValue(QJsonArray{r["lat"].toString().toDouble(), r["lon"].toString().toDouble()});
        QSaveFile f(pastaCacheViagens() + "/lugares.json");
        if (f.open(QIODevice::WriteOnly)) { f.write(QJsonDocument(m_geo).toJson(QJsonDocument::Compact)); f.commit(); }
        // a regra do Nominatim: no máximo um pedido por segundo
        QTimer::singleShot(1100, this, [this, pedidos, i, fim]() { geocodificar(pedidos, i + 1, fim); });
    });
    connect(p, &QProcess::errorOccurred, this, [p, fim](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { p->deleteLater(); fim(); } });
    p->start("curl", {"-fsS", "--proto", "=https", "--max-time", "12", "--max-filesize", "500000", "-A", AGENTE, u.toString(QUrl::FullyEncoded)});
}

void Viagens::baixarLadrilhos(const QStringList &faltam, int i, const std::function<void()> &fim)
{
    if (i >= faltam.size()) { fim(); return; }
    const QStringList k = faltam[i].split('/');
    const QString arq = pastaCacheViagens() + "/ladrilhos/" + k.join('-') + ".png";
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p, faltam, i, fim, arq](int codigo, QProcess::ExitStatus) {
        p->deleteLater();
        if (codigo != 0) QFile::remove(arq);
        baixarLadrilhos(faltam, i + 1, fim);
    });
    connect(p, &QProcess::errorOccurred, this, [p, fim](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) { p->deleteLater(); fim(); } });
    p->start("curl", {"-fsS", "--proto", "=https", "--max-time", "12", "--max-filesize", "500000", "-A", AGENTE, "-o", arq,
                      "https://tile.openstreetmap.org/" + faltam[i] + ".png"});
}

void Viagens::montarMapa(const QString &id, int largura, int altura)
{
    const QVariantMap v = viagem(id);
    if (v.isEmpty() || m_montando || largura < 64 || altura < 64) return;
    if (!m_geoLido) {
        QFile f(pastaCacheViagens() + "/lugares.json");
        if (f.open(QIODevice::ReadOnly)) m_geo = QJsonDocument::fromJson(f.readAll()).object();
        m_geoLido = true;
    }
    const QString destino = v["destino"].toString().trimmed();
    // as atividades na ordem do roteiro (dia e hora), numeradas como na lista
    QVariantList rot = v["roteiro"].toList();
    std::stable_sort(rot.begin(), rot.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap x = a.toMap(), y = b.toMap();
        if (x["dia"].toInt() != y["dia"].toInt()) return x["dia"].toInt() < y["dia"].toInt();
        return (x["hora"].toString().isEmpty() ? "99" : x["hora"].toString()) < (y["hora"].toString().isEmpty() ? "99" : y["hora"].toString());
    });
    QStringList pedidos{destino};
    for (const QVariant &r : rot) pedidos << r.toMap()["texto"].toString().trimmed() + ", " + destino;
    m_montando = true;
    ++m_buscas; Q_EMIT buscandoMudou();
    geocodificar(pedidos, 0, [this, id, rot, pedidos, largura, altura]() {
        struct P { int n; double lat, lon; QString texto; };
        QList<P> pts;
        for (int i = 0; i < rot.size(); ++i) {
            const QJsonArray a = m_geo.value(pedidos[i + 1]).toArray();
            if (a.size() == 2) pts << P{i + 1, a[0].toDouble(), a[1].toDouble(), rot[i].toMap()["texto"].toString()};
        }
        const QJsonArray centro = m_geo.value(pedidos[0]).toArray();
        if (pts.isEmpty() && centro.size() != 2) {
            m_montando = false; --m_buscas; Q_EMIT buscandoMudou();
            Q_EMIT mapaPronto(id, {{"erro", QStringLiteral("Não achei os lugares do roteiro no mapa.")}});
            return;
        }
        auto mx = [](double lon) { return (lon + 180.0) / 360.0; };
        auto my = [](double lat) { const double r = qBound(-85.05, lat, 85.05) * M_PI / 180.0; return (1 - std::log(std::tan(r) + 1 / std::cos(r)) / M_PI) / 2; };
        double x0 = 1, x1 = 0, y0 = 1, y1 = 0;
        auto incluir = [&](double lat, double lon) { x0 = qMin(x0, mx(lon)); x1 = qMax(x1, mx(lon)); y0 = qMin(y0, my(lat)); y1 = qMax(y1, my(lat)); };
        if (pts.isEmpty()) incluir(centro[0].toDouble(), centro[1].toDouble());
        for (const P &p : pts) incluir(p.lat, p.lon);
        // o maior zoom (até 16) em que todos os pontos cabem com folga de 48 px
        int z = 16;
        while (z > 3 && ((x1 - x0) * 256 * (1 << z) > largura - 96 || (y1 - y0) * 256 * (1 << z) > altura - 96)) --z;
        if (pts.size() <= 1) z = qMin(z, 14);
        const double e = 256.0 * (1 << z);
        const double ox = (x0 + x1) / 2 * e - largura / 2.0, oy = (y0 + y1) / 2 * e - altura / 2.0;
        QVariantList ladrilhos;
        QStringList faltam;
        const int n = 1 << z;
        for (int ty = int(std::floor(oy / 256)); ty <= int(std::floor((oy + altura) / 256)); ++ty) {
            if (ty < 0 || ty >= n) continue;
            for (int tx = int(std::floor(ox / 256)); tx <= int(std::floor((ox + largura) / 256)); ++tx) {
                const int txm = ((tx % n) + n) % n;
                const QString chave = QString("%1/%2/%3").arg(z).arg(txm).arg(ty);
                const QString arq = pastaCacheViagens() + "/ladrilhos/" + QString(chave).replace('/', '-') + ".png";
                if (!QFile::exists(arq)) faltam << chave;
                ladrilhos << QVariantMap{{"arquivo", arq}, {"x", tx * 256 - ox}, {"y", ty * 256 - oy}};
            }
        }
        QVariantList pontos;
        for (const P &p : pts) pontos << QVariantMap{{"n", p.n}, {"texto", p.texto}, {"x", mx(p.lon) * e - ox}, {"y", my(p.lat) * e - oy}};
        baixarLadrilhos(faltam, 0, [this, id, ladrilhos, pontos, rot]() {
            m_montando = false; --m_buscas; Q_EMIT buscandoMudou();
            Q_EMIT mapaPronto(id, {{"ladrilhos", ladrilhos}, {"pontos", pontos}, {"total", rot.size()}});
        });
    });
}
