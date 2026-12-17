// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// O ícone de um programa na pílula do relógio da barra do 2.0 (pedido do criador, 02/12/2026: o Escudo sempre; o
// Fluxo, o Zelo e a Iryn só enquanto uma função deles estiver ligada).
// É um StatusNotifierItem (org.kde.StatusNotifierItem em /StatusNotifierItem) com menu dbusmenu (/MenuBar), registrado
// em org.kde.StatusNotifierWatcher; se a barra reiniciar, registra de novo sozinho. Só QtCore + QtDBus: os vigias que
// usam esta peça não carregam QML nem janela (processos leves, que ficam a sessão inteira).
// Uso:  Bandeja b("escudo");  b.definir("Escudo · protegido", "security-high-symbolic", Bandeja::Ativo);
//       b.menu({{1, "Abrir o Escudo"}, {2, "Verificar agora"}});  ligar ativado() e escolhido(id);  b.iniciar();
// Sumir sem sair: Bandeja::Escondido (Status "Passive", que a barra não mostra).
#pragma once
#include <QDBusAbstractAdaptor>
#include <QDBusArgument>
#include <QDBusContext>
#include <QDBusObjectPath>
#include <QDBusVariant>
#include <QList>
#include <QObject>
#include <QPair>
#include <QString>
#include <QVariantMap>
#include <functional>

class QFileSystemWatcher;
class QTimer;

class QDBusServiceWatcher;

// um item do menu no formato do dbusmenu: (ia{sv}av)
struct ItemMenuDbus {
    int id = 0;
    QVariantMap props;
    QVariantList filhos;        // cada filho: QDBusVariant com outro ItemMenuDbus
};
Q_DECLARE_METATYPE(ItemMenuDbus)
QDBusArgument &operator<<(QDBusArgument &a, const ItemMenuDbus &i);
const QDBusArgument &operator>>(const QDBusArgument &a, ItemMenuDbus &i);

class Bandeja;

// org.kde.StatusNotifierItem
class ItemSni : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.StatusNotifierItem")
    Q_PROPERTY(QString Category READ categoria)
    Q_PROPERTY(QString Id READ id)
    Q_PROPERTY(QString Title READ titulo)
    Q_PROPERTY(QString Status READ status)
    Q_PROPERTY(QString IconName READ icone)
    Q_PROPERTY(QString AttentionIconName READ icone)
    Q_PROPERTY(bool ItemIsMenu READ soMenu)
    Q_PROPERTY(QDBusObjectPath Menu READ menu)
public:
    explicit ItemSni(Bandeja *b);
    QString categoria() const;
    QString id() const;
    QString titulo() const;
    QString status() const;
    QString icone() const;
    bool soMenu() const { return false; }
    QDBusObjectPath menu() const { return QDBusObjectPath("/MenuBar"); }
public Q_SLOTS:
    void Activate(int x, int y);
    void SecondaryActivate(int x, int y);
    void ContextMenu(int x, int y);
    void Scroll(int passo, const QString &direcao);
Q_SIGNALS:
    void NewTitle();
    void NewIcon();
    void NewAttentionIcon();
    void NewStatus(const QString &status);
private:
    Bandeja *m_b;
};

// com.canonical.dbusmenu (só o que a barra usa: GetLayout, AboutToShow, Event, e o resto respondido sem erro)
class MenuDbus : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "com.canonical.dbusmenu")
    Q_PROPERTY(uint Version READ versao)
    Q_PROPERTY(QString TextDirection READ direcao)
    Q_PROPERTY(QString Status READ status)
public:
    explicit MenuDbus(Bandeja *b);
    uint versao() const { return 3; }
    QString direcao() const { return QStringLiteral("ltr"); }
    QString status() const { return QStringLiteral("normal"); }
    uint revisao = 1;
public Q_SLOTS:
    uint GetLayout(int pai, int profundidade, const QStringList &props, ItemMenuDbus &layout);
    bool AboutToShow(int id);
    void Event(int id, const QString &evento, const QDBusVariant &dados, uint quando);
Q_SIGNALS:
    void LayoutUpdated(uint revisao, int pai);
private:
    Bandeja *m_b;
};

class Bandeja : public QObject {
    Q_OBJECT
public:
    enum Estado { Escondido, Ativo, Atencao };
    // id: o nome curto do programa (escudo, fluxo…), o "Id" do item
    explicit Bandeja(const QString &id, QObject *pai = nullptr);
    void definir(const QString &titulo, const QString &icone, Estado estado);
    // os itens do menu do botão direito, na ordem (id > 0; texto vazio = separador)
    void menu(const QList<QPair<int, QString>> &itens);
    // registra os objetos no barramento da sessão e o item no vigia da barra; false sem D-Bus de sessão
    bool iniciar();
    QString titulo() const { return m_titulo; }
    QString icone() const { return m_icone; }
    Estado estado() const { return m_estado; }
    QString id() const { return m_id; }
    QList<QPair<int, QString>> itensMenu() const { return m_menu; }
    // abre um programa solto deste processo (o programa não fica filho do vigia)
    static void abrir(const QString &programa, const QStringList &args = {});
Q_SIGNALS:
    void ativado();             // clique esquerdo
    void escolhido(int id);     // item do menu
private:
    void registrar();
    QString m_id, m_titulo, m_icone;
    Estado m_estado = Escondido;
    QList<QPair<int, QString>> m_menu;
    QObject *m_raiz = nullptr, *m_raizMenu = nullptr;
    ItemSni *m_item = nullptr;
    MenuDbus *m_dbusMenu = nullptr;
    QDBusServiceWatcher *m_vigia = nullptr;
    friend class ItemSni;
    friend class MenuDbus;
};

// Chama fn quando um destes arquivos muda (criado, gravado, trocado por outro ou apagado). Vigia a pasta de cada um
// (os ajustes são regravados por troca de arquivo, o que solta a vigia do arquivo) pelo inotify, sem ler nada à toa;
// junta as mudanças em "espera" ms e, por garantia, chama de novo a cada "folga" minutos.
class VigiaArquivos : public QObject {
    Q_OBJECT
public:
    VigiaArquivos(const QStringList &arquivos, std::function<void()> fn, int espera = 800, int folga = 10, QObject *pai = nullptr);
private:
    void vigiar();
    QStringList m_arquivos;
    std::function<void()> m_fn;
    QFileSystemWatcher *m_w;
    QTimer *m_junta, *m_folga;
};
