// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include <QFileInfo>
#include "dados.h"
#include "glib.h"
#include "iryn.h"
#include "tema.h"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QTimeZone>
#include <QUuid>
#include <algorithm>
#include <cmath>
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>

extern "C" void g_settings_sync();

static QString pastaConfig()
{
    const QString x = qEnvironmentVariable("XDG_CONFIG_HOME");
    return (x.isEmpty() ? QDir::homePath() + "/.config" : x) + "/lavyn";
}
static QString arquivo() { return pastaConfig() + "/relogio.json"; }

static const char *DIAS_NOMES[] = {"segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"};
static const char *DIAS_LONGOS[] = {"Segunda-feira", "Terça-feira", "Quarta-feira", "Quinta-feira", "Sexta-feira", "Sábado", "Domingo"};
static const char *MESES[] = {"janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro",
                              "outubro", "novembro", "dezembro"};
static const QList<QPair<QString, QString>> CIDADES{
    {"São Paulo", "America/Sao_Paulo"}, {"Manaus", "America/Manaus"}, {"Rio Branco", "America/Rio_Branco"},
    {"Fernando de Noronha", "America/Noronha"}, {"Lisboa", "Europe/Lisbon"}, {"Londres", "Europe/London"},
    {"Paris", "Europe/Paris"}, {"Roma", "Europe/Rome"}, {"Madri", "Europe/Madrid"}, {"Berlim", "Europe/Berlin"},
    {"Nova York", "America/New_York"}, {"Miami", "America/New_York"}, {"Chicago", "America/Chicago"},
    {"Los Angeles", "America/Los_Angeles"}, {"Cidade do México", "America/Mexico_City"},
    {"Buenos Aires", "America/Argentina/Buenos_Aires"}, {"Santiago", "America/Santiago"}, {"Lima", "America/Lima"},
    {"Bogotá", "America/Bogota"}, {"Luanda", "Africa/Luanda"}, {"Maputo", "Africa/Maputo"},
    {"Joanesburgo", "Africa/Johannesburg"}, {"Cairo", "Africa/Cairo"}, {"Dubai", "Asia/Dubai"},
    {"Moscou", "Europe/Moscow"}, {"Índia (Nova Délhi)", "Asia/Kolkata"}, {"Pequim", "Asia/Shanghai"},
    {"Tóquio", "Asia/Tokyo"}, {"Seul", "Asia/Seoul"}, {"Sydney", "Australia/Sydney"}, {"Toronto", "America/Toronto"}};

// o mesmo PADRAO de dados.py
static QJsonObject padrao()
{
    return QJsonDocument::fromJson(R"({"alarmes": [], "acoes": [], "timers": [], "cidades": [], "voltas": [],
        "cronometro": {"inicio": null, "acumulado": 0.0},
        "foco": {"foco_min": 25, "pausa_min": 5, "ciclos": 4, "fase": null, "fim": null, "ciclo": 0, "hoje": "", "min_hoje": 0},
        "sono": {"ativo": false, "dormir": "23:00", "acordar": "06:30", "avisado": ""}})").object();
}

static QString novoId() { return QUuid::createUuid().toString(QUuid::Id128).left(10); }
static double agoraTs() { return QDateTime::currentMSecsSinceEpoch() / 1000.0; }

Dados::Dados(QObject *pai) : QObject(pai)
{
    m_relogio.setInterval(1000);
    connect(&m_relogio, &QTimer::timeout, this, [this] { ++m_tique; Q_EMIT tiqueMudou(); });
    // o vigia grava pelo os.replace: olhar a pasta; um tempinho junta as gravações seguidas
    m_olhar.setSingleShot(true);
    m_olhar.setInterval(80);
    connect(&m_olhar, &QTimer::timeout, this, [this] { usar(ler()); });
    QDir().mkpath(pastaConfig());
    // vigia só o relogio.json; a pasta (~/.config, que muda o tempo todo) só enquanto ele não existe. O os.replace
    // troca o arquivo: depois de cada aviso o caminho é posto de novo na lista
    auto vigiar = [this] {
        if (QFileInfo::exists(arquivo())) {
            if (!m_vigia.files().contains(arquivo())) m_vigia.addPath(arquivo());
            if (!m_vigia.directories().isEmpty()) m_vigia.removePaths(m_vigia.directories());
        } else if (!m_vigia.directories().contains(pastaConfig())) {
            m_vigia.addPath(pastaConfig());
        }
    };
    vigiar();
    connect(&m_vigia, &QFileSystemWatcher::fileChanged, this, [this, vigiar] { vigiar(); m_olhar.start(); });
    connect(&m_vigia, &QFileSystemWatcher::directoryChanged, this, [this, vigiar] {
        if (QFileInfo::exists(arquivo())) { vigiar(); m_olhar.start(); }
    });
    m_laco.setSingleShot(true);
    m_laco.setInterval(600);
    connect(&m_som, &QProcess::finished, &m_laco, QOverload<>::of(&QTimer::start));
    connect(&m_som, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart && m_som.program() == "pw-play") { m_som.setProgram("paplay"); m_laco.start(); }
    });
    connect(&m_laco, &QTimer::timeout, this, [this] { if (m_tocando) tocarUmaVez(); });
    usar(ler());
}

void Dados::setVivo(bool v)
{
    if (v == m_relogio.isActive()) return;
    if (v) { ++m_tique; Q_EMIT tiqueMudou(); m_relogio.start(); }
    else m_relogio.stop();
    Q_EMIT vivoMudou();
}

QStringList Dados::nomesCidades() const
{
    QStringList r;
    for (const auto &c : CIDADES) r << c.first;
    return r;
}

QJsonObject Dados::ler() const
{
    QFile f(arquivo());
    QJsonObject d = f.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(f.readAll()).object() : QJsonObject();
    const QJsonObject p = padrao();
    for (auto it = p.begin(); it != p.end(); ++it) {
        if (!d.contains(it.key())) d[it.key()] = it.value();
        else if (it.value().isObject()) {
            QJsonObject o = d[it.key()].toObject();
            const QJsonObject po = it.value().toObject();
            for (auto i2 = po.begin(); i2 != po.end(); ++i2)
                if (!o.contains(i2.key())) o[i2.key()] = i2.value();
            d[it.key()] = o;
        }
    }
    return d;
}

void Dados::usar(const QJsonObject &d)
{
    if (d == m_d && !m_var.isEmpty()) return;
    m_d = d;
    m_var = d.toVariantMap();
    Q_EMIT mudou();
    agendarAcordar();
}

// lê, deixa mudar e grava, com a trava de dados.py (flock em relogio.json.trava); só grava quando algo mudou
void Dados::mudar(const std::function<void(QJsonObject &)> &f)
{
    QDir().mkpath(pastaConfig());
    const QByteArray trava = QFile::encodeName(arquivo() + ".trava");
    const int fd = ::open(trava.constData(), O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd >= 0) flock(fd, LOCK_EX);
    QJsonObject d = ler();
    const QJsonObject antes = d;
    f(d);
    if (d != antes) {
        QSaveFile s(arquivo());
        if (s.open(QIODevice::WriteOnly)) {
            s.write(QJsonDocument(d).toJson(QJsonDocument::Indented));
            s.commit();
        }
    }
    if (fd >= 0) ::close(fd);                                   // fechar solta a trava
    usar(d);
}

// muda o item <id> da lista
static void cada(QJsonObject &d, const QString &lista, const QString &id, const std::function<void(QJsonObject &)> &f)
{
    QJsonArray a = d[lista].toArray();
    for (int i = 0; i < a.size(); ++i) {
        QJsonObject o = a[i].toObject();
        if (o["id"].toString() == id) { f(o); a[i] = o; }
    }
    d[lista] = a;
}

static QJsonArray paraJson(const QVariantList &l)
{
    QJsonArray a;
    for (const QVariant &v : l) a.append(v.toInt());
    return a;
}

// ───────── textos ─────────
QString Dados::diasTexto(const QVariantList &dias) const
{
    QList<int> d;
    for (const QVariant &v : dias) d << v.toInt();
    std::sort(d.begin(), d.end());
    if (d.isEmpty()) return "Só uma vez";
    if (d == QList<int>{0, 1, 2, 3, 4, 5, 6}) return "Todos os dias";
    if (d == QList<int>{0, 1, 2, 3, 4}) return "Dias úteis";
    if (d == QList<int>{5, 6}) return "Sábado e domingo";
    QStringList n;
    for (int i : d) if (i >= 0 && i < 7) n << QString::fromUtf8(DIAS_NOMES[i]);
    return n.join(", ");
}

QString Dados::fmtDur(double seg) const
{
    // limite de 99:59:59 (o mesmo do timer); valores enormes, negativos ou inválidos não dão volta no int
    const double lim = 99 * 3600 + 59 * 60 + 59;
    const int s = std::isfinite(seg) ? int(std::lround(std::clamp(seg, 0.0, lim))) : 0;
    const int h = s / 3600, m = (s % 3600) / 60, r = s % 60;
    return h ? QStringLiteral("%1:%2:%3").arg(h).arg(m, 2, 10, QChar('0')).arg(r, 2, 10, QChar('0'))
             : QStringLiteral("%1:%2").arg(m, 2, 10, QChar('0')).arg(r, 2, 10, QChar('0'));
}

QString Dados::horaAgora() const { return QTime::currentTime().toString("HH:mm"); }

QString Dados::dataDeHoje() const
{
    const QDate h = QDate::currentDate();
    return QStringLiteral("%1, %2 de %3").arg(QString::fromUtf8(DIAS_LONGOS[h.dayOfWeek() - 1])).arg(h.day())
        .arg(QString::fromUtf8(MESES[h.month() - 1]));
}

// o próximo disparo dos alarmes ligados (só os com "acordar", se soAcordar)
static QDateTime proximoDisparo(const QJsonObject &d0, bool soAcordar)
{
    const QDateTime agora = QDateTime::currentDateTime();
    QDateTime melhor;
    for (const QJsonValue &v : d0["alarmes"].toArray()) {
        const QJsonObject a = v.toObject();
        if (!a["ativo"].toBool() || (soAcordar && !a["acordar"].toBool())) continue;
        const QTime t = QTime::fromString(a["hora"].toString(), "HH:mm");
        if (!t.isValid()) continue;
        const QJsonArray dias = a["dias"].toArray();
        for (int k = 0; k < 8; ++k) {
            const QDateTime dia(agora.date().addDays(k), t);
            if (dia <= agora) continue;
            if (!dias.isEmpty() && !dias.contains(dia.date().dayOfWeek() - 1)) continue;
            if (!melhor.isValid() || dia < melhor) melhor = dia;
            break;
        }
    }
    return melhor;
}

static const char *AJUDANTE_ACORDAR = "/usr/lib/lavyn/relogio/lavyn-acordar-pc";

bool Dados::podeAcordar() const
{
    return QFileInfo(QString::fromLatin1(AJUDANTE_ACORDAR)).isExecutable()
        && QFile::exists("/usr/share/polkit-1/actions/org.lavyn.relogio.acordar.policy");
}

void Dados::acordar(const QString &id, bool sim)
{
    mudar([&](QJsonObject &d) {
        cada(d, "alarmes", id, [&](QJsonObject &a) { if (sim) a["acordar"] = true; else a.remove("acordar"); });
    });
}

// pede ao ajudante (pkexec, sem senha pela regra do polkit) o horário 1 min antes do próximo alarme com "acordar";
// sem nenhum, limpa. Só chama quando o horário muda
void Dados::agendarAcordar()
{
    if (!podeAcordar()) return;
    const QDateTime p = proximoDisparo(m_d, true);
    const qint64 em = p.isValid() ? p.toSecsSinceEpoch() - 60 : 0;
    if (em && em < QDateTime::currentSecsSinceEpoch() + 31) return;     // já está quase na hora: o PC está ligado
    if (em == m_acordarEm) return;
    m_acordarEm = em;
    QProcess::startDetached("pkexec", {QString::fromLatin1(AJUDANTE_ACORDAR), em ? QString::number(em) : QStringLiteral("limpar")});
}

QString Dados::proximoAlarme() const
{
    const QDateTime agora = QDateTime::currentDateTime();
    QDateTime melhor;
    for (const QJsonValue &v : m_d["alarmes"].toArray()) {
        const QJsonObject a = v.toObject();
        if (!a["ativo"].toBool()) continue;
        const QTime t = QTime::fromString(a["hora"].toString(), "HH:mm");
        if (!t.isValid()) continue;
        const QJsonArray dias = a["dias"].toArray();
        for (int k = 0; k < 8; ++k) {
            const QDateTime dia(agora.date().addDays(k), t);
            if (dia <= agora) continue;
            if (!dias.isEmpty() && !dias.contains(dia.date().dayOfWeek() - 1)) continue;
            if (!melhor.isValid() || dia < melhor) melhor = dia;
            break;
        }
    }
    if (!melhor.isValid()) return "Nenhum alarme ligado";
    const qint64 dd = agora.date().daysTo(melhor.date());
    const QString quando = dd == 0 ? "hoje" : dd == 1 ? "amanhã" : QString::fromUtf8(DIAS_LONGOS[melhor.date().dayOfWeek() - 1]).toLower();
    return QStringLiteral("Próximo alarme: %1 às %2").arg(quando, melhor.toString("HH:mm"));
}

QVariantList Dados::apps() const
{
    if (!m_apps.isEmpty()) return m_apps;
    struct Lista { void *dado; Lista *prox; Lista *ant; };
    Lista *todos = static_cast<Lista *>(g_app_info_get_all());
    for (Lista *l = todos; l; l = l->prox)
        if (g_app_info_should_show(l->dado) && g_app_info_get_id(l->dado))
            m_apps << QVariantMap{{"nome", QString::fromUtf8(g_app_info_get_display_name(l->dado))},
                                  {"id", QString::fromUtf8(g_app_info_get_id(l->dado))}};
    g_list_free_full(todos, g_object_unref);
    std::sort(m_apps.begin(), m_apps.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap()["nome"].toString().toLower() < b.toMap()["nome"].toString().toLower(); });
    return m_apps;
}

static QString nomeDoApp(const QString &id)
{
    if (id.isEmpty()) return {};
    void *i = g_desktop_app_info_new(id.toUtf8().constData());
    if (!i) return {};                                          // o programa foi removido deste PC
    const QString n = QString::fromUtf8(g_app_info_get_display_name(i));
    g_object_unref(i);
    return n;
}

QString Dados::textoAcao(const QVariantMap &a) const
{
    static const QHash<QString, QString> tipos{{"abrir", "Abrir programa"}, {"desligar", "Desligar o computador"},
        {"reiniciar", "Reiniciar o computador"}, {"suspender", "Suspender o computador"}, {"avisar", "Avisar"}};
    const QString tipo = a["tipo"].toString();
    QString nome = tipos.value(tipo, tipo);
    if (tipo == "abrir") {
        const QString n = nomeDoApp(a["alvo"].toString());
        nome = n.isEmpty() ? "Abrir programa" : "Abrir " + n;
    } else if (tipo == "avisar")
        nome = QStringLiteral("Avisar “%1”").arg(a["alvo"].toString());
    if (a["modo"].toString() == "contagem") {
        if (a["ativo"].toBool() && !a["quando"].isNull() && a["quando"].isValid())
            return nome + " · em " + fmtDur(a["quando"].toDouble() - agoraTs());
        return nome + " · depois de " + fmtDur(a["segundos"].toDouble());
    }
    return nome + " · às " + a["hora"].toString() + " · " + diasTexto(a["dias"].toList()).toLower();
}

QStringList Dados::resumo() const
{
    QStringList r;
    const double agora = agoraTs();
    for (const QJsonValue &v : m_d["timers"].toArray()) {
        const QJsonObject t = v.toObject();
        if (t["estado"].toString() == "rodando")
            r << QStringLiteral("Timer %1: %2").arg(t["nome"].toString(), fmtDur(t["fim"].toDouble() - agora)).replace("Timer : ", "Timer: ");
    }
    for (const QJsonValue &v : m_d["acoes"].toArray())
        if (v.toObject()["ativo"].toBool()) r << textoAcao(v.toObject().toVariantMap());
    const QJsonObject f = m_d["foco"].toObject();
    if (!f["fase"].isNull() && f["fase"].isString())
        r << QStringLiteral("Foco (%1): %2").arg(f["fase"].toString() == "foco" ? "concentrado" : "pausa",
                                                 fmtDur(f["fim"].toDouble() - agora));
    if (r.isEmpty()) r << "Nada rodando agora.";
    return r.mid(0, 6);
}

QString Dados::horaEm(const QString &tz) const
{
    const QTimeZone z(tz.toUtf8());
    return z.isValid() ? QDateTime::currentDateTime().toTimeZone(z).toString("HH:mm") : QString();
}

QString Dados::diferenca(const QString &tz) const
{
    const QTimeZone z(tz.toUtf8());
    if (!z.isValid()) return {};
    const QDateTime agora = QDateTime::currentDateTime();
    const double dif = (z.offsetFromUtc(agora) - agora.offsetFromUtc()) / 3600.0;
    if (dif > 0) return '+' + QString::number(dif, 'g', 6) + 'h';
    if (dif < 0) return QStringLiteral("−") + QString::number(-dif, 'g', 6) + 'h';
    return "mesma hora";
}

static QDateTime horaRedonda(int desloc)
{
    QDateTime t = QDateTime::currentDateTime();
    if (desloc) {                         // com a régua: horas cheias, para a conta ficar fácil de ler
        const QTime h = t.time();
        t.setTime(QTime(h.hour(), 0));
        t = t.addSecs(qint64(desloc) * 60);
    }
    return t;
}

QString Dados::horaAquiDesloc(int desloc) const { return horaRedonda(desloc).toString("HH:mm"); }

QString Dados::horaEmDesloc(const QString &tz, int desloc) const
{
    const QTimeZone z(tz.toUtf8());
    if (!z.isValid()) return {};
    const QDateTime aqui = horaRedonda(desloc), la = aqui.toTimeZone(z);
    const qint64 dias = QDate::currentDate().daysTo(la.date());
    const QString h = la.toString("HH:mm");
    if (dias == 1) return h + QStringLiteral(" amanhã");
    if (dias == -1) return h + QStringLiteral(" ontem");
    if (dias > 1) return h + QStringLiteral(" +%1 dias").arg(dias);
    if (dias < -1) return h + QStringLiteral(" −%1 dias").arg(-dias);
    return h;
}

QString Dados::climaAgora() const
{
    QFile f(QDir::homePath() + "/.cache/lavyn/calendario/tempo.json");
    const QString base = qEnvironmentVariable("XDG_CACHE_HOME");
    if (!base.isEmpty()) f.setFileName(base + "/lavyn/calendario/tempo.json");
    if (!f.open(QIODevice::ReadOnly)) return {};
    const QJsonObject d = QJsonDocument::fromJson(f.readAll()).object();
    if (agoraTs() - d.value("quando").toDouble() > 6 * 3600) return {};
    const QJsonObject a = d.value("agora").toObject();
    if (!a.contains("temp") || a.value("temp").isNull()) return {};
    const QString s = a.value("simbolo").toString();
    QString ceu;
    if (s.contains("thunder")) ceu = QStringLiteral("trovoada");
    else if (s.contains("snow") || s.contains("sleet")) ceu = QStringLiteral("frio com neve");
    else if (s.contains("rain")) ceu = QStringLiteral("chuva");
    else if (s.startsWith("clearsky")) ceu = s.endsWith("night") ? QStringLiteral("céu limpo") : QStringLiteral("sol");
    else if (s.startsWith("fair") || s.startsWith("partlycloudy")) ceu = QStringLiteral("algumas nuvens");
    else if (s.startsWith("cloudy")) ceu = QStringLiteral("nublado");
    else if (s.startsWith("fog")) ceu = QStringLiteral("neblina");
    const int h = QTime::currentTime().hour();
    const QString ola = h < 12 ? QStringLiteral("Bom dia") : h < 18 ? QStringLiteral("Boa tarde") : QStringLiteral("Boa noite");
    const QString temp = QString::number(qRound(a.value("temp").toDouble())) + QStringLiteral("°");
    return ola + QStringLiteral(" · ") + (ceu.isEmpty() ? temp : temp + QStringLiteral(" e ") + ceu);
}

double Dados::agora() const { return agoraTs(); }

QString Dados::horaOk(const QString &t0) const
{
    QString t = t0.trimmed().replace('h', ':').replace('.', ':');
    if (!t.contains(':')) t += ":00";
    const QStringList p = t.split(':');
    bool a = false, b = false;
    const int h = p.value(0).toInt(&a), m = p.value(1).toInt(&b);
    if (a && b && h >= 0 && h < 24 && m >= 0 && m < 60)
        return QStringLiteral("%1:%2").arg(h, 2, 10, QChar('0')).arg(m, 2, 10, QChar('0'));
    return {};
}

// ───────── mudanças ─────────
QString Dados::novoAlarme(const QString &hora, const QString &nome, const QVariantList &dias, const QString &som, int soneca)
{
    const QString h = horaOk(hora);
    if (h.isEmpty()) return {};
    mudar([&](QJsonObject &d) {
        QJsonArray a = d["alarmes"].toArray();
        QJsonObject al{{"id", novoId()}, {"hora", h}, {"nome", nome.trimmed().isEmpty() ? "Alarme" : nome.trimmed()},
                       {"dias", paraJson(dias)}, {"ativo", true}, {"soneca", std::clamp(soneca, 1, 60)}};
        if (!som.isEmpty()) al["som"] = som;
        a.append(al);
        d["alarmes"] = a;
    });
    return h;
}

QString Dados::editarAlarme(const QString &id, const QString &hora, const QString &nome, const QVariantList &dias,
                            const QString &som, int soneca)
{
    const QString h = horaOk(hora);
    if (h.isEmpty()) return {};
    mudar([&](QJsonObject &d) {
        cada(d, "alarmes", id, [&](QJsonObject &a) {
            // hora nova: a soneca que estava contando não vale mais
            if (a["hora"].toString() != h) a.remove("soneca_ate");
            a["hora"] = h;
            a["nome"] = nome.trimmed().isEmpty() ? QStringLiteral("Alarme") : nome.trimmed();
            a["dias"] = paraJson(dias);
            a["soneca"] = std::clamp(soneca, 1, 60);
            if (som.isEmpty()) a.remove("som");
            else a["som"] = som;
            a["ativo"] = true;
        });
    });
    return h;
}

namespace {
QString pastaSons() { return qEnvironmentVariable("LAVYN_RELOGIO_SONS", "/usr/share/sounds/lavyn"); }
// id → arquivo; os do Lavyn e os do tema de sons livre (freedesktop) quando estiverem instalados
QString arquivoDoSom(const QString &id)
{
    if (id == "suave") return pastaSons() + "/relogio-timer.wav";
    if (id == "classico") return "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga";
    if (id == "campainha") return "/usr/share/sounds/freedesktop/stereo/bell.oga";
    if (id == "toque") return "/usr/share/sounds/freedesktop/stereo/phone-incoming-call.oga";
    return pastaSons() + "/relogio-alarme.wav";
}
}

QVariantList Dados::sons() const
{
    const QList<QPair<QString, QString>> todos{{"", tr("Alarme do Lavyn")}, {"suave", tr("Suave")},
                                               {"classico", tr("Despertador clássico")}, {"campainha", tr("Campainha")},
                                               {"toque", tr("Toque de telefone")}};
    QVariantList r;
    for (const auto &s : todos)
        if (s.first.isEmpty() || QFile::exists(arquivoDoSom(s.first))) r << QVariantMap{{"id", s.first}, {"nome", s.second}};
    return r;
}

void Dados::ligar(const QString &lista, const QString &id, bool ativo)
{
    mudar([&](QJsonObject &d) {
        cada(d, lista, id, [&](QJsonObject &x) {
            x["ativo"] = ativo;
            if (lista == "acoes" && ativo && x["modo"].toString() == "contagem")
                x["quando"] = agoraTs() + (x.contains("segundos") ? x["segundos"].toDouble() : 60);
        });
    });
}

void Dados::apagar(const QString &lista, const QString &id)
{
    mudar([&](QJsonObject &d) {
        QJsonArray a, velho = d[lista].toArray();
        for (const QJsonValue &v : velho) if (v.toObject()["id"].toString() != id) a.append(v);
        d[lista] = a;
    });
}

void Dados::novoTimer(const QString &nome, int seg)
{
    if (seg < 1 || seg > 99 * 3600) return;   // de 1 s a 99 h; vazio, negativo ou gigante não vira timer
    mudar([&](QJsonObject &d) {
        QJsonArray a = d["timers"].toArray();
        a.append(QJsonObject{{"id", novoId()}, {"nome", nome}, {"total", seg}, {"estado", "rodando"}, {"fim", agoraTs() + seg},
                             {"restante", seg}});
        d["timers"] = a;
    });
}

void Dados::renomearTimer(const QString &id, const QString &nome)
{
    mudar([&](QJsonObject &d) {
        cada(d, "timers", id, [&](QJsonObject &t) { t["nome"] = nome.trimmed(); });
    });
}

void Dados::pausarTimer(const QString &id)
{
    mudar([&](QJsonObject &d) {
        cada(d, "timers", id, [](QJsonObject &t) {
            const QString e = t["estado"].toString();
            if (e == "rodando") {
                t["estado"] = "pausado"; t["restante"] = std::max(0.0, t["fim"].toDouble() - agoraTs()); t["fim"] = QJsonValue::Null;
            } else if (e == "pausado") {
                t["estado"] = "rodando"; t["fim"] = agoraTs() + t["restante"].toDouble();
            } else {
                t["estado"] = "rodando"; t["fim"] = agoraTs() + t["total"].toDouble(); t["restante"] = t["total"];
            }
        });
    });
}

void Dados::maisMinuto(const QString &id)
{
    mudar([&](QJsonObject &d) {
        cada(d, "timers", id, [](QJsonObject &t) {
            t["total"] = t["total"].toDouble() + 60;
            if (t["estado"].toString() == "rodando") t["fim"] = t["fim"].toDouble() + 60;
            else t["restante"] = t["restante"].toDouble() + 60;
        });
    });
}

void Dados::cronometro(const QString &o)
{
    mudar([&](QJsonObject &d) {
        QJsonObject cr = d["cronometro"].toObject();
        const double agora = agoraTs();
        const bool rodando = cr["inicio"].isDouble();
        const double tot = cr["acumulado"].toDouble() + (rodando ? agora - cr["inicio"].toDouble() : 0);
        if (o == "alternar") {
            if (rodando) { cr["acumulado"] = tot; cr["inicio"] = QJsonValue::Null; }
            else cr["inicio"] = agora;
        } else if (o == "volta") {
            QJsonArray v = d["voltas"].toArray();
            double soma = 0;
            for (const QJsonValue &x : v) soma += x.toDouble();
            v.append(tot - soma);
            d["voltas"] = v;
        } else {
            cr["acumulado"] = 0.0; cr["inicio"] = QJsonValue::Null; d["voltas"] = QJsonArray();
        }
        d["cronometro"] = cr;
    });
}

QString Dados::novaAcao(const QVariantMap &v)
{
    QJsonObject a{{"id", novoId()}, {"tipo", v["tipo"].toString()}, {"ativo", true}, {"alvo", v["alvo"].toString()}};
    if (a["tipo"] == "avisar" && a["alvo"].toString().trimmed().isEmpty()) a["alvo"] = "Hora marcada!";
    if (v["modo"].toString() == "contagem") {
        const int s = v["minutos"].toInt() * 60;
        a["modo"] = "contagem"; a["segundos"] = s; a["quando"] = agoraTs() + s;
    } else {
        const QString h = horaOk(v["hora"].toString());
        if (h.isEmpty()) return {};
        a["modo"] = "horario"; a["hora"] = h; a["dias"] = paraJson(v["dias"].toList());
    }
    mudar([&](QJsonObject &d) { QJsonArray l = d["acoes"].toArray(); l.append(a); d["acoes"] = l; });
    return textoAcao(a.toVariantMap());
}

void Dados::naoPerturbe(bool ligado)
{
    if (void *s = ajustesSeHouver("org.gnome.desktop.notifications")) {
        g_settings_set_boolean(s, "show-banners", !ligado);
        g_settings_sync();
        g_object_unref(s);
    }
}

void Dados::foco(bool comecar)
{
    mudar([&](QJsonObject &d) {
        QJsonObject f = d["foco"].toObject();
        if (comecar) { f["fase"] = "foco"; f["ciclo"] = 0; f["fim"] = agoraTs() + f["foco_min"].toDouble() * 60; }
        else { f["fase"] = QJsonValue::Null; f["fim"] = QJsonValue::Null; }
        d["foco"] = f;
    });
    naoPerturbe(comecar);
}

void Dados::focoAjuste(const QString &chave, int v)
{
    mudar([&](QJsonObject &d) { QJsonObject f = d["foco"].toObject(); f[chave] = v; d["foco"] = f; });
}

bool Dados::sono(bool ativo, const QString &dormir, const QString &acordar)
{
    const QString d1 = horaOk(dormir), a1 = horaOk(acordar);
    if (d1.isEmpty() || a1.isEmpty()) return false;
    mudar([&](QJsonObject &d) {
        QJsonObject s = d["sono"].toObject();
        s["ativo"] = ativo; s["dormir"] = d1; s["acordar"] = a1;
        d["sono"] = s;
        QJsonArray al;
        for (const QJsonValue &v : d["alarmes"].toArray()) if (v.toObject()["id"].toString() != "sono") al.append(v);
        if (ativo)
            al.append(QJsonObject{{"id", "sono"}, {"hora", a1}, {"nome", "Acordar (rotina de sono)"},
                                  {"dias", QJsonArray{0, 1, 2, 3, 4, 5, 6}}, {"ativo", true}, {"soneca", 10}});
        d["alarmes"] = al;
    });
    return true;
}

void Dados::addCidade(int i)
{
    if (i < 0 || i >= CIDADES.size()) return;
    mudar([&](QJsonObject &d) {
        QJsonArray c = d["cidades"].toArray();
        for (const QJsonValue &v : c) if (v.toObject()["nome"].toString() == CIDADES[i].first) return;
        c.append(QJsonObject{{"nome", CIDADES[i].first}, {"tz", CIDADES[i].second}});
        d["cidades"] = c;
    });
}

void Dados::tirarCidade(const QString &nome)
{
    mudar([&](QJsonObject &d) {
        QJsonArray c;
        for (const QJsonValue &v : d["cidades"].toArray()) if (v.toObject()["nome"].toString() != nome) c.append(v);
        d["cidades"] = c;
    });
}

void Dados::fixarCidade(const QString &nome)
{
    mudar([&](QJsonObject &d) {
        const QJsonArray orig = d["cidades"].toArray();
        QJsonArray c;
        for (const QJsonValue &v : orig) if (v.toObject()["nome"].toString() == nome) c.append(v);
        for (const QJsonValue &v : orig) if (v.toObject()["nome"].toString() != nome) c.append(v);
        d["cidades"] = c;
    });
}

QVariantMap Dados::alarme(const QString &id) const
{
    for (const QJsonValue &v : m_d["alarmes"].toArray())
        if (v.toObject()["id"].toString() == id) return v.toObject().toVariantMap();
    return {{"nome", "Alarme"}, {"soneca", 10}};
}

void Dados::soneca(const QString &id)
{
    mudar([&](QJsonObject &d) {
        cada(d, "alarmes", id, [](QJsonObject &a) {
            a["soneca_ate"] = agoraTs() + (a.contains("soneca") ? a["soneca"].toDouble() : 10) * 60;
            a["ativo"] = true;
        });
    });
}

QVariantMap Dados::entender(const QString &texto) const
{
    QList<QPair<QString, QString>> l;
    for (const QVariant &v : apps()) l << qMakePair(v.toMap()["nome"].toString(), v.toMap()["id"].toString());
    return irynEntender(texto, l);
}

void Dados::fazer(const QVariantMap &r)
{
    const QString tipo = r["tipo"].toString();
    mudar([&](QJsonObject &d) {
        if (tipo == "alarme") {
            QJsonArray a = d["alarmes"].toArray();
            a.append(QJsonObject{{"id", novoId()}, {"hora", r["hora"].toString()}, {"nome", r["nome"].toString()},
                                 {"dias", paraJson(r["dias"].toList())}, {"ativo", true}, {"soneca", 10}});
            d["alarmes"] = a;
        } else if (tipo == "timer") {
            const int s = r["segundos"].toInt();
            if (s < 1 || s > 99 * 3600) return;
            QJsonArray a = d["timers"].toArray();
            a.append(QJsonObject{{"id", novoId()}, {"nome", ""}, {"total", s}, {"estado", "rodando"}, {"fim", agoraTs() + s}, {"restante", s}});
            d["timers"] = a;
        } else {
            QJsonObject a{{"id", novoId()}, {"tipo", r["acao"].toString()}, {"alvo", r["alvo"].toString()}, {"ativo", true},
                          {"dias", paraJson(r["dias"].toList())}};
            if (r["segundos"].toInt()) {
                a["modo"] = "contagem"; a["quando"] = agoraTs() + r["segundos"].toInt(); a["segundos"] = r["segundos"].toInt();
            } else {
                a["modo"] = "horario"; a["hora"] = r["hora"].toString();
            }
            QJsonArray l = d["acoes"].toArray();
            l.append(a);
            d["acoes"] = l;
        }
    });
}

void Dados::tocarUmaVez()
{
    // cada volta um pouco mais alto (alarme gradual): 30 %, 45 %, 60 %… até 100 %
    const double v = m_volume;
    m_volume = std::min(1.0, m_volume + 0.15);
    if (m_som.program() == "paplay") m_som.setArguments({QStringLiteral("--volume=%1").arg(int(v * 65536)), m_arqSom});
    else m_som.setArguments({QStringLiteral("--volume=%1").arg(v, 0, 'f', 2), m_arqSom});
    m_som.start();
}

void Dados::tocar(bool sim, const QString &som)
{
    m_tocando = sim;
    if (sim) {
        m_arqSom = arquivoDoSom(som);
        if (!QFile::exists(m_arqSom)) m_arqSom = arquivoDoSom({});     // o som escolhido saiu do PC: o padrão
        m_volume = 0.3;
        m_som.setProgram("pw-play");
        m_som.setStandardOutputFile(QProcess::nullDevice());
        m_som.setStandardErrorFile(QProcess::nullDevice());
        if (QFile::exists(m_arqSom)) tocarUmaVez();
    } else {
        m_laco.stop();
        if (m_som.state() != QProcess::NotRunning) { m_som.terminate(); m_som.waitForFinished(500); }
    }
}
