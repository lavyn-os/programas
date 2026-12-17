// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QJsonObject>
#include <QLocalSocket>
#include <QHash>
#include <functional>
// O canal particular com o lavyn2-sistema (sistema-ajudante.cpp): a barra não roda programas nem mexe no sistema; pede.
// pedir() é para a linha principal; esperar() serve às linhas de fundo (fotos), bloqueando só aquela linha.
class Ajudante : public QObject {
    Q_OBJECT
public:
    static Ajudante *eu();
    static void ligar(int fd);                                  // main.cpp, com o lado da barra do par de sockets
    Q_SIGNAL void evento(const QString &nome);              // o lavyn2-sistema avisando por conta própria (ex.: "copiados")
    void pedir(QJsonObject p, std::function<void(const QJsonObject &)> resposta = {});
    QJsonObject esperar(const QJsonObject &p, int ms);          // de qualquer linha, menos a principal
    bool vivo() const { return m_s.state() == QLocalSocket::ConnectedState; }
private:
    explicit Ajudante(int fd);
    void ler();
    QLocalSocket m_s;
    QByteArray m_buf;
    int m_id = 0;
    QHash<int, std::function<void(const QJsonObject &)>> m_espera;
};
