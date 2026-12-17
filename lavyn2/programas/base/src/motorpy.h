// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Ponte para os motores do 1.0 em Python que não vale reescrever (backup, apt, previsão do tempo…): roda
// "python3 -I <ponte.py> <comando>" com os argumentos em JSON pela entrada e devolve o JSON da saída ao QML.
// Senhas vão pela entrada, nunca na linha de comando. Uso no QML: Motor.pedir("estado", {…}, (r) => …)
#pragma once
#include <QJSEngine>
#include <QJSValue>
#include <QObject>
#include <QQueue>
#include <QVariantMap>

class MotorPy : public QObject {
    Q_OBJECT
public:
    // ponte: o caminho do .py; a variável de ambiente troca o caminho nos ensaios
    MotorPy(const QString &ponte, const char *variavel, QObject *pai = nullptr);
    QJSEngine *motor = nullptr;
    // fila = true: um pedido de cada vez (para pontes que leem e regravam o mesmo arquivo de ajustes; em paralelo,
    // dois ajustes no mesmo instante faziam um apagar o outro). Desligada, os pedidos correm juntos (o padrão).
    bool fila = false;
    Q_INVOKABLE void pedir(const QString &comando, const QVariantMap &args, const QJSValue &fn);
private:
    struct Pedido { QString comando; QVariantMap args; QJSValue fn; };
    void rodar(const Pedido &p);
    void proximo();
    QString m_ponte;
    QQueue<Pedido> m_espera;
    bool m_ocupado = false;
};
