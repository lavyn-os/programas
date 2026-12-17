// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "ajudante.h"
#include <cstdlib>
#include <QCoreApplication>
#include <QJsonDocument>
#include <QMutex>
#include <QSemaphore>
#include <QThread>
#include <QTimer>
#include <memory>

static Ajudante *s_eu = nullptr;
Ajudante *Ajudante::eu() { return s_eu; }
void Ajudante::ligar(int fd) { if (!s_eu) s_eu = new Ajudante(fd); }
Ajudante::Ajudante(int fd) : QObject(qApp)
{
    if (fd < 0 || !m_s.setSocketDescriptor(fd)) qWarning("sem o lavyn2-sistema: rede, energia e programas não vão responder");
    connect(&m_s, &QLocalSocket::readyRead, this, &Ajudante::ler);
    connect(&m_s, &QLocalSocket::disconnected, this, [this] {
        qWarning("o lavyn2-sistema saiu");
        const auto pendentes = m_espera;
        m_espera.clear();
        for (const auto &f : pendentes) if (f) f({{"erro", "sem o processo do sistema"}});
        // sem ele, rede, energia e programas param de vez (e a barra, já travada, não pode ligar outro): cai de
        // propósito para o vigia ligar a barra de novo, que nasce com um lavyn2-sistema novo
        QTimer::singleShot(0, [] { std::abort(); });
    });
}
void Ajudante::pedir(QJsonObject p, std::function<void(const QJsonObject &)> resposta)
{
    if (QThread::currentThread() != thread()) {                // de outra linha: entra na fila da principal
        QMetaObject::invokeMethod(this, [this, p, resposta] { pedir(p, resposta); }, Qt::QueuedConnection);
        return;
    }
    const int id = ++m_id;
    p["id"] = id;
    if (!vivo()) { if (resposta) resposta({{"erro", "sem o processo do sistema"}}); return; }
    m_espera.insert(id, resposta);
    m_s.write(QJsonDocument(p).toJson(QJsonDocument::Compact) + '\n');
    m_s.flush();
}
QJsonObject Ajudante::esperar(const QJsonObject &p, int ms)
{
    struct Caixa { QSemaphore s; QMutex m; QJsonObject r; };
    auto c = std::make_shared<Caixa>();
    pedir(p, [c](const QJsonObject &r) { { QMutexLocker l(&c->m); c->r = r; } c->s.release(); });
    if (!c->s.tryAcquire(1, ms)) return {};
    QMutexLocker l(&c->m);
    return c->r;
}
void Ajudante::ler()
{
    m_buf += m_s.readAll();
    if (m_buf.size() > 8 * 1024 * 1024 && m_buf.indexOf('\n') < 0) { m_buf.clear(); return; }   // linha sem fim: descarta, não cresce sem limite
    int fim;
    while ((fim = m_buf.indexOf('\n')) >= 0) {
        const QJsonObject r = QJsonDocument::fromJson(m_buf.left(fim)).object();
        m_buf.remove(0, fim + 1);
        if (!r.contains("id") && r["evento"].isString()) { Q_EMIT evento(r["evento"].toString()); continue; }
        const auto f = m_espera.take(r["id"].toInt());
        if (f) f(r);
    }
}
