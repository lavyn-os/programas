// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Escolher e salvar arquivos pela janela do sistema (o portal org.freedesktop.portal.FileChooser, a mesma dos
// programas de GTK). Uso no QML:  Arquivos.abrir("Escolher imagem", [["Imagens", ["image/png", …]]], true, fn)
#pragma once
#include <QDBusContext>
#include <QDBusObjectPath>
#include <QHash>
#include <QJSEngine>
#include <QJSValue>
#include <QObject>
#include <QVariantMap>

class Arquivos : public QObject, protected QDBusContext {
    Q_OBJECT
public:
    explicit Arquivos(QObject *pai = nullptr);
    QJSEngine *motor = nullptr;                // para devolver a lista de arquivos ao QML
    // filtros: [[nome, [tipos MIME ou "*.ext"]]]; fn(caminhos) só é chamada se a pessoa escolheu algo
    Q_INVOKABLE void abrir(const QString &titulo, const QVariantList &filtros, bool varios, const QJSValue &fn);
    // o mesmo, começando numa pasta (ex.: Imagens, Vídeos/Quadro/Projetos)
    Q_INVOKABLE void abrirEm(const QString &titulo, const QVariantList &filtros, bool varios, const QString &pasta, const QJSValue &fn);
    Q_INVOKABLE void salvarEm(const QString &titulo, const QString &nome, const QString &pasta, const QJSValue &fn);
    Q_INVOKABLE void escolherPasta(const QString &titulo, const QJSValue &fn);   // fn([pasta])
    Q_INVOKABLE void salvar(const QString &titulo, const QString &nome, const QJSValue &fn);
    Q_INVOKABLE void mostrarNaPasta(const QString &arquivo);       // o gerenciador de arquivos com ele marcado
private Q_SLOTS:
    void resposta(uint codigo, const QVariantMap &resultado);
private:
    void pedir(const QString &metodo, const QString &titulo, QVariantMap opcoes, const QJSValue &fn);
    QHash<QString, QJSValue> m_espera;
    int m_n = 0;
};
