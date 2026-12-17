// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "arquivos.h"
#include <QCoreApplication>
#include <QDBusArgument>
#include <QJSEngine>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusReply>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QUrl>

// a(sa(us)) do portal: [(nome, [(0 = padrão de nome | 1 = tipo MIME, texto)])]
struct Padrao { uint tipo = 1; QString valor; };
struct Filtro { QString nome; QList<Padrao> padroes; };
Q_DECLARE_METATYPE(Padrao)
Q_DECLARE_METATYPE(Filtro)
QDBusArgument &operator<<(QDBusArgument &a, const Padrao &p) { a.beginStructure(); a << p.tipo << p.valor; a.endStructure(); return a; }
const QDBusArgument &operator>>(const QDBusArgument &a, Padrao &p) { a.beginStructure(); a >> p.tipo >> p.valor; a.endStructure(); return a; }
QDBusArgument &operator<<(QDBusArgument &a, const Filtro &f) { a.beginStructure(); a << f.nome << f.padroes; a.endStructure(); return a; }
const QDBusArgument &operator>>(const QDBusArgument &a, Filtro &f) { a.beginStructure(); a >> f.nome >> f.padroes; a.endStructure(); return a; }

Arquivos::Arquivos(QObject *pai) : QObject(pai)
{
    qDBusRegisterMetaType<Padrao>();
    qDBusRegisterMetaType<QList<Padrao>>();
    qDBusRegisterMetaType<Filtro>();
    qDBusRegisterMetaType<QList<Filtro>>();
}

void Arquivos::pedir(const QString &metodo, const QString &titulo, QVariantMap opcoes, const QJSValue &fn)
{
    QDBusConnection s = QDBusConnection::sessionBus();
    // o caminho da resposta é combinado antes (handle_token), para não perder uma resposta rápida
    const QString token = QStringLiteral("lavyn%1_%2").arg(QCoreApplication::applicationPid()).arg(++m_n);
    QString remetente = s.baseService().mid(1).replace('.', '_');
    const QString caminho = "/org/freedesktop/portal/desktop/request/" + remetente + '/' + token;
    s.connect("org.freedesktop.portal.Desktop", caminho, "org.freedesktop.portal.Request", "Response", this,
              SLOT(resposta(uint, QVariantMap)));
    m_espera.insert(caminho, fn);
    opcoes["handle_token"] = token;
    QDBusMessage m = QDBusMessage::createMethodCall("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
                                                    "org.freedesktop.portal.FileChooser", metodo);
    m << QString() << titulo << opcoes;
    const QDBusMessage r = s.call(m, QDBus::Block, 5000);
    if (r.type() == QDBusMessage::ErrorMessage) {
        m_espera.remove(caminho);
        qWarning("sem a janela de arquivos do sistema: %s", qPrintable(r.errorMessage()));
    }
}

void Arquivos::abrir(const QString &titulo, const QVariantList &filtros, bool varios, const QJSValue &fn)
{
    abrirEm(titulo, filtros, varios, QDir::homePath(), fn);
}

void Arquivos::salvarEm(const QString &titulo, const QString &nome, const QString &pasta, const QJSValue &fn)
{
    QDir().mkpath(pasta);
    pedir("SaveFile", titulo, {{"current_name", nome}, {"modal", true},
                               {"current_folder", QVariant::fromValue(QFile::encodeName(pasta) + '\0')}}, fn);
}

void Arquivos::abrirEm(const QString &titulo, const QVariantList &filtros, bool varios, const QString &pasta0, const QJSValue &fn)
{
    const QString pasta = QDir(pasta0).exists() ? pasta0 : QDir::homePath();
    QList<Filtro> lista;
    for (const QVariant &f : filtros) {
        const QVariantList par = f.toList();
        Filtro x{par.value(0).toString(), {}};
        // "image/png" = tipo MIME; "*.lavyn-mudanca" = padrão de nome
        for (const QVariant &t : par.value(1).toList()) x.padroes << Padrao{t.toString().startsWith("*") ? 0u : 1u, t.toString()};
        lista << x;
    }
    QVariantMap o{{"multiple", varios}, {"modal", true},
                  {"current_folder", QVariant::fromValue(QFile::encodeName(pasta) + '\0')}};
    if (!lista.isEmpty()) {
        o["filters"] = QVariant::fromValue(lista);
        o["current_filter"] = QVariant::fromValue(lista.first());
    }
    pedir("OpenFile", titulo, o, fn);
}

void Arquivos::escolherPasta(const QString &titulo, const QJSValue &fn)
{
    pedir("OpenFile", titulo, {{"directory", true}, {"modal", true},
                               {"current_folder", QVariant::fromValue(QDir::homePath().toUtf8() + '\0')}}, fn);
}

void Arquivos::salvar(const QString &titulo, const QString &nome, const QJSValue &fn)
{
    pedir("SaveFile", titulo, {{"current_name", nome}, {"modal", true}}, fn);
}

void Arquivos::resposta(uint codigo, const QVariantMap &resultado)
{
    const QString caminho = message().path();
    QJSValue fn = m_espera.take(caminho);
    QDBusConnection::sessionBus().disconnect("org.freedesktop.portal.Desktop", caminho, "org.freedesktop.portal.Request",
                                             "Response", this, SLOT(resposta(uint, QVariantMap)));
    if (codigo != 0 || !fn.isCallable()) return;                 // 1 = cancelou
    QStringList arquivos;
    for (const QString &u : resultado.value("uris").toStringList())
        if (const QUrl url(u); url.isLocalFile()) arquivos << url.toLocalFile();
    if (arquivos.isEmpty()) return;
    if (motor) fn.call({motor->toScriptValue(arquivos)});
}

void Arquivos::mostrarNaPasta(const QString &arquivo)
{
    QDBusMessage m = QDBusMessage::createMethodCall("org.freedesktop.FileManager1", "/org/freedesktop/FileManager1",
                                                    "org.freedesktop.FileManager1", "ShowItems");
    m << QStringList{QUrl::fromLocalFile(arquivo).toString()} << QString();
    if (QDBusConnection::sessionBus().call(m, QDBus::Block, 3000).type() == QDBusMessage::ErrorMessage)
        QDesktopServices::openUrl(QUrl::fromLocalFile(QFileInfo(arquivo).absolutePath()));
}
