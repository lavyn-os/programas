// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "bandeja.h"
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusServiceWatcher>
#include <QFileInfo>
#include <QFileSystemWatcher>
#include <QProcess>
#include <QTimer>

namespace {
const QString VIGIA = QStringLiteral("org.kde.StatusNotifierWatcher");
}

QDBusArgument &operator<<(QDBusArgument &a, const ItemMenuDbus &i)
{
    a.beginStructure();
    a << i.id << i.props;
    a.beginArray(qMetaTypeId<QDBusVariant>());
    for (const QVariant &f : i.filhos) a << f.value<QDBusVariant>();
    a.endArray();
    a.endStructure();
    return a;
}

const QDBusArgument &operator>>(const QDBusArgument &a, ItemMenuDbus &i)
{
    a.beginStructure();
    a >> i.id >> i.props;
    a.beginArray();
    i.filhos.clear();
    while (!a.atEnd()) { QDBusVariant v; a >> v; i.filhos << QVariant::fromValue(v); }
    a.endArray();
    a.endStructure();
    return a;
}

// ───────── org.kde.StatusNotifierItem ─────────
ItemSni::ItemSni(Bandeja *b) : QDBusAbstractAdaptor(b->m_raiz), m_b(b) {}
QString ItemSni::categoria() const { return QStringLiteral("ApplicationStatus"); }
QString ItemSni::id() const { return m_b->m_id; }
QString ItemSni::titulo() const { return m_b->m_titulo; }
QString ItemSni::icone() const { return m_b->m_icone; }
QString ItemSni::status() const
{
    switch (m_b->m_estado) {
    case Bandeja::Atencao: return QStringLiteral("NeedsAttention");
    case Bandeja::Ativo: return QStringLiteral("Active");
    default: return QStringLiteral("Passive");
    }
}
void ItemSni::Activate(int, int) { Q_EMIT m_b->ativado(); }
void ItemSni::SecondaryActivate(int, int) { Q_EMIT m_b->ativado(); }
void ItemSni::ContextMenu(int, int) {}          // o menu é o dbusmenu (a barra desenha)
void ItemSni::Scroll(int, const QString &) {}

// ───────── com.canonical.dbusmenu ─────────
MenuDbus::MenuDbus(Bandeja *b) : QDBusAbstractAdaptor(b->m_raizMenu), m_b(b) {}

uint MenuDbus::GetLayout(int, int, const QStringList &, ItemMenuDbus &layout)
{
    layout = ItemMenuDbus{};
    layout.props.insert(QStringLiteral("children-display"), QStringLiteral("submenu"));
    for (const auto &[id, texto] : m_b->m_menu) {
        ItemMenuDbus f;
        f.id = id;
        if (texto.isEmpty()) f.props.insert(QStringLiteral("type"), QStringLiteral("separator"));
        else f.props.insert(QStringLiteral("label"), texto);
        layout.filhos << QVariant::fromValue(QDBusVariant(QVariant::fromValue(f)));
    }
    return revisao;
}
bool MenuDbus::AboutToShow(int) { return false; }
void MenuDbus::Event(int id, const QString &evento, const QDBusVariant &, uint)
{
    if (evento == QLatin1String("clicked") && id > 0) Q_EMIT m_b->escolhido(id);
}

// ───────── Bandeja ─────────
Bandeja::Bandeja(const QString &id, QObject *pai) : QObject(pai), m_id(id), m_titulo(id)
{
    qDBusRegisterMetaType<ItemMenuDbus>();
    m_raiz = new QObject(this);
    m_raizMenu = new QObject(this);
    m_item = new ItemSni(this);
    m_dbusMenu = new MenuDbus(this);
}

void Bandeja::definir(const QString &titulo, const QString &icone, Estado estado)
{
    const bool t = titulo != m_titulo, i = icone != m_icone, e = estado != m_estado;
    m_titulo = titulo;
    m_icone = icone;
    m_estado = estado;
    // só avisa o que mudou: a barra relê o item a cada aviso
    if (t) Q_EMIT m_item->NewTitle();
    if (i) { Q_EMIT m_item->NewIcon(); Q_EMIT m_item->NewAttentionIcon(); }
    if (e) Q_EMIT m_item->NewStatus(m_item->status());
}

void Bandeja::menu(const QList<QPair<int, QString>> &itens)
{
    m_menu = itens;
    m_dbusMenu->revisao++;
    Q_EMIT m_dbusMenu->LayoutUpdated(m_dbusMenu->revisao, 0);
}

bool Bandeja::iniciar()
{
    QDBusConnection b = QDBusConnection::sessionBus();
    if (!b.isConnected()) return false;
    if (!b.registerObject(QStringLiteral("/StatusNotifierItem"), m_raiz, QDBusConnection::ExportAdaptors)) return false;
    if (!b.registerObject(QStringLiteral("/MenuBar"), m_raizMenu, QDBusConnection::ExportAdaptors)) return false;
    // a barra que reinicia (ou chega depois deste vigia) cria o vigia de novo: registra outra vez
    m_vigia = new QDBusServiceWatcher(VIGIA, b, QDBusServiceWatcher::WatchForRegistration, this);
    connect(m_vigia, &QDBusServiceWatcher::serviceRegistered, this, &Bandeja::registrar);
    if (b.interface()->isServiceRegistered(VIGIA)) registrar();
    return true;
}

void Bandeja::registrar()
{
    QDBusConnection b = QDBusConnection::sessionBus();
    b.asyncCall(QDBusMessage::createMethodCall(VIGIA, QStringLiteral("/StatusNotifierWatcher"), VIGIA,
                                               QStringLiteral("RegisterStatusNotifierItem")) << b.baseService());
}

void Bandeja::abrir(const QString &programa, const QStringList &args)
{
    QProcess::startDetached(programa, args);
}

// ───────── VigiaArquivos ─────────
VigiaArquivos::VigiaArquivos(const QStringList &arquivos, std::function<void()> fn, int espera, int folga, QObject *pai)
    : QObject(pai), m_arquivos(arquivos), m_fn(std::move(fn)), m_w(new QFileSystemWatcher(this)), m_junta(new QTimer(this)),
      m_folga(new QTimer(this))
{
    m_junta->setSingleShot(true);
    m_junta->setInterval(espera);
    connect(m_junta, &QTimer::timeout, this, [this] { vigiar(); m_fn(); });
    connect(m_w, &QFileSystemWatcher::fileChanged, m_junta, qOverload<>(&QTimer::start));
    connect(m_w, &QFileSystemWatcher::directoryChanged, m_junta, qOverload<>(&QTimer::start));
    m_folga->setInterval(folga * 60 * 1000);
    connect(m_folga, &QTimer::timeout, this, [this] { vigiar(); m_fn(); });
    m_folga->start();
    vigiar();
}

void VigiaArquivos::vigiar()
{
    // a pasta pode ter nascido depois, e o arquivo trocado sai da vigia: confere tudo de novo (addPath ignora repetidos)
    QStringList novos;
    for (const QString &a : m_arquivos) {
        const QFileInfo f(a);
        if (f.exists()) novos << f.absoluteFilePath();
        // a pasta do arquivo ou, se ela ainda não existe (casa nova), a mais próxima que existe: quando a pasta
        // nascer, a mudança chega e a vigia desce até o arquivo
        QString pasta = f.absolutePath();
        while (!QFileInfo(pasta).isDir() && pasta.size() > 1) pasta = QFileInfo(pasta).absolutePath();
        novos << pasta;
    }
    novos.removeDuplicates();
    for (const QString &n : std::as_const(novos))
        if (!m_w->files().contains(n) && !m_w->directories().contains(n)) m_w->addPath(n);
}
